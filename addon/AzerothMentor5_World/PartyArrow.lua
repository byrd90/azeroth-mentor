-- Party arrows (ported from the 4.6 Places auto arrow and party arrows, read from the real 4.6 code): with "Arrow follows my group" on, Mentor points the arrow at your group by itself while you are in a group
-- outside instances: "Everyone" shows one small arrow per group member (name and distance, up to 10) in one window, "Nearest" follows whoever is nearest (it keeps the current one unless another is
-- clearly closer, so it does not flip back and forth), "Leader" follows your group leader. If you ask the arrow for something yourself (a place), Mentor leaves it alone. Off until you turn it on.
-- A check runs every two seconds only while the switch is on; the arrows window updates ten times a second only while it is on screen.
local ns = AzerothMentor5NS
local Q = {}
ns.PartyArrow = Q
local S, A, W = ns.Settings, ns.Api, ns.Window
local P = ns.Places
local MAXPA = 10
local function num(v) return type(v) == "number" and not A.IsSecret(v) and v or nil end
local function get(k) return S.Get("places", k) end
local RAID_U, PARTY_U = {}, { "party1", "party2", "party3", "party4" }
for i = 1, 40 do RAID_U[i] = "raid" .. i end
local gList = {}
local function groupUnits()
  local out = gList; for i = #out, 1, -1 do out[i] = nil end
  if A.Yes(_G.IsInRaid) then for i = 1, (num(A.Safe(_G.GetNumGroupMembers)) or 0) do out[#out + 1] = RAID_U[i] end
  else for i = 1, 4 do out[#out + 1] = PARTY_U[i] end end
  return out
end
local function eligible(u) return A.Yes(_G.UnitExists, u) and not A.Yes(_G.UnitIsUnit, u, "player") and A.Safe(_G.UnitIsConnected, u) ~= false end
-- who the single arrow follows: the nearest member (default) or the leader
function Q.Target()
  local who = get("a_who")
  local first, leader, best, bestD
  local m, px, py = P.Here()
  for _, u in ipairs(groupUnits()) do
    if eligible(u) then
      first = first or u
      if A.Yes(_G.UnitIsGroupLeader, u) then leader = u end
      if m and px then
        local x, y = P.UnitPos(u, m)
        if x then local d = P.Vector(m, px, py, x, y); if type(d) == "number" and (not bestD or d < bestD) then best, bestD = u, d end end
      end
    end
  end
  if who == "leader" then return leader or first end
  local sp = P.spec
  if sp and sp.auto and sp.unit and best and sp.unit ~= best and m and px then   -- keep the current member unless someone else is clearly closer
    local x, y = P.UnitPos(sp.unit, m)
    if x then local d = P.Vector(m, px, py, x, y); if type(d) == "number" and bestD and d - bestD < 25 then return sp.unit end end
  end
  return best or leader or first
end

-- ---------- the window with one arrow per member ----------
local win, rows, list, pool = nil, {}, {}, {}
-- the zone a member is in when it is not your map: their own map (when the client tells), else the raid roster zone; nil when the client does not say
local zcache = {}
local function zoneName(u)
  local CM = _G.C_Map
  local id = CM and CM.GetBestMapForUnit and num(A.Safe(CM.GetBestMapForUnit, u))
  if id then
    local z = zcache[id]
    if z == nil then local info = CM.GetMapInfo and A.Safe(CM.GetMapInfo, id); z = type(info) == "table" and A.Str(info.name) or false; zcache[id] = z end
    if z then return z end
  end
  local i = tonumber(tostring(u):match("^raid(%d+)$"))
  if i and _G.GetRaidRosterInfo then
    local _, _, _, _, _, _, zone = A.Safe(_G.GetRaidRosterInfo, i)
    zone = A.Str(zone); if zone and zone ~= "" then return zone end
  end
  return nil
end
local function cmp(a, b) if a.d and b.d then return a.d < b.d end if (a.d ~= nil) ~= (b.d ~= nil) then return a.d ~= nil end return a.name < b.name end
local function row(i)
  local r = rows[i]; if r then return r end
  r = CreateFrame("Frame", nil, win.body); r:SetSize(250, 26)
  r.arrow = r:CreateTexture(nil, "ARTWORK"); r.arrow:SetTexture("Interface\\AddOns\\AzerothMentor5_World\\arrow.tga"); r.arrow:SetSize(22, 22); r.arrow:SetPoint("LEFT", 2, 0)
  r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); r.text:SetPoint("LEFT", r.arrow, "RIGHT", 6, 0); r.text:SetWordWrap(false)
  rows[i] = r; return r
end
-- with more members the rows shrink (arrow, text and spacing) so the window stays small: full size up to 3 members, then 8% smaller for each more, never below the "smallest size" setting
local fontPath, fontSize
local function scaleFor(n)
  local base = (tonumber(get("a_size")) or 100) / 100       -- the size you set, for any group size
  if get("a_autoscale") == false or n <= 3 then return base end
  return base * math.max((tonumber(get("a_minscale")) or 55) / 100, 1 - (n - 3) * .08)
end
function Q.Update()
  if not (win and win:IsShown()) then return end
  local m, px, py = P.Here()
  local facing = num(A.Safe(_G.GetPlayerFacing)) or 0
  for i = #list, 1, -1 do list[i] = nil end
  for _, u in ipairs(groupUnits()) do
    if eligible(u) then
      local e = pool[#list + 1]; if not e then e = {}; pool[#list + 1] = e end
      e.u, e.name, e.d, e.b = u, tostring(A.Str(A.Safe(_G.UnitName, u)) or u), nil, nil
      if m and px then local x, y = P.UnitPos(u, m); if x then e.d, e.b = P.Vector(m, px, py, x, y); if type(e.d) ~= "number" then e.d, e.b = nil, nil end end end
      list[#list + 1] = e
    end
  end
  table.sort(list, cmp)
  local f = scaleFor(math.min(#list, MAXPA)); local rh = math.floor(28 * f + .5)
  if not fontPath then local ok, p, sz = pcall(function() return _G.GameFontHighlight:GetFont() end); fontPath, fontSize = (ok and type(p) == "string") and p or false, (ok and tonumber(sz)) or 14 end
  local shown, w = 0, 150
  -- 5.0.816 side by side (Layout: Horizontal): each member takes the room its text needs, in steps of 10 so a changing distance does not make the row shake; a row that would be wider than the screen goes on below
  local flat = get("a_layout") == "h"; local cx, line, widest = 0, 0, 0
  local sw = flat and ((tonumber(A.Safe(_G.UIParent.GetWidth, _G.UIParent)) or 1200) * .9 / math.max(.3, tonumber(win:GetScale()) or 1)) or 0
  for i = 1, math.min(#list, MAXPA) do
    local e, r = list[i], row(i); shown = i
    if not flat then r:ClearAllPoints(); r:SetPoint("TOPLEFT", win.body, "TOPLEFT", 0, -(i - 1) * rh) end
    if r.lf ~= f then   -- only when the scale changed
      r.lf = f; r:SetHeight(rh); local a = math.floor(22 * f + .5); r.arrow:SetSize(a, a)
      if fontPath then r.text:SetFont(fontPath, math.max(8, math.floor(fontSize * f + .5)), "") end
      r.ltxt = nil
    end
    local rgb = P.RGB(get("p_color") == "white" and "class" or get("p_color"), e.u)   -- class colour unless you picked a colour
    local trgb = P.RGB((get("p_tcolor") ~= "same" and get("p_tcolor")) or "class", e.u)
    r.text:SetTextColor(trgb[1], trgb[2], trgb[3])
    local dist
    if e.d then
      if r.arrow.SetRotation then r.arrow:SetRotation(-e.b - facing) end
      r.arrow:SetVertexColor(rgb[1], rgb[2], rgb[3]); r.arrow:Show(); dist = ("%d yd"):format(e.d); r:SetAlpha(e.d < (tonumber(get("a_fadeNear")) or 15) and (tonumber(get("a_fadeTo")) or 100) / 100 or 1)
    else r.arrow:Hide(); dist = (m and px) and (zoneName(e.u) or "other zone") or "position hidden"; r:SetAlpha((tonumber(get("a_fadeTo")) or 100) >= 100 and 1 or .6) end
    local txt = (get("p_name") == false and "" or (e.name .. "  ")) .. (get("p_ydist") == false and "" or dist)
    if r.ltxt ~= txt then r.ltxt = txt; r.text:SetText(txt) end
    local need = 40 * f + (r.text:GetStringWidth() or 80)
    if flat then
      need = math.ceil(need / 10) * 10; if r.hw and r.hn == e.name and need < r.hw and r.hw - need <= 10 then need = r.hw end; r.hw, r.hn = need, e.name
      if cx > 0 and cx + need > sw then cx, line = 0, line + 1 end
      r:ClearAllPoints(); r:SetPoint("TOPLEFT", win.body, "TOPLEFT", cx, -line * rh); cx = cx + need; widest = math.max(widest, cx); w = widest
    else w = math.max(w * (f < 1 and 0 or 1), need) end
    r:Show()
  end
  for i = shown + 1, #rows do rows[i]:Hide() end
  local nh, nw = 44 + (flat and line + 1 or math.max(1, shown)) * rh, math.floor(math.max(w, 120) + 24)
  if win.fullH ~= nh or win.lastW ~= nw then win.fullH, win.lastW = nh, nw; win:SetWidth(nw); win:Apply() end      -- only when the size really changed
end
local function stopRows() ns.Sched.Stop("partyarrows") end
function Q.Show()
  if not win then
    win = W.New({ key = "partyarrows", title = "Party arrows", w = 200, h = 80, noesc = true })
    win.extraOpts = { { label = function() return "Layout: " .. (get("a_layout") == "h" and "Horizontal" or "Vertical") end, click = function() S.Set("places", "a_layout", get("a_layout") == "h" and "v" or "h"); win.lastW = nil; Q.Update() end } }
    win.close:SetScript("OnClick", function() win:Hide(); stopRows(); Q.closed = true; W.cfg("partyarrows").wasOpen = false end)   -- closed by you: stays closed until you leave the group or switch it off and on
    W.Tip(win.head, "Party arrows", "One arrow for each person in your group, with their name and distance. Close it to hide it; with the switch on it comes back next time you group up.", "ANCHOR_BOTTOM")
  end
  win:Show(); Q.Update(); W.cfg("partyarrows").wasOpen = true      -- remembered: after a reload or login it opens again while you are grouped
  ns.Sched.Every("partyarrows", 0.1, Q.Update, function() return win and win:IsShown() end)
end
function Q.Hide() if win and win:IsShown() then win:Hide() end stopRows() end

-- ---------- the by-itself part ----------
local function tick()
  if not (ns.Modules.IsOn("places") and get("a_auto") == true) then return end
  local sp = P.spec
  if sp and not sp.auto then Q.Hide(); return end   -- you asked for something yourself: leave it alone
  local grouped = A.Yes(_G.IsInGroup)
  local inst = A.Yes(_G.IsInInstance)
  if not grouped or inst then if sp then P.Stop() end Q.closed = nil; Q.Hide(); return end
  if (get("a_who") or "all") == "all" then if sp then P.Stop() end if not Q.closed and not (win and win:IsShown()) then Q.Show() end return end
  Q.Hide()
  local u = Q.Target(); if not u then if sp then P.Stop() end return end
  local name = A.Str(A.Safe(_G.UnitName, u)) or u
  if sp and sp.unit == u and sp.label == name then return end
  local m = P.Here(); if not m then return end
  P.Lead({ label = name, unit = u, auto = true, map = m, get = function(cm) return P.UnitPos(u, cm) end })
  P.Style()
end
function Q.Tick() pcall(tick) end
function Q.Apply()
  if ns.Modules.IsOn("places") and get("a_auto") == true then
    ns.Sched.Every("partyarrowauto", 2, Q.Tick)
    ns.Sched.After(1, Q.Tick)
  else
    ns.Sched.Stop("partyarrowauto"); Q.closed = nil; Q.Hide(); if P.spec and P.spec.auto then P.Stop() end
  end
end
function Q.OnLogin()
  S.OnChange("places", "partyarrow", Q.Apply); Q.Apply()
  local was = W.cfg("partyarrows").wasOpen
  if was == false then Q.closed = true                  -- you closed it: it stays closed through a reload (until you leave the group)
  elseif was == true and get("a_auto") ~= true then      -- you had it open (without the by-itself switch): open it again once the group is known
    ns.Sched.After(3, function() if A.Yes(_G.IsInGroup) and not A.Yes(_G.IsInInstance) then Q.Show() end end)
  end
end
function P.OnLogin() Q.OnLogin() end
function Q.Status() return ("party arrows: %s, who %s, arrows window %s, single arrow %s"):format(get("a_auto") == true and "on" or "off", tostring(get("a_who")), (win and win:IsShown()) and "shown" or "hidden", P.spec and P.spec.auto and P.spec.label or "none") end

S.Define("places", {
  { key = "a_fadeNear", default = 15, kind = "slider", min = 0, max = 60, step = 1, label = "Fade within", tip = "Fade an arrow within (yards). An arrow fades when that member is this close, so it stays out of the way. 0 = never fade." },
  { key = "a_fadeTo", default = 100, kind = "slider", min = 0, max = 100, step = 5, label = "Faded opacity", tip = "Faded arrow opacity (%). How visible a faded arrow is. 100 = no fade at all." },
  { key = "a_autoscale", default = true, kind = "check", label = "Shrink in groups", tip = "Shrink with a bigger group. With more than 3 group members the arrows, names and spacing get smaller so the window stays small. Off: always full size.", tab = "Party arrow" },
  { key = "a_size", default = 100, kind = "slider", min = 50, max = 200, step = 5, label = "Window size (%)", tip = "How big the arrows, names and spacing are, for any group size. With Shrink on, a bigger group makes it smaller than this.", tab = "Party arrow" },
  { key = "a_minscale", default = 55, kind = "slider", min = 30, max = 100, step = 5, label = "Smallest size (%)", tip = "How small a big group may shrink the arrows, as a share of the window size above.", tab = "Party arrow" },
  { key = "a_layout", default = "v", kind = "choice", label = "Layout", tip = "The arrows window: one member under the other, or side by side in a row. Also in the window's own options.", choices = { { "v", "Vertical" }, { "h", "Horizontal" } }, tab = "Party arrow" },
  { key = "a_auto", default = false, kind = "check", label = "Follow group", tip = "Arrow follows my group. While you are in a group outside an instance, Mentor points an arrow at your group by itself: everyone, the nearest member, or your leader. Anything you ask the arrow for yourself (a place) is left alone. Off until you turn it on.", tab = "Party arrow" },
  { key = "a_who", default = "all", kind = "choice", label = "Who it points at", tip = "Everyone: one small arrow per member in one window. Nearest: one arrow that follows whoever is nearest. Leader: one arrow for your group leader.", choices = { { "all", "Everyone" }, { "nearest", "Nearest" }, { "leader", "Leader" } }, tab = "Party arrow" },
})
-- ---------- Travel (5.0.734): boats and zeppelins, timed by Mentor itself ----------
-- Nothing is shipped: the game does not tell add-ons where a ship is. When you stand still and your place on the map still changes, you are on a ship. Where that began and ended gives the two docks, how long
-- the crossing takes and when it left; two departures of the same ship give how often it runs. At a dock Mentor knows, a card counts down to the next departure. One cheap look a second outside instances.
do
  local T = {}; ns.Travel = T
  local function tg(k) return S.Get("travel", k) end
  local NEAR, SAME = 220, 55      -- yards: the card shows this close to a dock; two starts this close together are the same dock
  local PMIN, PMAX = 200, 700     -- seconds: how often a ship can come by
  local function store() local d = AzerothMentor5DB; d.m = d.m or {}; d.m.travel = d.m.travel or {}; d.m.travel.lines = d.m.travel.lines or {}; return d.m.travel end
  local function realm() local r = A.Safe(_G.GetRealmName); return type(r) == "string" and r or "?" end
  local function clock() return A.Num(A.Safe(_G.GetServerTime or _G.time)) or 0 end
  local function pos() if not _G.UnitPosition then return nil end local a, b, _, i = A.Safe(_G.UnitPosition, "player"); a, b, i = num(a), num(b), num(i); if a and b and i then return a, b, i end end
  local function dist(x, y, i, d) if not d or i ~= d.i then return nil end return math.sqrt((x - d.x) ^ 2 + (y - d.y) ^ 2) end
  local function placeName() local s, z = A.Str(A.Safe(_G.GetSubZoneText)), A.Str(A.Safe(_G.GetZoneText)); if s and s ~= "" then return s end return z ~= "" and z or "?" end
  local function dockHere(x, y, i) local m, px, py = P.Here(); return { x = x, y = y, i = i, m = m, px = px, py = py, n = placeName(), z = A.Str(A.Safe(_G.GetZoneText)) } end
  -- how often it runs, from departure times: the one period that fits them all, or nil when several still do
  function T.Period(ts)
    local d = {}; for a = 2, #ts do local x = ts[a] - ts[a - 1]; if x >= PMIN - 5 and x < 10800 then d[#d + 1] = x end end
    if #d == 0 then return nil end
    local best, groups, last = nil, 0, nil
    for p = PMIN, PMAX, .5 do
      local worst = 0
      for _, x in ipairs(d) do local k = math.max(1, math.floor(x / p + .5)); worst = math.max(worst, math.abs(x - k * p)) end
      if worst <= 3 then
        if not last or p - last > 2 then groups = groups + 1 end
        last = p; if not best or worst < best[2] then best = { p, worst } end
      end
    end
    if groups ~= 1 then return nil end
    local sum, k = 0, 0; for _, x in ipairs(d) do sum = sum + x; k = k + math.max(1, math.floor(x / best[1] + .5)) end
    return sum / k, k
  end
  local function times(l) l.t = l.t or {}; local r = realm(); l.t[r] = l.t[r] or {}; return l.t[r] end
  function T.Left(l, at)      -- a departure was seen
    local ts = times(l); if ts[#ts] and at - ts[#ts] < 30 then ts[#ts] = at else ts[#ts + 1] = at end
    while #ts > 8 do table.remove(ts, 1) end
    local p, k = T.Period(ts); if p and (not l.p or k >= (l.k or 0) or math.abs(p - l.p) > 5) then l.p, l.k = p, k end
  end
  -- seconds until it leaves next; nil when that cannot be said (no rhythm yet, or too long ago to still be right)
  function T.Next(l, now)
    local ts = times(l); local t = ts[#ts]; if not (t and l.p) then return nil end
    now = now or clock(); local gone = now - t; if gone < 0 then return nil end
    local n = gone / l.p; if n * (2 / math.max(1, l.k or 1)) > 25 then return nil end
    return l.p - gone % l.p
  end
  function T.Ride(a, b, leave, took)      -- one whole crossing
    local line
    for _, l in ipairs(store().lines) do
      local da, db = dist(a.x, a.y, a.i, l.a), dist(b.x, b.y, b.i, l.b)
      if da and db and da <= SAME and db <= SAME * 2 then line = l; break end
    end
    if not line then line = { a = a, b = b }; table.insert(store().lines, line) end
    if took then line.took = took end
    if leave then T.Left(line, leave) end
    return line
  end
  -- the look, once a second
  local lx, ly, li, lt, still, ride, stopN
  function T.Look()
    local now = A.Now()
    if A.Yes(_G.IsInInstance) or A.Yes(_G.UnitOnTaxi, "player") or A.Yes(_G.UnitIsDeadOrGhost, "player") or A.Yes(_G.UnitInVehicle, "player") then lx, ride, still = nil, nil, nil; T.Card(); return end
    local x, y, i = pos(); if not x then return end
    local sp = _G.GetUnitSpeed and num((A.Safe(_G.GetUnitSpeed, "player")))
    if lx and sp then
      local dt = math.max(.2, now - lt); local v = i == li and math.sqrt((x - lx) ^ 2 + (y - ly) ^ 2) / dt or nil
      if sp > 0 or A.Yes(_G.IsFalling) or A.Yes(_G.IsSwimming) then      -- you move yourself: nothing to learn from this second
        still = nil; if ride and (A.Yes(_G.IsSwimming) or (ride.arr and sp > 0)) then T.Finish(x, y, i) end
      elseif i ~= li or dt > 5 then still = nil      -- another continent, or a loading screen: wherever you stood before is not here
      elseif v and v > 80 then ride, still = nil, nil      -- a teleport or a summon
      elseif v and v > 1 then
        if not ride and still and still.n >= 2 then ride = { a = still.dock, leave = clock() - 1, t0 = now }; T.Card(true) end
        still, stopN = nil, 0; if ride then ride.arr = nil end
      elseif v then
        if ride then
          if not ride.arr then ride.arr = { x = x, y = y, i = i, t = clock(), dock = dockHere(x, y, i) } end
          stopN = (stopN or 0) + 1; if stopN >= 4 then T.Finish(x, y, i) end
        end
        if not still then still = { n = 1, dock = dockHere(x, y, i) } else still.n = still.n + 1 end
      end
    end
    lx, ly, li, lt = x, y, i, now
    if ride and now - ride.t0 > 900 then ride = nil end
    T.Card()
  end
  function T.Finish()
    local r = ride; ride = nil; if not (r and r.arr) then return end
    local far = r.a.i ~= r.arr.i or math.sqrt((r.a.x - r.arr.x) ^ 2 + (r.a.y - r.arr.y) ^ 2) > 300
    local took = r.arr.t - r.leave
    if far and took >= 20 then T.Ride(r.a, r.arr.dock, r.leave, took) end
  end
  local function mmss(s) s = math.max(0, math.floor(s + .5)); return ("%d:%02d"):format(math.floor(s / 60), s % 60) end
  local shown, lastSig
  local function hide() if shown then shown, lastSig = nil, nil; ns.Dock.Remove("travel") end end
  function T.Rows(x, y, i)
    local rows, near = {}, nil
    if ride then
      local took; for _, l in ipairs(store().lines) do local d = dist(ride.a.x, ride.a.y, ride.a.i, l.a); if d and d <= SAME then took = took == nil and l or false end end
      if took and took.took then rows[1] = { type = "ride", text = ("%s in |cffffffff%s|r"):format(took.b.n, mmss(took.took - (clock() - ride.leave))) } end
      return rows
    end
    local l2 = {}; for _, l in ipairs(store().lines) do local d = dist(x, y, i, l.a); if d and d <= NEAR then l2[#l2 + 1] = { l, d } end end
    table.sort(l2, function(p, q) return p[2] < q[2] end)
    for _, e in ipairs(l2) do
      local l = e[1]; near = near or l; local n = T.Next(l)
      rows[#rows + 1] = { type = "ship", text = l.b.n .. "  " .. (n and ((n < 30 and "|cffff6655" or "|cffffffff") .. "leaves in " .. mmss(n) .. "|r") or "|cff9d9d9dno timer yet|r"),
        click = l.a.m and l.a.px and function() P.Lead({ label = "Ship to " .. l.b.n, map = l.a.m, get = function() return l.a.px, l.a.py end }) end or nil, clickTip = "Click: an arrow to this dock.",
        tip = { "Ship to " .. l.b.n, (l.took and ("The crossing takes about " .. mmss(l.took) .. ". ") or "") .. (l.p and ("It leaves every " .. mmss(l.p) .. ". ") or "") .. (n and "" or "Not timed yet: press It just left when you see it leave, or ride it. Two departures in a row teach Mentor how often it runs.") } }
    end
    return rows, near
  end
  function T.Card(force)
    if tg("card") == false or not ns.Modules.IsOn("travel") then hide(); return end
    if #store().lines == 0 then hide(); return end
    local x, y, i = pos(); if not x or A.Yes(_G.IsInInstance) then hide(); return end
    local rows, near = T.Rows(x, y, i); if #rows == 0 then hide(); return end
    local sig = ""; for _, r in ipairs(rows) do sig = sig .. r.text end
    if sig == lastSig and not force then return end
    shown, lastSig = true, sig
    ns.Dock.Show("travel", { title = "Travel", icon = "Interface\\Icons\\INV_Misc_Map_01", w = 260, rows = rows, nobadge = true, sig = "travel", lineTypes = { { key = "ship", label = "Departures" }, { key = "ride", label = "Arrival" } },
      buttons = near and { { "It just left", function() T.Left(near, clock()); lastSig = nil; T.Card(true); ns.Say("Travel: noted. " .. (T.Next(near) and "The card now counts down to the next one." or "Press it again the next time this ship leaves and Mentor knows how often it runs.")) end, "Press this at the moment the ship to " .. near.b.n .. " leaves the dock. Two presses in a row (or riding it) teach Mentor how often it runs, then this card counts down to the next one." } } or nil,
      tip = "Boats and zeppelins at this dock. Times come from your own rides and from pressing It just left when a ship leaves. They can differ after a server restart. Right-click to snooze." })
  end
  local on = false
  function T.Apply()
    local want = ns.Modules.IsOn("travel")
    if want and not on then on = true; ns.Sched.Every("travel", 1, T.Look)
    elseif not want and on then on = false; ns.Sched.Stop("travel"); hide() end
  end
  function T.OnLogin() T.Apply() end
  function T.Forget() store().lines = {}; hide(); ns.Say("Travel: the learned ships are forgotten.") end
  function T.Report()
    local x, y, i = pos(); local sp = _G.GetUnitSpeed and num((A.Safe(_G.GetUnitSpeed, "player")))
    local L = { "Travel check", ("on %s, card %s, place readable %s (map %s), own speed readable %s, on a ship now %s"):format(tostring(ns.Modules.IsOn("travel")), tostring(tg("card") ~= false), tostring(x ~= nil), tostring(i), tostring(sp ~= nil), tostring(ride ~= nil)) }
    for _, l in ipairs(store().lines) do
      local n = T.Next(l); L[#L + 1] = ("%s (%s) > %s (%s): crossing %s, every %s, seen leaving %d, next %s"):format(l.a.n, tostring(l.a.z), l.b.n, tostring(l.b.z), l.took and mmss(l.took) or "?", l.p and ("%.1f s"):format(l.p) or "?", #times(l), n and mmss(n) or "?")
    end
    if #store().lines == 0 then L[#L + 1] = "No ship learned yet: ride one and stand still when it leaves and when it stops." end
    return table.concat(L, "\n")
  end
  function T.Preview()
    ns.Preview.Show("travel", "Travel preview", function(p)
      p:Box(0, 0, 260, 62, .09, .09, .12, .96); p:Text(8, 6, "Travel", 1, .82, .3); p:Text(8, 24, "Booty Bay  leaves in 2:10", .9, .9, .92, 244); p:Text(8, 42, "Menethil Harbor  not timed", .7, .7, .72, 244)
    end)
  end
  S.Define("travel", { { key = "card", default = true, kind = "check", label = "Card", tip = "At a dock Mentor knows: when the next boat or zeppelin leaves. On board: when you arrive. Mentor learns a ship when you ride it and stand still as it leaves and as it stops.", preview = true } })
  S.OnChange("travel", "travel", function() lastSig = nil; T.Card(true) end)
end
ns.Mark("World/PartyArrow")

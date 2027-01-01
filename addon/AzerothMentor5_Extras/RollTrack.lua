-- Roll tracker (ported from the 4.6 RollTrack): when someone in your group types /roll, a small window lists every roll of the round, highest first, with the winner marked
-- and (if you want) who has not rolled yet. It reads the game's own "X rolls 57 (1-100)" system line; nothing runs between rolls except one timer that hides the window
-- after a quiet spell. Every part has its own switch. Off by itself while another roll tracker addon is loaded (Detect). Saying the winner in party chat is OFF until you turn it on.
local ns = AzerothMentor5NS
local RT = {}
ns.RollTrack = RT
local S, A, W = ns.Settings, ns.Api, ns.Window
local function get(k) return S.Get("rolltrack", k) end
local function str(x) return type(x) == "string" and x ~= "" and not A.IsSecret(x) end

-- ---------- reading the game's roll line ----------
local pat
local function buildPattern()
  if pat then return pat end
  local g = _G.RANDOM_ROLL_RESULT
  if type(g) ~= "string" or g:find("%$") then g = "%s rolls %d (%d-%d)" end   -- positional variants (some locales) fall back to the English order
  local p = g:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1")
  p = p:gsub("%%s", function() return "(.+)" end):gsub("%%d", function() return "(%d+)" end)
  pat = "^" .. p .. "$"
  return pat
end
function RT.Parse(text)
  if not str(text) then return nil end
  local n, v, lo, hi = text:match(buildPattern())
  v, lo, hi = tonumber(v), tonumber(lo), tonumber(hi)
  if not (n and v and lo and hi) then return nil end
  return n, v, lo, hi
end

-- ---------- the round ----------
local R = { rolls = {}, order = {}, lo = nil, hi = nil, last = 0 }
local test = false
local function baseName(n) return (tostring(n or ""):gsub("%-.*$", "")) end
local function inGroup(name)
  local me = A.Safe(_G.UnitName, "player")
  if name == me or baseName(name) == me then return true end
  if A.Yes(_G.UnitInParty, name) or A.Yes(_G.UnitInParty, baseName(name)) then return true end
  if A.Safe(_G.UnitInRaid, name) or A.Safe(_G.UnitInRaid, baseName(name)) then return true end
  return false
end
local function classHex(name)
  if get("classColor") == false then return nil end
  local _, tok = A.Safe(_G.UnitClass, name); if type(tok) ~= "string" then _, tok = A.Safe(_G.UnitClass, baseName(name)) end
  local col = type(tok) == "string" and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[tok]
  if col then return ("%02x%02x%02x"):format(math.floor(col.r * 255), math.floor(col.g * 255), math.floor(col.b * 255)) end
end
local function resetRound() R.rolls, R.order, R.lo, R.hi, R.said = {}, {}, nil, nil, nil end
local win
function RT.Clear() resetRound(); test = false; if win then win:Hide() end end

-- members of the group who have not rolled in this round
local function waiting()
  local out = {}
  local function add(u)
    if A.Yes(_G.UnitExists, u) then
      local n = A.Str(A.Safe(_G.UnitName, u))
      if n and not R.rolls[n] and not R.rolls[baseName(n)] then out[#out + 1] = n end
    end
  end
  if A.Yes(_G.IsInRaid) then for i = 1, math.min(40, A.Num(A.Safe(_G.GetNumGroupMembers)) or 0) do add("raid" .. i) end
  elseif A.Yes(_G.IsInGroup) then add("player"); for i = 1, 4 do add("party" .. i) end end
  return out
end
local function sorted()
  local t = {}
  for _, n in ipairs(R.order) do t[#t + 1] = R.rolls[n] end
  table.sort(t, function(a, b) if a.v ~= b.v then return a.v > b.v end return a.seq < b.seq end)
  return t
end
function RT.Winners()
  local t = sorted(); if #t == 0 then return {} end
  local w = {}; for _, e in ipairs(t) do if e.v == t[1].v then w[#w + 1] = e end end
  return w
end

local timer = 0
local function armHide()
  local secs = tonumber(get("auto")) or 0
  if secs <= 0 then return end
  timer = timer + 1; local mine = timer
  ns.Sched.After(secs, function() if mine == timer and not test and win then win:Hide() end end)
end
local function maybeSay()
  if not get("say") or R.said or test then return end
  if not A.Yes(_G.UnitIsGroupLeader, "player") then return end   -- only the leader announces, so a group of Mentor users does not post it five times
  if #waiting() > 0 then return end
  local w = RT.Winners(); if #w == 0 then return end
  local names = {}; for _, e in ipairs(w) do names[#names + 1] = baseName(e.name) end
  local msg = ("%s won the roll with %d (%d-%d)%s"):format(table.concat(names, " and "), w[1].v, R.lo or 1, R.hi or 100, #w > 1 and " (tie)" or "")
  local chan = A.Yes(_G.IsInRaid) and "RAID" or (A.Yes(_G.IsInGroup, 2) and "INSTANCE_CHAT" or "PARTY")
  if ns.Api.Old.SendChatMessage then R.said = true; pcall(ns.Api.Old.SendChatMessage, msg, chan) end
end

-- ---------- the window ----------
local ROWH = 22
local function make()
  local f = W.New({ key = "rolltrack", title = "Rolls", w = 240, h = 120 })
  f.rows = {}
  f.lineTypes = { { key = "wait", label = "Who has not rolled" }, { key = "more", label = "And N more" } }
  f.clear = W.Button(f.body, "Clear rolls", function() RT.Clear() end, 84, 20); f.clear:SetPoint("BOTTOMRIGHT", 0, 0)
  for i = 1, 12 do
    local r = CreateFrame("Frame", nil, f.body); r:SetHeight(ROWH); r:EnableMouse(true)
    r.bg = W.fill(r, "BACKGROUND", "btn"); r.bg:SetAllPoints()
    r.num = W.text(r, "GameFontHighlightSmall", "dim"); r.num:SetPoint("LEFT", 5, 0); r.num:SetWidth(16); r.num:SetJustifyH("LEFT")
    r.name = W.text(r, "GameFontHighlight", "text"); r.name:SetPoint("LEFT", 24, 0); r.name:SetWidth(150); r.name:SetWordWrap(false); r.name:SetJustifyH("LEFT")
    r.val = W.text(r, "GameFontHighlight", "text"); r.val:SetPoint("RIGHT", -6, 0); r.val:SetJustifyH("RIGHT")
    r:SetScript("OnEnter", function(s) if GameTooltip and s.tip then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); GameTooltip:SetText(s.tip[1], 1, .82, 0); GameTooltip:AddLine(s.tip[2], .85, .85, .9, true); GameTooltip:Show() end end)
    r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    f.rows[i] = r
  end
  f.wait = W.text(f.body, "GameFontHighlightSmall", "dim"); f.wait:SetWidth(220); f.wait:SetJustifyH("LEFT"); f.wait:SetWordWrap(true)
  f.more = W.text(f.body, "GameFontHighlightSmall", "dim"); f.more:SetWidth(220); f.more:SetJustifyH("LEFT")
  win = f; return f
end
function RT.Rows()   -- the round as list rows for the Loot window: highest first
  if #R.order == 0 then return nil end
  local list = sorted(); local out = { { head = true, a = ("/roll %s-%s"):format(tostring(R.lo or 1), tostring(R.hi or 100)) } }
  local top = list[1] and list[1].v
  for i, e in ipairs(list) do
    if i > 8 then out[#out + 1] = { a = ("+ %d more rolls"):format(#list - 8), dim = true }; break end
    local isWin = get("winner") ~= false and top and e.v == top
    local hex = classHex(e.name)
    out[#out + 1] = { a = (hex and ("|cff" .. hex .. e.name .. "|r") or e.name), b = isWin and ("|cffffd133" .. e.v .. "  highest|r") or tostring(e.v), tip = { e.name, ("Rolled %d (%d-%d)."):format(e.v, R.lo or 1, R.hi or 100) } }
  end
  return out
end
function RT.Paint()
  if not ns.Modules.IsOn("rolltrack") and not test then if win then win:Hide() end return end
  if #R.order == 0 and not test then if win then win:Hide() end return end
  local f = win or make()
  f.title:SetText(("Rolls %s-%s"):format(tostring(R.lo or 1), tostring(R.hi or 100)))
  local list = sorted()
  local top = list[1] and list[1].v
  local maxRows = math.max(3, math.min(12, math.floor(tonumber(get("rows")) or 8)))
  local y, shown = 0, 0
  for i, r in ipairs(f.rows) do
    local e = (i <= maxRows) and list[i]
    if e then
      shown = shown + 1
      r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -y); r:SetPoint("TOPRIGHT", 0, -y); y = y + ROWH + 2
      local isWin = get("winner") ~= false and top and e.v == top
      r.num:SetText(tostring(i))
      local hex = classHex(e.name); local c = hex and { tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255 } or { .55, .6, .75 }
      r.bg:SetAlpha(.35); W.Dress(r, { i = i, edge = isWin and { 1, .82, .25 } or c, glow = isWin and { 1, .78, .2 } or nil, meter = not isWin and e.v / math.max(1, tonumber(R.hi) or 100) or nil })      -- the highest roll glows gold; the bar is how high the others rolled
      r.name:SetText(hex and ("|cff" .. hex .. e.name .. "|r") or e.name)
      r.val:SetText(isWin and ("|cffffd133" .. e.v .. "|r") or tostring(e.v))
      r.tip = { e.name, ("Rolled %d (%d-%d)%s%s"):format(e.v, R.lo or 1, R.hi or 100, isWin and (#RT.Winners() > 1 and " - tied for the highest." or " - the highest roll.") or ".", e.again and (" Rolled " .. e.again .. " more time(s); the first roll counts.") or "") }
      r:Show()
    else r:Hide() end
  end
  if #list > maxRows and W.LineOn("rolltrack", "more") then f.more:ClearAllPoints(); f.more:SetPoint("TOPLEFT", 4, -y); f.more:SetText(("... and %d more"):format(#list - maxRows)); f.more:Show(); y = y + 16 else f.more:Hide() end
  local wl = (get("waiting") ~= false and W.LineOn("rolltrack", "wait") and not test) and waiting() or {}
  if #wl > 0 then
    f.wait:ClearAllPoints(); f.wait:SetPoint("TOPLEFT", 4, -(y + 2)); f.wait:SetText("Waiting for: " .. table.concat(wl, ", ")); f.wait:Show()
    y = y + 6 + (tonumber(f.wait:GetStringHeight()) or 14)
  else f.wait:Hide() end
  f.fullH = 40 + y + 26; f:Apply(); f:Show(); f:Raise()
end

function RT.Add(name, v, lo, hi)
  if not (str(name) and v and lo and hi) then return end
  if get("group") ~= false and not inGroup(name) then return end
  local t = A.Now()
  if test then resetRound(); test = false end
  if R.lo and (R.lo ~= lo or R.hi ~= hi) then resetRound() end   -- a different range is a different round
  if R.lo and t - (R.last or 0) > 120 then resetRound() end       -- long silence: a new round
  R.lo, R.hi, R.last = lo, hi, t
  local key = baseName(name)
  local e = R.rolls[key]
  if e then e.again = (e.again or 0) + 1   -- the first roll stands
  else e = { name = key, v = v, seq = #R.order + 1, at = t }; R.rolls[key] = e; R.order[#R.order + 1] = key end
  RT.Paint(); armHide(); pcall(maybeSay)
  local LW = ns.LootWin; if LW and LW.Refresh and LW.Shown and LW.Shown() then pcall(LW.Refresh) end
end

-- an example you can look at before anyone rolls (and use to see size / opacity changes)
function RT.Example()
  if test then RT.Clear(); return end
  resetRound(); test = true
  local names, vals = { "Sylvia", "Zepjub", "Nickolas", "Rook" }, { 87, 64, 64, 12 }
  R.lo, R.hi = 1, 100
  for i, n in ipairs(names) do R.rolls[n] = { name = n, v = vals[i], seq = i, at = 0 }; R.order[i] = n end
  RT.Paint()
end
function RT.Preview() test = false; RT.Example() end
function RT.Open() if win and win:IsShown() then win:Hide() elseif #R.order == 0 then RT.Example() else RT.Paint() end end
function RT.Report()
  local L = { "Roll tracker | module " .. ns.Modules.StatusText("rolltrack") .. (" | group only=%s say=%s | round %s-%s, %d roll(s)"):format(tostring(get("group")), tostring(get("say")), tostring(R.lo), tostring(R.hi), #R.order) }
  for i, e in ipairs(sorted()) do L[#L + 1] = ("#%d %s %d"):format(i, e.name, e.v) end
  return table.concat(L, "\n")
end

ns.Ev.On("CHAT_MSG_SYSTEM", "rolltrack", function(_, text)
  if not ns.Modules.IsOn("rolltrack") then return end
  if not str(text) or not text:find("%d") then return end
  local n, v, lo, hi = RT.Parse(text)
  if n then RT.Add(n, v, lo, hi) end
end)

S.Define("rolltrack", {
  { key = "group", default = true, kind = "check", label = "Group only", tip = "Only my group (off: anyone nearby). On: ignore rolls from people who are not in your party or raid. Off: also list /roll results from people near you (a /say-range roll with strangers).", tab = "Rolls" },
  { key = "winner", default = true, kind = "check", label = "Mark the winner", tip = "The highest roll is shown in gold; a tie marks everyone who tied.", tab = "Rolls", preview = true },
  { key = "waiting", default = true, kind = "check", label = "Still to roll", tip = "Who has not rolled yet. A line under the list with the group members who have not rolled in this round.", tab = "Rolls", preview = true },
  { key = "classColor", default = true, kind = "check", label = "Class colours", tip = "Names in their class colour.", tab = "Rolls", preview = true },
  { key = "say", default = false, kind = "check", label = "Say winner", tip = "Say the winner in group chat. OFF by default. When everyone in the group has rolled, the group leader's Mentor posts '<name> won the roll with 87 (1-100)' in party / raid chat. Only the leader posts, so it is never said twice.", tab = "Chat" },
  { key = "auto", default = 30, kind = "slider", min = 0, max = 120, step = 5, label = "Hide after", tip = "Hide after a quiet spell (0 = stay open). Seconds with no new roll before the window closes.", tab = "Rolls" },
  { key = "rows", default = 8, kind = "slider", min = 3, max = 12, step = 1, label = "Rows shown", tip = "How many rolls the window lists; the rest become '... and N more'.", tab = "Rolls", preview = true },
})
S.OnChange("rolltrack", "rolltrack", function() if win and win:IsShown() then RT.Paint() end end)
ns.Mark("Extras/RollTrack")

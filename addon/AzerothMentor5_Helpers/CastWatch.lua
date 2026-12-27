-- Cast tracker: a small window showing what your party members are pressing, as they press it. One row per person: their name, then the icons of their latest
-- spells, newest first, with an x3 badge when the same spell repeats. A cast that is still being cast is shown dimmed and turns solid when it lands. Pick one
-- person or several with the name chips on top. It only listens to the game's cast events for you and your party and never sends anything.
local ns = AzerothMentor5NS
local shooting = false
local swinging = false      -- you are auto-attacking (the game tells us about our own swings only)
local C = {}
ns.CastWatch = C
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("castwatch", k) end
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.castwatch or {}; AzerothMentor5DB.m.castwatch = d; d.off = d.off or {}; return d end
local SKIP = { ["Auto Shot"] = true, ["Shoot"] = true, ["Throw"] = true }     -- the endless wand / shot lines (switchable)
local UNITS = { "player", "party1", "party2", "party3", "party4" }
local members, unitGuid, guidSet, hist = {}, {}, {}, {}
local stat = { ev = 0, log = 0, hidden = 0, units = {}, last = "nothing yet" }
local f, chips, rows, on, raid = nil, {}, {}, false, false
local selfHide = false
local sample

local function classRGB(tok) local c = tok and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[tok]; if c then return c.r, c.g, c.b end return .8, .82, .9 end
local function clean(v) if type(v) == "string" and not A.IsSecret(v) then return v end end
local function roster()
  members, unitGuid, guidSet = {}, {}, {}
  raid = A.Yes(_G.IsInRaid)
  for _, u in ipairs(UNITS) do
    if (u ~= "player" or get("me") ~= false) and not (raid and u ~= "player") and A.Safe(_G.UnitExists, u) then
      local g, nm = clean(A.Safe(_G.UnitGUID, u)), clean(A.Safe(_G.UnitName, u))
      local _, cl = A.Safe(_G.UnitClass, u)
      if g and nm then members[#members + 1] = { unit = u, guid = g, name = nm, class = clean(cl) }; unitGuid[u] = g; guidSet[g] = true end
    end
  end
end
local function shownMembers()
  if sample then return sample end
  local out = {}
  for _, m in ipairs(members) do if not db().off[m.name] then out[#out + 1] = m end end
  return out
end
local function anyEntries() for _, m in ipairs(shownMembers()) do if hist[m.guid] and #hist[m.guid] > 0 then return true end end return false end

-- ---------- the window ----------
local function icon(i)
  local b = rows.icons[i]
  if b then return b end
  b = CreateFrame("Button", nil, f.body)
  b.bd = b:CreateTexture(nil, "BACKGROUND"); b.bd:SetAllPoints()
  b.tex = b:CreateTexture(nil, "ARTWORK"); b.tex:SetPoint("TOPLEFT", 1, -1); b.tex:SetPoint("BOTTOMRIGHT", -1, 1); b.tex:SetTexCoord(.08, .92, .08, .92)
  b.n = b:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall"); b.n:SetPoint("BOTTOMRIGHT", -1, 1)
  b:SetScript("OnEnter", function(s)
    if not (s.e and _G.GameTooltip) then return end
    GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
    if s.e.id then
      local ok = pcall(GameTooltip.SetSpellByID, GameTooltip, s.e.id)
      if not ok or not GameTooltip:NumLines() or GameTooltip:NumLines() == 0 then GameTooltip:SetText(A.SpellName(s.e.id) or "Spell") end
    else GameTooltip:SetText("A spell the game hides"); GameTooltip:AddLine("The game does not tell addons which spell other players cast here.", .7, .7, .8, true) end
    GameTooltip:AddLine(("%s  -  %s%s"):format(s.who or "?", s.e.state == "cast" and "casting now" or (math.floor(A.Now() - s.e.t) .. "s ago"), s.e.state == "fail" and "  (interrupted)" or ""), .7, .75, .85)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() if _G.GameTooltip then GameTooltip:Hide() end end)
  rows.icons[i] = b; return b
end
local function label(i)
  local l = rows.labels[i]
  if l then return l end
  l = { name = f.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"), sub = f.body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall") }
  for _, fs in pairs(l) do fs:SetJustifyH("LEFT"); fs:SetWordWrap(false) end
  rows.labels[i] = l; return l
end
local function chip(i)
  local c = chips[i]
  if c then return c end
  c = CreateFrame("Button", nil, f.body); c.bg = c:CreateTexture(nil, "BACKGROUND"); c.bg:SetAllPoints()
  c.t = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); c.t:SetPoint("CENTER")
  c:SetScript("OnClick", function(s) if s.member and not sample then local o = db().off; o[s.member] = (not o[s.member]) or nil; C.Draw() end end)
  c:SetScript("OnEnter", function(s) if _G.GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_TOP"); GameTooltip:SetText(s.member or ""); GameTooltip:AddLine("Click to show or hide this person. Show one, several or everyone.", .8, .8, .85, true); GameTooltip:Show() end end)
  c:SetScript("OnLeave", function() if _G.GameTooltip then GameTooltip:Hide() end end)
  chips[i] = c; return c
end
local function ensure()
  if f then return f end
  f = ns.Window.New({ key = "castwatch", title = "Casts", w = 300, h = 80 })
  rows.icons, rows.labels = {}, {}
  f:HookScript("OnHide", function() if not selfHide then db().closed = true end end)
  f.chk = CreateFrame("Button", nil, f.body); f.chk:SetSize(18, 18); f.chk:SetPoint("TOPRIGHT", f.body, "TOPRIGHT", 0, 0)
  f.chk.bg = f.chk:CreateTexture(nil, "BACKGROUND"); f.chk.bg:SetAllPoints(); f.chk.bg:SetColorTexture(1, 1, 1, .1)
  f.chk.t = f.chk:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); f.chk.t:SetPoint("CENTER"); f.chk.t:SetText("?")
  f.chk:SetScript("OnClick", function() ns.TestWin.Copy(C.Status()) end)
  f.chk:SetScript("OnEnter", function(s) if _G.GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_TOP"); GameTooltip:SetText("Cast tracker check"); GameTooltip:AddLine("Opens a report of who is tracked and what the game sent. Copy it and send it if someone's casts do not show.", .8, .8, .85, true); GameTooltip:Show() end end)
  f.chk:SetScript("OnLeave", function() if _G.GameTooltip then GameTooltip:Hide() end end)
  return f
end
function C.Prune()
  local now, fade = A.Now(), tonumber(get("fade")) or 25
  for g, h in pairs(hist) do
    for i = #h, 1, -1 do
      local e = h[i]
      if (e.state == "cast" and now - e.t > 10) or (fade > 0 and e.state ~= "cast" and now - e.t > fade) then table.remove(h, i) end
    end
  end
end
function C.Draw()
  if not f then return end
  C.Prune()
  local list = shownMembers()
  local size, per = tonumber(get("size")) or 26, tonumber(get("count")) or 8
  local names = get("names") ~= false
  local rowH = names and math.max(size + 4, 30) or (size + 4)
  local nameW = 84
  local chipH = (#members > 1 or sample) and 20 or 0
  for _, c in ipairs(chips) do c:Hide() end
  for _, b in ipairs(rows.icons) do b:Hide() end
  for _, l in ipairs(rows.labels) do l.name:Hide(); l.sub:Hide() end
  local width = nameW + per * (size + 2) + 8
  -- chips
  if chipH > 0 then
    local x = 0
    local source = sample or members
    for i, m in ipairs(source) do
      local c = chip(i); local w = math.max(40, math.min(90, (#m.name * 7) + 14))
      c:SetSize(w, 18); c:ClearAllPoints(); c:SetPoint("TOPLEFT", f.body, "TOPLEFT", x, 0); c.member = m.name
      local r, g, b = classRGB(m.class); local off = db().off[m.name] and not sample
      c.bg:SetColorTexture(r * .35, g * .35, b * .35, off and .25 or .9); c.t:SetText(m.name); c.t:SetTextColor(r, g, b); c.t:SetAlpha(off and .45 or 1); c:Show()
      x = x + w + 4
    end
    width = math.max(width, x + 26)
  end
  local y = chipH > 0 and (chipH + 4) or 0
  local n = 0
  for ri, m in ipairs(list) do
    local l = label(ri); local r, g, b = classRGB(m.class)
    l.name:ClearAllPoints(); l.name:SetPoint("TOPLEFT", f.body, "TOPLEFT", 0, -(y + (names and 2 or (size - 10) / 2 + 2))); l.name:SetWidth(nameW - 4); local mark = ""
    if get("combat") ~= false and not sample then
if m.unit == "player" and shooting then
        local tex = A.Safe(_G.GetInventoryItemTexture, "player", 18) or "Interface\\Icons\\INV_Wand_01"
        mark = "|T" .. tostring(tex) .. ":12|t "
      elseif m.unit == "player" and swinging then mark = "|TInterface\\Icons\\INV_Sword_04:12|t "
      elseif m.unit and A.Yes(_G.UnitAffectingCombat, m.unit) then mark = "|TInterface\\Icons\\Ability_DualWield:12|t " end
    end
    l.name:SetText(mark .. m.name); l.name:SetTextColor(r, g, b); l.name:Show()
    local h = hist[m.guid] or {}
    if names then
      l.sub:ClearAllPoints(); l.sub:SetPoint("TOPLEFT", l.name, "BOTTOMLEFT", 0, -1); l.sub:SetWidth(nameW - 4)
      local top = h[1]; l.sub:SetText(top and (top.id and (A.SpellName(top.id) or "") or "|cff9a9da8(hidden by the game)|r") or ""); l.sub:Show()
    end
    for i = 1, math.min(per, #h) do
      local e = h[i]; n = n + 1
      local b2 = icon(n)
      local slot = (get("dir") == "right") and (per - i + 1) or i
      b2:SetSize(size, size); b2:ClearAllPoints(); b2:SetPoint("TOPLEFT", f.body, "TOPLEFT", nameW + (slot - 1) * (size + 2), -(y + (rowH - size) / 2))
      local okTex = false
      if e.icon ~= nil then okTex = pcall(b2.tex.SetTexture, b2.tex, e.icon) end
      if not okTex then b2.tex:SetTexture((e.id and A.SpellIcon(e.id)) or "Interface\\Icons\\INV_Misc_QuestionMark") end
      if e.state == "cast" then b2.bd:SetColorTexture(.55, .9, .4, 1); b2:SetAlpha(.6)
      elseif e.state == "fail" then b2.bd:SetColorTexture(1, .25, .2, 1); b2:SetAlpha(.9)
      elseif i == 1 then b2.bd:SetColorTexture(1, .82, .2, 1); b2:SetAlpha(1)
      else b2.bd:SetColorTexture(.18, .19, .24, 1); b2:SetAlpha(1) end
      local fade = tonumber(get("fade")) or 25
      if fade > 0 and e.state ~= "cast" then local left = fade - (A.Now() - e.t); if left < 4 then b2:SetAlpha(math.max(.25, left / 4)) end end
      b2.n:SetText((e.n or 1) > 1 and ("x" .. e.n) or ""); b2.e, b2.who = e, m.name; b2:Show()
    end
    y = y + rowH
  end
  if #list == 0 then
    local l = label(1); l.name:ClearAllPoints(); l.name:SetPoint("TOPLEFT", f.body, "TOPLEFT", 0, -(y + 2)); l.name:SetWidth(240); l.name:SetTextColor(.7, .72, .8)
    l.name:SetText(raid and "Raids are not tracked (too many people)." or (#members == 0 and "Nobody to watch yet." or "Everyone is hidden. Click a name above.")); l.name:Show(); y = y + 20
  end
  f:SetWidth(math.max(width + 16, 150)); f.fullH = 48 + y; f:Apply()
end
function C.Show(force)
  ensure()
  if force then db().closed = nil end
  if db().closed and not force then return end
  C.Draw(); selfHide = false; f:Show()
end
local function hideSelf() if f and f:IsShown() then selfHide = true; f:Hide(); selfHide = false end end

-- ---------- listening ----------
local running = false
local function tick()
  if not (f and f:IsShown()) then return end
  C.Draw()
  if not anyEntries() then ns.Sched.Stop("castwatch"); running = false end
end
local function kick() if not running then running = true; ns.Sched.Every("castwatch", .5, tick) end end
-- the game hides other people's spell ids in some situations ("secret"): the number cannot be read or compared, but the game can still draw its icon. Such a cast is kept as an
-- entry with no id and whatever icon the game would give for it; it is never compared with another cast.
local function hiddenCast(g, id, state, unit, src)
  stat.hidden = stat.hidden + 1
  local h = hist[g]; if not h then h = {}; hist[g] = h end
  local now, top = A.Now(), h[1]
  if state == "fail" then if top and top.state == "cast" then top.state, top.t = "fail", now end; if f and f:IsShown() then C.Draw() end; return end
  if state == "done" and top and top.secret and top.state == "done" and now - top.t < .4 then return      -- the same press seen twice
  elseif state == "done" and top and top.secret and top.state == "cast" and now - top.t < 15 then top.state, top.t = "done", now
  elseif state == "cast" and top and top.secret and top.state == "cast" and now - top.t < 1 then return
  else
    local icon
    local gt = _G.C_Spell and _G.C_Spell.GetSpellTexture
    if gt then local ok, tex = pcall(gt, id); if ok then icon = tex end end
    if icon == nil and state == "cast" and type(unit) == "string" then
      local ok, _, _, tex = pcall(_G.UnitCastingInfo or function() end, unit); if ok then icon = tex end
      if icon == nil then local ok2, _, _, tex2 = pcall(_G.UnitChannelInfo or function() end, unit); if ok2 then icon = tex2 end end
    end
    table.insert(h, 1, { secret = true, icon = icon, t = now, state = state, n = 1, src = src }); while #h > 20 do h[#h] = nil end
  end
  if f and f:IsShown() then C.Draw() end
  kick()
end
local function push(g, id, state, src, unit)
  if not g then return end
  if type(id) ~= "number" or A.IsSecret(id) then return hiddenCast(g, id, state, unit, src) end
  local nm = A.SpellName(id)
  if nm and SKIP[nm] and get("noauto") ~= false then return end
  local h = hist[g]; if not h then h = {}; hist[g] = h end
  local now, top = A.Now(), h[1]
  if state == "done" and top and top.id == id and top.state == "done" and now - top.t < .3 and top.src ~= src then return end      -- the same press seen by both the unit event and the combat log
  if state == "done" and top and top.id == id and top.state == "cast" and now - top.t < 15 then top.state, top.t, top.src = "done", now, src
  elseif state == "cast" and top and top.id == id and top.state == "cast" and now - top.t < 1 then return
  elseif state == "done" and top and top.id == id and top.state == "done" and now - top.t < 3 then top.n = (top.n or 1) + 1; top.t = now; top.src = src
  elseif state == "fail" then if top and top.id == id and top.state == "cast" then top.state, top.t = "fail", now end
  else table.insert(h, 1, { id = id, t = now, state = state, n = 1, src = src }); while #h > 20 do h[#h] = nil end end
  if f and f:IsShown() then C.Draw() end
  kick()
end
-- the game's own unit events: the unit can be party1, but also target, focus, a nameplate ... so the person is found by who they are, not by the token
local function guidOf(unit)
  local g = unitGuid[unit]; if g then return g end
  if type(unit) ~= "string" or next(guidSet) == nil then return nil end
  g = clean(A.Safe(_G.UnitGUID, unit))
  if g and guidSet[g] then return g end
end
local function ev(state)
  return function(_, unit, _, id)
    stat.ev = stat.ev + 1
    if type(unit) == "string" and #stat.units < 12 and not stat.units[unit] then stat.units[unit] = true; stat.units[#stat.units + 1] = unit end
    if type(unit) == "string" and not (unit == "player" or unit:match("^party%d$") or unit:match("^raid%d+$")) then return end      -- the same person also arrives as nameplate / target / focus: that is the same press again
    if type(unit) == "string" and unit ~= "player" and not unitGuid[unit] then ns.Ev.Coalesce("castwatch_roster", .5, C.Refresh) end      -- somebody the list missed (joined late, data not loaded yet): look again
    local g = guidOf(unit); if g then stat.last = ("%s %s %s"):format(tostring(unit), tostring(state), tostring(A.IsSecret(id) and "secret" or id)); push(g, id, state, "unit", unit) end
  end
end
-- the combat log: every cast of someone in range is in it, whoever's unit token the game used
local LOG = { SPELL_CAST_START = "cast", SPELL_CAST_SUCCESS = "done" }
local EV = { UNIT_SPELLCAST_START = ev("cast"), UNIT_SPELLCAST_CHANNEL_START = ev("cast"), UNIT_SPELLCAST_SUCCEEDED = ev("done"), UNIT_SPELLCAST_INTERRUPTED = ev("fail") }
local function wanted() return ns.Modules.IsOn("castwatch") and get("on") ~= false end
function C.Refresh()
  roster()
  if not wanted() then hideSelf(); return end
  if #members > (get("me") ~= false and 1 or 0) or anyEntries() or sample then C.Show() else hideSelf() end
end
function C.Apply()
  if wanted() and not on then
    on = true
    for e, fn in pairs(EV) do ns.Ev.On(e, "castwatch", fn) end      -- one handler per event; anyone not in the group is ignored
    -- the combat log is blocked for add-ons on this client (registering it raises "blocked from UNKNOWN()"), so it is not listened to
    ns.Ev.On("GROUP_ROSTER_UPDATE", "castwatch", function() ns.Ev.Coalesce("castwatch_roster", .5, C.Refresh); ns.Sched.After(3, C.Refresh) end)
    ns.Ev.On("UNIT_NAME_UPDATE", "castwatch", function(_, u) if type(u) == "string" and u:match("^party%d$") then ns.Ev.Coalesce("castwatch_roster", .5, C.Refresh) end end)
    local function redraw() ns.Ev.Coalesce("castwatch_draw", .3, function() if f and f:IsShown() then C.Draw() end end) end
    ns.Ev.On("PLAYER_ENTER_COMBAT", "castwatch", function() swinging = true; redraw() end)
    ns.Ev.On("PLAYER_LEAVE_COMBAT", "castwatch", function() swinging = false; redraw() end)
    ns.Ev.On("START_AUTOREPEAT_SPELL", "castwatch", function() shooting = true; redraw() end)
    ns.Ev.On("STOP_AUTOREPEAT_SPELL", "castwatch", function() shooting = false; redraw() end)
    ns.Ev.On("PLAYER_REGEN_DISABLED", "castwatch", redraw); ns.Ev.On("PLAYER_REGEN_ENABLED", "castwatch", redraw)
    ns.Ev.On("UNIT_FLAGS", "castwatch", function(_, unit) if type(unit) == "string" and (unit:match("^party%d$") or unit:match("^raid%d+$")) then redraw() end end)
    ns.Ev.On("PLAYER_ENTERING_WORLD", "castwatch", function() ns.Ev.Coalesce("castwatch_roster", 1, C.Refresh) end)
    C.Refresh()
  elseif not wanted() and on then
    on = false
    for e in pairs(EV) do ns.Ev.Off(e, "castwatch") end
    ns.Ev.Off("GROUP_ROSTER_UPDATE", "castwatch"); ns.Ev.Off("PLAYER_ENTERING_WORLD", "castwatch")
    for _, e in ipairs({ "UNIT_NAME_UPDATE", "START_AUTOREPEAT_SPELL", "STOP_AUTOREPEAT_SPELL", "PLAYER_ENTER_COMBAT", "PLAYER_LEAVE_COMBAT", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "UNIT_FLAGS" }) do ns.Ev.Off(e, "castwatch") end
    ns.Sched.Stop("castwatch"); running = false; hideSelf()
  elseif on then C.Refresh() end
end
function C.OnLogin()
  C.Share.OnLogin()
  S.OnChange("castwatch", "castwatch", function() C.Apply(); if f and f:IsShown() then C.Draw() end end)
  C.Apply()
end
-- a made-up warlock, for seeing how it looks
function C.Sample()
  ensure(); db().closed = nil
  local t = A.Now()
  local ids = { 686, 686, 172, 980, 1454, 686, 348, 1120 }
  local h = {}
  for i, id in ipairs(ids) do h[#h + 1] = { id = id, t = t - (i - 1) * 1.5, state = "done", n = 1 } end
  hist.sample = h
  sample = { { unit = "sample", guid = "sample", name = "Craz", class = "WARLOCK" } }
  C.Show(true); kick()
  ns.Sched.After(14, function() sample = nil; hist.sample = nil; C.Refresh(); if f and f:IsShown() and not (#members > 0) then hideSelf() end end)
end
function C.Preview()
  ns.Preview.Show("castwatch", "Cast tracker preview", function(p)
    local s = tonumber(get("size")) or 26
    p:Box(0, 0, 250, 12 + s + 20, .05, .06, .08, .9)
    p:Text(6, 6, "Craz", .58, .51, .79, 70)
    local x = 70
    for i, id in ipairs({ 686, 172, 980, 1454, 686 }) do p:Icon(x, 6, s, A.SpellIcon(id) or "Interface\\Icons\\INV_Misc_QuestionMark"); x = x + s + 2 end
    p:Text(6, 10 + s, "Shadow Bolt is newest, the gold frame.", .66, .68, .72, 240)
  end)
end
function C.Status()
  local L = { ("cast tracker: module %s, switch %s, listening %s, raid %s, casts the game hides %d, window shown %s"):format(tostring(ns.Modules.IsOn("castwatch")), tostring(get("on") ~= false), tostring(on), tostring(raid), stat.hidden, tostring(f and f:IsShown() or false)) }
  for _, m in ipairs(members) do
    local h = hist[m.guid] or {}; local names = {}
    for i = 1, math.min(5, #h) do names[#names + 1] = (h[i].id and A.SpellName(h[i].id) or "hidden") .. "(" .. h[i].state .. ")" end
    L[#L + 1] = ("  %s (%s) %s | tracked %s | %d casts | newest: %s"):format(m.name, m.unit, m.class or "?", tostring(not db().off[m.name]), #h, #names > 0 and table.concat(names, ", ") or "none yet")
  end
  if #members == 0 then L[#L + 1] = "  nobody in your group" end
  local seen = {}
  for _, u in ipairs(UNITS) do if u ~= "player" then local ex = A.Yes(_G.UnitExists, u); local nm = ex and clean(A.Safe(_G.UnitName, u)); local gd = ex and clean(A.Safe(_G.UnitGUID, u)); seen[#seen + 1] = ("%s=%s"):format(u, ex and ((nm or "name hidden") .. (gd and "" or ", id hidden") .. (unitGuid[u] and "" or ", NOT in list")) or "none") end end
  L[#L + 1] = "group units: " .. table.concat(seen, "; ")
  L[#L + 1] = ("events seen: unit events %d, combat log casts from your group %d, unit tokens seen [%s]"):format(stat.ev, stat.log, table.concat(stat.units, ", "))
  L[#L + 1] = "last cast seen: " .. stat.last
  local X = C.Share; L[#L + 1] = ("told by their own Mentor: messages sent %d, received %d, hidden casts named %d (both need 5.0.741 or newer)"):format(X.sent, X.got, X.named)
  L[#L + 1] = "(if both counts stay 0 while Craz casts, the game sends no cast events for him; 'secret' means the game hides the spell)"
  return table.concat(L, "\n")
end
-- ---------- casts told by party members (5.0.741): the game hides which spell somebody else casts, their own Mentor knows it ----------
-- "W" = somebody here has the cast tracker open; "C|id,id" = the spells just cast, at most one message a second, only while somebody watches. Its own message name, so quest counts are never held up.
do
  local X = { sent = 0, got = 0, named = 0 }; C.Share = X
  local PRE = "AMNT5C"; local regd, watchedAt, out, listening, pendingOut = false, nil, {}, false, false
  local function grp() return A.Yes(_G.IsInGroup) and not A.Yes(_G.IsInRaid) end
  local function send(t) local I = _G.C_ChatInfo; local fn = I and I.SendAddonMessage or _G.SendAddonMessage; if fn and grp() then pcall(fn, PRE, t, A.Yes(_G.IsInGroup, 2) and "INSTANCE_CHAT" or "PARTY"); X.sent = X.sent + 1 end end
  local function flush() pendingOut = false; if #out > 0 then send("C|" .. table.concat(out, ",")); out = {} end end
  local function mine(_, _, _, id)
    if type(id) ~= "number" or A.IsSecret(id) then return end
    if not (watchedAt and A.Now() - watchedAt < 900 and grp()) then watchedAt = nil; X.Listen(false); return end
    local nm = A.SpellName(id); if nm and SKIP[nm] then return end
    if #out < 6 then out[#out + 1] = id end
    if not pendingOut then pendingOut = true; ns.Sched.After(1, flush) end
  end
  function X.Listen(want) if want and not listening then listening = true; ns.Ev.OnUnit("UNIT_SPELLCAST_SUCCEEDED", "player", "castshare", mine) elseif not want and listening then listening = false; ns.Ev.Off("UNIT_SPELLCAST_SUCCEEDED", "castshare") end end
  function X.Watch() if grp() and wanted() then send("W") end end
  function X.Msg(_, prefix, text, _, sender)
    if prefix ~= PRE or type(text) ~= "string" or A.IsSecret(text) or type(sender) ~= "string" or A.IsSecret(sender) then return end
    local nm = sender:gsub("%-.*$", ""); if nm == A.Safe(_G.UnitName, "player") then return end
    if text == "W" then if S.Get("castwatch", "share") ~= false then watchedAt = A.Now(); X.Listen(true) end return end
    local ids = text:match("^C|([%d,]+)$"); if not (ids and wanted()) then return end
    local g; for _, m in ipairs(members) do if m.name == nm or m.name:gsub("%-.*$", "") == nm then g = m.guid end end; if not g then return end
    X.got = X.got + 1
    local l = {}; for d in ids:gmatch("%d+") do if #l < 6 then l[#l + 1] = tonumber(d) end end
    local h = hist[g] or {}; hist[g] = h; local now = A.Now()
    for i = #l, 1, -1 do      -- newest first: each takes the newest hidden cast of the last seconds
      local hit; for _, e in ipairs(h) do if e.secret and not e.id and e.state ~= "fail" and now - e.t < 5 then hit = e; break end end
      if hit then hit.id, hit.secret, hit.icon = l[i], nil, nil; X.named = X.named + 1 end
    end
    for i = #h, 2, -1 do if h[i].id and h[i].id == h[i - 1].id and h[i].state == "done" and h[i - 1].state == "done" and h[i - 1].t - h[i].t < 3 then h[i - 1].n = (h[i - 1].n or 1) + (h[i].n or 1); table.remove(h, i) end end
    if f and f:IsShown() then C.Draw() end
  end
  function X.OnLogin()
    if not regd then regd = true; local r = _G.C_ChatInfo and _G.C_ChatInfo.RegisterAddonMessagePrefix or _G.RegisterAddonMessagePrefix; if r then pcall(r, PRE) end end
    ns.Ev.On("CHAT_MSG_ADDON", "castshare", X.Msg)
    ns.Ev.On("GROUP_ROSTER_UPDATE", "castshare", function() ns.Ev.Coalesce("castsharew", 4, X.Watch) end)
    ns.Sched.After(15, X.Watch); ns.Sched.Every("castsharew", 300, X.Watch)
  end
end
S.Define("castwatch", {
  { key = "share", default = true, kind = "check", label = "Share", tip = "The game hides which spells other players cast. With this on, your Mentor tells party members who have the cast tracker open what you cast, and theirs tells you. Party only, and only while somebody watches.", tab = "Window" },
  { key = "on", default = true, kind = "check", label = "Cast tracker", tip = "A small window showing what your party members are pressing, as they press it: one row per person with the icons of their latest spells, newest first. Hover an icon to read the spell.", tab = "Window", preview = true },
  { key = "me", default = true, kind = "check", label = "Include me", tip = "Show your own casts too.", tab = "Window", preview = true },
  { key = "count", default = 8, kind = "slider", min = 3, max = 14, step = 1, label = "Spells per person", tip = "How many of their latest spells to show.", tab = "Window", preview = true },
  { key = "size", default = 26, kind = "slider", min = 16, max = 44, step = 1, label = "Icon size", tip = "How big each spell icon is.", tab = "Window", preview = true },
  { key = "fade", default = 25, kind = "slider", min = 0, max = 90, step = 5, label = "Forget after", tip = "Forget after (seconds). Spells fade out after this long. 0 keeps them until they are pushed out by newer ones.", tab = "Window" },
  { key = "names", default = true, kind = "check", label = "Newest spell name", tip = "Under each name, the name of the spell they cast last.", tab = "Window", preview = true },
  { key = "dir", default = "left", kind = "choice", label = "Newest on the", tip = "Which end of the row the newest spell appears at.", choices = { { "left", "Left", "Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Up" }, { "right", "Right", "Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up" } }, tab = "Window", preview = true },
  { key = "combat", default = true, kind = "check", label = "Fighting marker", tip = "A small swords icon in front of the name of anyone who is in combat, and a sword in front of yours while you are auto-attacking. The game only tells add-ons about your own swings, so for others it shows that they are fighting, not what with.", tab = "Window", preview = true },
  { key = "noauto", default = true, kind = "check", label = "Hide auto shots", tip = "Hide wand and Auto Shot. These repeat all the time and would fill the row.", tab = "Window" },
})
ns.Mark("Helpers/CastWatch")

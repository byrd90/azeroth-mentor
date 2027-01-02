-- Party: who is in your group (level, zone, distance, an arrow to find them), your online friends with an Invite button, and which party
-- members also run Azeroth Mentor. Mentors say hello (version, class, level only) over the addon channel, never in chat, once a minute
-- and only while you are in a group. Mentor never invites anyone on its own: you click. Listens only while the module is on.
local ns = AzerothMentor5NS
local Pt = {}
ns.Party = Pt
local S, A, W = ns.Settings, ns.Api, ns.Window
local function get(k) return S.Get("party", k) end
local PREFIX = "AMNT5"
local peers = {}   -- short name -> { v, class, level, t }
local stat = { sent = 0, got = 0, bad = 0 }
local function short(n) if type(n) ~= "string" or A.IsSecret(n) then return nil end return (n:gsub("[%-%s].*$", "")) end
local function me() return short(A.Safe(_G.UnitName, "player")) end
local function inGroup() return A.Yes(_G.IsInGroup) end
local function inRaid() return A.Yes(_G.IsInRaid) end
local function channel()
  if _G.LE_PARTY_CATEGORY_INSTANCE and A.Yes(_G.IsInGroup, _G.LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
  return inRaid() and "RAID" or "PARTY"
end

-- ---------- who is in the group ----------
function Pt.Units()
  local out = {}
  local n = A.Num(A.Safe(_G.GetNumGroupMembers)) or 0
  if inRaid() then for i = 1, math.min(10, n) do out[#out + 1] = "raid" .. i end
  else for i = 1, 4 do out[#out + 1] = "party" .. i end end
  return out
end
function Pt.Friends()
  local out = {}
  local FL = _G.C_FriendList
  if FL and FL.GetNumFriends and FL.GetFriendInfoByIndex then
    local nf = A.Num(A.Safe(FL.GetNumFriends)) or 0
    for i = 1, nf do
      local t = A.Safe(FL.GetFriendInfoByIndex, i)
      if type(t) == "table" and t.connected == true and type(t.name) == "string" then out[#out + 1] = { name = t.name, level = t.level, class = t.className, area = t.area } end
    end
  end
  return out
end
local function members()
  local out = {}; local m = me(); if m then out[m] = "player" end
  for _, u in ipairs(Pt.Units()) do if A.Yes(_G.UnitExists, u) then local nm = short(A.Safe(_G.UnitName, u)); if nm then out[nm] = u end end end
  return out
end

-- ---------- hello over the addon channel ----------
local function reg() if Pt.reg then return end local f = _G.C_ChatInfo and _G.C_ChatInfo.RegisterAddonMessagePrefix or _G.RegisterAddonMessagePrefix; if f then pcall(f, PREFIX); Pt.reg = true end end
Pt.Reg, Pt.PREFIX = reg, PREFIX
-- 5.0.505: the hello also carries your professions and their levels ("Mining:175,Herbalism:80"), so a node's tooltip can say which Mentor users in the group can gather it
function Pt.MyProfs()
  local out = {}
  if _G.GetNumSkillLines and _G.GetSkillLineInfo then
    local n = A.Num(A.Safe(_G.GetNumSkillLines)) or 0
    for i = 1, n do
      local ok, nm, hd, _, rank = pcall(_G.GetSkillLineInfo, i)
      if ok and type(nm) == "string" and not hd and type(rank) == "number" and rank > 0 and not nm:find("[|:,]") then out[#out + 1] = nm .. ":" .. rank end
      if #out >= 10 then break end
    end
  end
  return table.concat(out, ",")
end
-- ---------- a newer Mentor is out (5.0.681) ----------
-- An add-on cannot look at a website. The hello above already carries the version, and once per login a one-line hello goes to the guild; when two different players run a
-- newer Mentor, one card says so. Players in Dev mode do not count (they run builds that are not out). One player alone is never believed. It only tells, it downloads nothing.
local newer, U, guildAt = {}, {}, nil
Pt.Up = U
function Pt.RelFlag() return (ns.DevMode and ns.DevMode()) and "d" or "r" end
local function vnum(v) if type(v) ~= "string" or #v > 9 then return nil end local a, b, c = v:match("^(%d%d?)%.(%d%d?)%.(%d%d?%d?)$"); return a and tonumber(a) * 1e6 + tonumber(b) * 1e3 + tonumber(c) or nil end
local function sendRaw(text, ch) local f = (_G.C_ChatInfo and _G.C_ChatInfo.SendAddonMessage) or _G.SendAddonMessage; if f then reg(); pcall(f, PREFIX, text, ch) end end
function Pt.Send(text) if inGroup() and get("hello") ~= false and ns.Modules.IsOn("party") then sendRaw(text, channel()); return true end return false end
function U.GuildHello() if get("hello") ~= false and A.Yes(_G.IsInGuild) then guildAt = A.Now(); sendRaw("V|" .. tostring(ns.version) .. "|" .. Pt.RelFlag(), "GUILD") end end
-- the version two players agree on: the second highest of what was heard
function U.Newest()
  local l, mine = {}, vnum(ns.version) or 0
  for _, v in pairs(newer) do if vnum(v) and vnum(v) > mine then l[#l + 1] = v end end
  table.sort(l, function(a, b) return vnum(a) > vnum(b) end)
  return l[2]
end
function U.Card(v)
  ns.Dock.Show("newmentor", { title = "Update", icon = "Interface\\Icons\\INV_Misc_Note_01", w = 280, nobadge = true,
    rows = { { type = "line", text = ("Mentor %s is out. You have %s."):format(v, tostring(ns.version)) } }, lineTypes = { { key = "line", label = "Lines" } },
    tip = "Two or more players near you run a newer Mentor. Mentor cannot download anything itself: AM Updater (on the site) does, or get it where you got this one. Right-click to snooze. Off: Party > Updates.",
    buttons = { { "Site", function() if ns.Load("ui") ~= false and ns.Shell and ns.Shell.Site then ns.Shell.Site() end end } } })
end
local function tell()
  if U.told or get("updates") == false then return end
  local v = U.Newest(); if not v then return end
  if A.InCombat() then ns.Sched.After(20, tell); return end
  U.told = v; if ns.Disk.Look() then return end      -- already on this PC: the reload card (Core/Lazy.lua) says so
  U.Card(v)
end
function U.Heard(who, v, flag)
  local n, mine = vnum(v), vnum(ns.version); if not (n and mine and who) then return end
  if flag == "r" and n > mine and math.floor(n / 1e6) <= math.floor(mine / 1e6) + 1 then
    if newer[who] ~= v then local c = 0; for _ in pairs(newer) do c = c + 1 end; if c < 50 or newer[who] then newer[who] = v; ns.Ev.Coalesce("mentornewer", 5, tell) end end
  end
  return n < mine
end
function Pt.Hello()
  if not inGroup() or get("hello") == false then return end
  reg()
  local send = (_G.C_ChatInfo and _G.C_ChatInfo.SendAddonMessage) or _G.SendAddonMessage; if not send then return end
  local _, cls = A.Safe(_G.UnitClass, "player"); local lv = A.Num(A.Safe(_G.UnitLevel, "player"))
  pcall(send, PREFIX, ("H|%s|%s|%s|%s"):format(tostring(ns.version), type(cls) == "string" and cls or "", tostring(lv or ""), (ns.Settings and ns.Settings.Get("gear", "party")) and "1" or "0") .. "|" .. Pt.MyProfs() .. "|" .. Pt.RelFlag(), channel())
  stat.sent = stat.sent + 1
end
local function onAddon(_, prefix, text, _, sender)
  if prefix ~= PREFIX or type(text) ~= "string" or A.IsSecret(text) then return end
  if text:sub(1, 2) == "P|" then if ns.Toasts and ns.Toasts.PartyMsg then ns.Toasts.PartyMsg(text, sender) end return end      -- quest counts (Toasts.lua)
  local nm = short(sender); if not nm or nm == me() then return end
  local tag, v, cls, lv, sp, pf, rel = strsplit("|", text)
  if tag == "V" then      -- a guild hello: someone with an older Mentor hears ours back, at most once in ten minutes
    if U.Heard(nm, v, cls) and Pt.RelFlag() == "r" and (not guildAt or A.Now() - guildAt > 600) then ns.Ev.Coalesce("mentorguild", 3 + (tonumber(tostring(A.Safe(_G.UnitGUID, "player")):match("(%x)$") or "0", 16) or 0) / 3, U.GuildHello) end
    return
  end
  if tag == "Q" or tag == "D" or tag == "N" or tag == "R" then if Pt.PullMsg then Pt.PullMsg(tag, text, sender, nm) end return end   -- a report request or answer (PartyPull.lua)
  if tag ~= "H" then stat.bad = stat.bad + 1; return end
  stat.got = stat.got + 1
  U.Heard(nm, v, rel)
  peers[nm] = { v = v, class = (cls ~= "" and cls) or nil, level = tonumber(lv), t = A.Now(), full = sender, says = (sp == "1") }
  if type(pf) == "string" and pf ~= "" then local t = {}; for nm2, r in pf:gmatch("([^:,]+):(%d+)") do t[nm2] = tonumber(r) end peers[nm].profs = t end
  Pt.Dirty()
end
-- 5.0.522: the professions another Mentor user told us about ({ Mining = 175 }), for the gather turn card
function Pt.PeerVersion(nm) local p = peers[nm] or peers[short(nm) or ""]; return p and p.v, p and vnum(p.v) end
function Pt.PeerProfs(nm) local p = peers[nm]; return p and p.profs end
-- every Mentor user in the group including you: { name, unit, v, class, level, lead }, leader first then by name
function Pt.Users()
  local mem, now = members(), A.Now()
  local list, m = {}, me()
  if m then list[#list + 1] = { name = m, unit = "player", v = ns.version, says = (ns.Settings.Get("gear", "party") == true) } end
  for nm, p in pairs(peers) do
    if mem[nm] and now - p.t < 150 then list[#list + 1] = { name = nm, unit = mem[nm], v = p.v, class = p.class, level = p.level, full = p.full, says = p.says }
    elseif not mem[nm] or now - p.t >= 150 then peers[nm] = nil end
  end
  for _, u in ipairs(list) do u.lead = (A.Yes(_G.UnitIsGroupLeader, u.unit)) and 0 or 1 end
  table.sort(list, function(a, b) if a.lead ~= b.lead then return a.lead < b.lead end return a.name < b.name end)
  return list
end

-- one Mentor speaks: when several people in the group run Mentor, only the best-ranked one (leader first, then by name) posts the upgrade line in party chat.
-- Second guard: if a "[Azeroth Mentor]" line for the same item already showed in chat in the last 8 seconds, nobody repeats it.
local seen = {}
local function onChat(_, text)
  if type(text) ~= "string" or A.IsSecret(text) or not text:find("^%[Azeroth Mentor%]") then return end
  for id in text:gmatch("item:(%d+)") do seen[id] = A.Now() end
end
function Pt.ShouldSpeak(id)
  if get("oneSpeaker") == false then return true, "off" end
  if id and seen[id] and A.Now() - seen[id] < 8 then return false, "someone already posted it" end
  local all = Pt.Users(); local l = {}
  for _, u in ipairs(all) do if u.name == me() or u.says == true then l[#l + 1] = u end end   -- 5.0.304: only Mentor users that have the party line turned on can be the speaker
  if #l <= 1 then return true, "only Mentor user with the party line on" end
  if l[1].name == me() then return true, "highest rank of " .. #l end
  return false, l[1].name .. " speaks (" .. #l .. " Mentor users)"
end

-- ---------- Notes (5.0.730): who you grouped with, and what you wrote about them ----------
-- Kept on this PC only, for all your characters; nothing is sent. People without a note are forgotten after the newest 150.
local N = {}; Pt.Notes = N
local MARK = { good = { "Good", .45, 1, .5 }, bad = { "Avoid", 1, .45, .4 } }
local function people() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.people or {}; AzerothMentor5DB.m.people = d; return d end
local function clean(n) if type(n) ~= "string" or A.IsSecret(n) or n == "" then return nil end return (n:gsub("%-.*$", "")) end
local function unixt() return A.Num(A.Safe(_G.time)) or 0 end
function N.Get(name) name = clean(name); return name and people()[name] or nil end
function N.Ago(t)
  local d = math.floor((unixt() - (t or 0)) / 86400); if d < 1 then return "today" elseif d == 1 then return "yesterday" elseif d < 60 then return d .. " days ago" end return math.floor(d / 30) .. " months ago"
end
function N.Set(name, text, mark)
  name = clean(name); if not name then return end
  local p = people()[name] or { n = 0 }
  text = type(text) == "string" and text:gsub("[|\n\r]", " "):gsub("^%s+", ""):gsub("%s+$", ""):sub(1, 160) or ""
  p.note = text ~= "" and text or nil; p.mark = MARK[mark] and mark or nil
  if not p.note and not p.mark and (p.n or 0) == 0 then people()[name] = nil else people()[name] = p end
  Pt.Dirty()
end
function N.Text(p, short)      -- "Avoid: left the dungeon" / nil
  if not (p and (p.note or p.mark)) then return nil end
  local m = MARK[p.mark]; return (m and (m[1] .. (p.note and ": " or "")) or "") .. (p.note or ""), m and m[2] or 1, m and m[3] or .85, m and m[4] or .5
end
local here = {}      -- who is in the group now, so joining is told once
function N.Roster()
  if get("notes") == false then return end
  local now, seenNow = unixt(), {}
  if inGroup() and not inRaid() then
    for _, u in ipairs(Pt.Units()) do
      local nm = A.Yes(_G.UnitExists, u) and A.Yes(_G.UnitIsPlayer, u) and clean(A.Safe(_G.UnitName, u))
      if nm and nm ~= _G.UNKNOWNOBJECT and nm ~= "Unknown" then
        seenNow[nm] = true
        local p = people()[nm] or { n = 0 }; people()[nm] = p
        local _, cl = A.Safe(_G.UnitClass, u); p.c = A.Str(cl) or p.c
        if not here[nm] then
          if now - (p.t or 0) > 3600 then p.n = (p.n or 0) + 1 end      -- a reload or a short disconnect is the same time
          local t = N.Text(p); if t and get("noteJoin") ~= false then ns.Say(A.ClassText(nm, p.c) .. " is in your group. " .. t) end
        end
        p.t = now
        if A.Yes(_G.IsInInstance) then p.w = A.Str(A.Safe(_G.GetInstanceInfo)) or p.w end
      end
    end
  end
  here = seenNow
  local l = {}; for k, p in pairs(people()) do if not p.note and not p.mark then l[#l + 1] = { k, p.t or 0 } end end
  if #l > 150 then table.sort(l, function(a, b) return a[2] > b[2] end); for i = 151, #l do people()[l[i][1]] = nil end end
end
function N.Recent(max)      -- people you noted or grouped with, not in the group now: noted ones first, then the newest
  local l = {}; for k, p in pairs(people()) do if not here[k] then l[#l + 1] = { k, p } end end
  table.sort(l, function(a, b) local x, y = (a[2].note or a[2].mark) and 1 or 0, (b[2].note or b[2].mark) and 1 or 0; if x ~= y then return x > y end; if (a[2].t or 0) ~= (b[2].t or 0) then return (a[2].t or 0) > (b[2].t or 0) end return a[1] < b[1] end)
  while #l > (max or 40) do l[#l] = nil end return l
end
local nw
function N.Open(name)
  if name == "target" then
    name = A.Yes(_G.UnitIsPlayer, "target") and clean(A.Safe(_G.UnitName, "target")); if not name then ns.Say("Target a player first."); return end
    local _, cl = A.Safe(_G.UnitClass, "target"); N.cls = A.Str(cl)
  else name = clean(name); N.cls = nil end
  if not name then return end
  if not nw then
    nw = W.New({ key = "partynote", title = "Note", w = 300, h = 130 })
    nw.who = nw.body:CreateFontString(nil, "OVERLAY", "GameFontNormal"); nw.who:SetPoint("TOPLEFT", 2, 0)
    nw.sub = nw.body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); nw.sub:SetPoint("TOPRIGHT", -2, -2)
    local e = CreateFrame("EditBox", nil, nw.body); e:SetAutoFocus(false); e:SetFontObject("ChatFontNormal"); e:SetTextInsets(6, 6, 0, 0); e:SetHeight(24); e:SetMaxLetters(160); e:SetPoint("TOPLEFT", 0, -20); e:SetPoint("TOPRIGHT", 0, -20)
    e.bg = W.fill(e, "BACKGROUND", "field", nil, "field"); e.bg:SetAllPoints()
    e:SetScript("OnEscapePressed", function(s) s:ClearFocus(); nw:Hide() end); e:SetScript("OnEnterPressed", function(s) s:ClearFocus(); N.Save() end); nw.e = e
    nw.good = W.Button(nw.body, "Good", function() nw.mark = nw.mark ~= "good" and "good" or nil; N.PaintNote() end, 64, 20); nw.good:SetPoint("TOPLEFT", 0, -50); W.Tip(nw.good, "Good", "Someone you would like to group with again. Click again to take the mark off.", "ANCHOR_TOP")
    nw.bad = W.Button(nw.body, "Avoid", function() nw.mark = nw.mark ~= "bad" and "bad" or nil; N.PaintNote() end, 64, 20); nw.bad:SetPoint("LEFT", nw.good, "RIGHT", 4, 0); W.Tip(nw.bad, "Avoid", "Someone you would rather not group with. Only you see this.", "ANCHOR_TOP")
    nw.save = W.Button(nw.body, "Save", function() N.Save() end, 64, 20); nw.save:SetPoint("TOPRIGHT", 0, -50)
  end
  local p = people()[name] or {}
  nw.name, nw.mark = name, p.mark; nw.who:SetText(A.ClassText(name, p.c or N.cls)); nw.sub:SetText((p.n or 0) > 0 and ("grouped %d time%s, %s"):format(p.n, p.n == 1 and "" or "s", N.Ago(p.t)) or "")
  nw.e:SetText(p.note or ""); nw:Show(); nw:Raise(); N.PaintNote(); nw.e:SetFocus()
end
function N.PaintNote() for k, b in pairs({ good = nw.good, bad = nw.bad }) do b.primary = (nw.mark == k) or nil; b.paint(b, b.hot) end end
function N.Save()
  local p = people()[nw.name]; N.Set(nw.name, nw.e:GetText(), nw.mark); p = people()[nw.name]; if p and N.cls and not p.c then p.c = N.cls end
  nw:Hide()
end
ns.Tips.Add("unit", "partynote", function(tt, _, out)
  if not tt or get("notes") == false or not ns.Modules.IsOn("party") then return end
  local _, u = A.Safe(tt.GetUnit, tt); if type(u) ~= "string" or A.IsSecret(u) or not A.Yes(_G.UnitIsPlayer, u) then return end
  local p = N.Get(A.Safe(_G.UnitName, u)); if not p then return end
  local t, r, g, b = N.Text(p); if t then ns.Tips.Line(out, t, nil, r, g, b) end
  if (p.n or 0) > 0 and not here[clean(A.Safe(_G.UnitName, u))] then ns.Tips.Small(out, ("Grouped %d time%s, last %s%s"):format(p.n, p.n == 1 and "" or "s", N.Ago(p.t), p.w and (" (" .. p.w .. ")") or ""), .6, .62, .68) end
end, 66)
ns.Tips.Want("unit", "partynote")

-- ---------- the window ----------
local win
local ROWS, RH = 14, 24
local off = 0
local function classColor(tok) local c = tok and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[tok]; if c then return ("|cff%02x%02x%02x"):format(c.r * 255, c.g * 255, c.b * 255) end return "|cffffffff" end
local function classIcon(tok) local tc = tok and _G.CLASS_ICON_TCOORDS and _G.CLASS_ICON_TCOORDS[tok]; if type(tc) == "table" then return "Interface\\TargetingFrame\\UI-CLASSES-CIRCLES", tc end end
local function tokenOf(name)
  if type(name) ~= "string" then return nil end
  for _, tbl in ipairs({ _G.LOCALIZED_CLASS_NAMES_MALE or {}, _G.LOCALIZED_CLASS_NAMES_FEMALE or {} }) do for tok, nm in pairs(tbl) do if nm == name then return tok end end end
end
function Pt.Lines()
  local out = {}
  local P = ns.Places
  local map, px, py = P and P.Here and P.Here()
  out[#out + 1] = { head = "Your group", rgb = { .45, .9, .55 } }
  local any = false
  for _, u in ipairs(Pt.Units()) do
    if A.Yes(_G.UnitExists, u) then
      any = true
      local name = A.Safe(_G.UnitName, u); local _, tok = A.Safe(_G.UnitClass, u)
      local lv, online = A.Num(A.Safe(_G.UnitLevel, u)), A.Safe(_G.UnitIsConnected, u)
      local d
      if map and px and P.UnitPos then local ux, uy = P.UnitPos(u, map); if ux then d = P.Vector(map, px, py, ux, uy) end end
      local nt = N.Text(N.Get(name))
      out[#out + 1] = { name = tostring(name or u), class = tok, note1 = clean(name), right = ("Level %s%s%s"):format(tostring(lv or "?"), online == false and "  offline" or "", d and ("   %d yd"):format(d) or "") .. (nt and ("   " .. nt) or ""),
        tip = "Click: an arrow that leads you to them (works outside dungeons). Right-click: write a note.",
        click = function()
          local m = P and P.Here and P.Here(); if not m then ns.Say("Mentor can't see positions here."); return end
          P.Lead({ label = tostring(name or u), map = m, get = function() return P.UnitPos(u, m) end })
        end }
    end
  end
  if not any then out[#out + 1] = { note = "Not in a group. Invite a friend, or use /invite." } end
  out[#out + 1] = { head = "Mentor users in your group", rgb = { .68, .62, 1 } }
  local users = Pt.Users()
  if #users <= 1 then out[#out + 1] = { note = "No other Mentor users here yet." } end
  for _, u in ipairs(users) do
    if u.unit ~= "player" or #users > 1 then
      local rel = (u.unit == "player") and "you" or ((u.v == ns.version) and "same version" or ("different version (yours is " .. tostring(ns.version) .. ")"))
      out[#out + 1] = { name = u.name .. (u.unit == "player" and " (you)" or ""), class = u.class, right = ("Mentor %s  %s%s%s"):format(tostring(u.v or "?"), rel, u.level and ("  level " .. u.level) or "", u.lead == 0 and "  leader" or ""),
        tip = "Sent by their Mentor over the addon channel; nothing is typed in chat." }
    end
  end
  out[#out + 1] = { head = "Friends online", rgb = { .45, .75, 1 } }
  local fl = Pt.Friends()
  if #fl == 0 then out[#out + 1] = { note = "No friends are online right now." } end
  for _, fr in ipairs(fl) do
    out[#out + 1] = { name = fr.name, class = tokenOf(fr.class), right = ("Level %s %s  %s"):format(tostring(fr.level or "?"), tostring(fr.class or ""), tostring(fr.area or "?")), tip = "Click to invite " .. fr.name .. ".",
      click = function()
        if _G.C_PartyInfo and _G.C_PartyInfo.InviteUnit then _G.C_PartyInfo.InviteUnit(fr.name) elseif _G.InviteUnit then _G.InviteUnit(fr.name) end
        ns.Say("Invited " .. fr.name .. ".")
      end }
  end
  if get("notes") ~= false then
    local rl = N.Recent(40)
    if #rl > 0 then out[#out + 1] = { head = "Notes and recent", rgb = { 1, .82, .3 } } end
    for _, e in ipairs(rl) do
      local nm, p = e[1], e[2]; local t, r, g, b = N.Text(p)
      out[#out + 1] = { name = nm, class = p.c, note1 = nm, right = (t and ("|cff%02x%02x%02x%s|r   "):format(r * 255, g * 255, b * 255, t) or "") .. ("%s%s"):format(N.Ago(p.t), p.w and ("  " .. p.w) or ""), tip = (t and (t .. "\n") or "") .. "Click: write a note about " .. nm .. ".", click = function() N.Open(nm) end }
    end
  end
  return out
end
function Pt.Paint()
  local f = win; if not (f and f:IsShown()) then return end
  local lines = Pt.Lines(); off = math.max(0, math.min(off, math.max(0, #lines - ROWS)))
  do      -- the banner: how big the group is, and who else is around
    local n = 0; for _, u in ipairs(Pt.Units()) do if A.Yes(_G.UnitExists, u) then n = n + 1 end end
    local us, fr = math.max(0, #Pt.Users() - 1), #Pt.Friends(); local notes = 0; for _, q in pairs(people()) do if type(q) == "table" and (q.note or q.mark) then notes = notes + 1 end end
    W.Banner(f, { icon = "Interface\\Icons\\INV_Misc_Head_Human_01", tint = { .45, .8, .6 }, a = n > 0 and ("Group of " .. (n + 1)) or "No group", b = n > 0 and "Click: arrow" or "Recent below",
      chips = { { "Mentor", tostring(us), { .68, .62, 1 }, { "Mentor users", "Others in your group who use Azeroth Mentor." } }, { "Friends", tostring(fr), { .45, .75, 1 }, { "Friends", "Friends who are online now." } }, { "Notes", tostring(notes), { 1, .82, .3 }, { "Notes", "Players you wrote a note about or marked." } } } })
  end
  for i = 1, ROWS do
    local r, e = f.rows[i], lines[off + i]
    if not e then r:Hide()
    else
      r:Show(); r.e = e; W.Dress(r, { i = off + i, head = e.head, rgb = e.rgb, edge = not e.head and not e.note and (W.ClassRGB(e.class) or { .5, .52, .6 }) or nil })
      r.a:ClearAllPoints(); r.a:SetPoint("LEFT", (e.head or e.note) and 10 or 34, 0); r.a:SetWidth(e.note and 500 or e.head and 400 or 172)
      if e.head then r.ic:Hide(); local c = e.rgb or { .62, .85, 1 }; r.a:SetText(("|cff%02x%02x%02x%s|r"):format(c[1] * 255, c[2] * 255, c[3] * 255, e.head)); r.b:SetText("")
      elseif e.note then r.ic:Hide(); r.a:SetText("|cffa4a7b3" .. e.note .. "|r"); r.b:SetText("")
      else
        local tex, tc = classIcon(e.class)
        if tex then r.ic:SetTexture(tex); r.ic:SetTexCoord(tc[1], tc[2], tc[3], tc[4]); r.ic:Show() else r.ic:Hide() end
        r.a:SetText(classColor(e.class) .. e.name .. "|r"); r.b:SetText(e.right or "")
      end
    end
  end
  f.count:SetText(("%d-%d of %d"):format(#lines > 0 and off + 1 or 0, math.min(#lines, off + ROWS), #lines))
end
function Pt.Dirty() if win and win:IsShown() then ns.Ev.Coalesce("partyrepaint", 0.3, Pt.Paint) end end
function Pt.Open()
  if not win then
    local f = W.New({ key = "party", title = "Party", w = 560, h = 172 + ROWS * RH + 30 }); win = f; f.headTop = 0; f.rows = {}
    for i = 1, ROWS do
      local r = CreateFrame("Button", nil, f.body); r:SetHeight(RH); r:SetPoint("TOPLEFT", 0, -102 - (i - 1) * RH); r:SetPoint("RIGHT", f.body, "RIGHT", -2, 0)
      r.bg = W.fill(r, "BACKGROUND", { 1, 1, 1 }, 0); r.bg:SetAllPoints()
      r.ic = r:CreateTexture(nil, "ARTWORK"); r.ic:SetSize(19, 19); r.ic:SetPoint("LEFT", 8, 0)
      r.a = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.a:SetPoint("LEFT", 34, 0); r.a:SetWidth(172); r.a:SetJustifyH("LEFT"); r.a:SetWordWrap(false)
      r.b = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); r.b:SetPoint("LEFT", 208, 0); r.b:SetPoint("RIGHT", -4, 0); r.b:SetJustifyH("LEFT"); r.b:SetWordWrap(false)
      r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
      r:SetScript("OnClick", function(s, mb) if mb == "RightButton" then if s.e and s.e.note1 then N.Open(s.e.note1) end return end if s.e and s.e.click then s.e.click(); ns.Ev.Coalesce("partyrepaint", 0.3, Pt.Paint) end end)
      r:SetScript("OnEnter", function(s) if s.e and s.e.tip and _G.GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); GameTooltip:AddLine(s.e.tip, 1, 1, 1, true); GameTooltip:Show() end end)
      r:SetScript("OnLeave", function() if _G.GameTooltip then GameTooltip:Hide() end end)
      f.rows[i] = r
    end
    f.count = f.body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); f.count:SetPoint("BOTTOMLEFT", 2, 6)
    f:EnableMouseWheel(true); f:SetScript("OnMouseWheel", function(_, d) off = math.max(0, off - d * 3); Pt.Paint() end)
  end
  win:Show(); Pt.Hello(); Pt.Paint()
end

-- ---------- listening ----------
local active = false
local EV = { CHAT_MSG_PARTY = onChat, CHAT_MSG_PARTY_LEADER = onChat, CHAT_MSG_INSTANCE_CHAT = onChat, CHAT_MSG_INSTANCE_CHAT_LEADER = onChat, CHAT_MSG_ADDON = onAddon, GROUP_ROSTER_UPDATE = function() Pt.Hello(); Pt.Dirty(); ns.Ev.Coalesce("partynotes", 2, N.Roster) end, SKILL_LINES_CHANGED = function() ns.Ev.Coalesce("partyskill", 5, Pt.Hello) end }
function Pt.Apply()
  local want = ns.Modules.IsOn("party")
  if want and not active then
    active = true
    for e, fn in pairs(EV) do ns.Ev.On(e, "party", fn) end
    ns.Sched.Every("partyhello", 60, Pt.Hello, inGroup)   -- once a minute, only while you are in a group
    ns.Sched.After(40, function() if active then U.GuildHello() end end); ns.Sched.After(12, function() if active and inGroup() then N.Roster() end end)
  elseif not want and active then
    active = false
    for e in pairs(EV) do ns.Ev.Off(e, "party") end
    ns.Sched.Stop("partyhello"); peers = {}
  end
end
function Pt.OnLogin() S.OnChange("party", "party", Pt.Apply); Pt.Apply() end
function Pt.Status()
  local n = 0; for _ in pairs(peers) do n = n + 1 end
  local T = ns.Tips
  local node = ("\nNode tooltips: setting %s | object lines last ran %s (%s) | last node seen: %s"):format(tostring(S.Get("party", "profTip") ~= false),
    (T and T.objAt) and (("%.0f s ago"):format((_G.GetTime and GetTime() or 0) - T.objAt)) or "never", tostring(T and T.objVia or "-"), tostring(Pt.lastNode or "none"))
  local gs = _G.AzerothMentor5DB and _G.AzerothMentor5DB.m and _G.AzerothMentor5DB.m.gatherSeen; local sg = {}
  for prof, t in pairs(gs or {}) do local nm = {}; for who in pairs(t) do nm[#nm + 1] = who end; table.sort(nm); sg[#sg + 1] = prof .. ": " .. table.concat(nm, ", ") end
  node = node .. "\nSeen gathering: " .. (#sg > 0 and table.concat(sg, " | ") or "nobody yet")
  return node:sub(2) .. "\n" .. ("party: %s, in a group %s, hellos sent %d, received %d (bad %d), Mentor users seen now %d, hello switch %s"):format(active and "listening" or "off", inGroup() and "yes" or "no", stat.sent, stat.got, stat.bad, n, get("hello") == false and "off" or "on")
end
function Pt.Preview()
  ns.Preview.Show("party", "Party preview", function(p)
    p:Box(0, 0, 300, 74, .09, .09, .12, .96); p:Text(8, 6, "Your group", .62, .85, 1, 280); p:Text(8, 26, "Demo Warrior   Level 12   34 yd", .9, .9, .9, 280); p:Text(8, 46, "Demo Priest    Mentor 5.0  same version", .7, .7, .8, 280)
  end)
end
-- the group's gatherers: a node that says "Requires Mining (175)" lists who in the group has Mining and at what level (Mentor users only: the game gives no way to read anyone else's skills)
local function skillOf(profs, want) if profs then for nm, r in pairs(profs) do if nm:lower() == want:lower() then return r end end end end
local NODEPROF = { Mining = 1, Herbalism = 1, Skinning = 1, Engineering = 1, Blacksmithing = 1, Enchanting = 1, Fishing = 1, Lockpicking = 1 }
ns.Tips.Add("object", "partyprof", function(tt, data, out)
  if not (ns.Modules.IsOn("party") and S.Get("party", "profTip") ~= false and inGroup()) then return end
  local name = (tt.GetName and tt:GetName()) or "GameTooltip"
  local prof, req
  for i = 2, math.min(tt:NumLines() or 0, 12) do
    local fs = _G[name .. "TextLeft" .. i]; local t = fs and fs:GetText()
    if type(t) == "string" and not A.IsSecret(t) then
      -- 5.0.671: the game's own line is only "Requires Mining"; the "(125)" is added by Mentor's Small helpers, often a moment after this runs, so the number is not needed here
      local plain = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:]*:", ""):gsub("|r", "")
      local a = plain:match("^Requires (%a[%a ]*)"); if not a and plain:find("%(%d+%)") then a = plain:match("^(%a[%a ]-) %(%d+%)$") end
      a = a and a:gsub("%s+$", "")
      if a and NODEPROF[a] then prof, req = a, tonumber(plain:match("%((%d+)%)")); break end
    end
  end
  if not prof then return end
  if not req and ns.SmallHelp and rawget(ns.SmallHelp, "NodeNeed") then local f1 = _G[name .. "TextLeft1"]; req = ns.SmallHelp.NodeNeed(f1 and f1:GetText()) end
  Pt.lastNode = prof .. " " .. tostring(req)
  -- 5.0.673: one line per person: the skill and whether it is enough. Exact for Mentor users; for the others the least it must be ("125+", from what you saw them gather), and what their level allows.
  local rows, unk = {}, {}
  local mem = members()
  local function tint(nm)      -- a name in its class colour
    local u = nm == "You" and "player" or mem[nm]; local _, cl; if u and _G.UnitClass then _, cl = A.Safe(_G.UnitClass, u) end
    local c = type(cl) == "string" and not A.IsSecret(cl) and ((_G.CUSTOM_CLASS_COLORS or _G.RAID_CLASS_COLORS) or {})[cl]
    return c and ("|cff%02x%02x%02x%s|r"):format(math.floor(c.r * 255 + .5), math.floor(c.g * 255 + .5), math.floor(c.b * 255 + .5), nm) or nm
  end
  local function row(nm, rank, skill, word, hex) rows[#rows + 1] = { nm = nm, rank = rank, r = (skill and ("|cffffffff" .. skill .. "|r  ") or "") .. "|cff" .. hex .. word .. "|r" } end
  local function exact(nm, r) if not r then return false end if not req then row(nm, 2, r, "has it", "9adfff") elseif r >= req then row(nm, 1, r, "can", "66ff77") else row(nm, 4, r, "too low", "ff6655") end return true end
  exact("You", skillOf((function() local t = {}; for nm2, r in (Pt.MyProfs() or ""):gmatch("([^:,]+):(%d+)") do t[nm2] = tonumber(r) end return t end)(), prof))
  local M = _G.AzerothMentor5DB and _G.AzerothMentor5DB.m or {}
  local function find(t, nm) t = t and t[prof]; if not t then return nil end if t[nm] then return t[nm] end for k, v in pairs(t) do if k:find(nm, 1, true) == 1 or nm:find(k, 1, true) == 1 then return v end end end
  local lvl = {}; for _, u in ipairs(Pt.Units and Pt.Units() or {}) do local n = A.Safe(_G.UnitName, u); if type(n) == "string" and not A.IsSecret(n) then lvl[(n:gsub("[%-%s].*$", ""))] = A.Num(A.Safe(_G.UnitLevel, u)) end end
  for nm in pairs(mem) do
    if nm ~= me() then
      local pe = peers[nm]
      if not (pe and pe.profs and exact(nm, skillOf(pe.profs, prof))) then
        local least = find(M.gatherLvl, nm); local L = lvl[(nm:gsub("[%-%s].*$", ""))]
        local cap = L and L > 0 and (L < 10 and 75 or L < 20 and 150 or L < 35 and 225) or 300      -- the most a character of that level can have learned
        if pe and pe.profs then row(nm, 5, nil, "no " .. prof, "9a9a9a")
        elseif find(M.gatherSeen, nm) then
          if req and least and least >= req then row(nm, 1, least .. "+", "can", "66ff77")
          elseif req and cap < req then row(nm, 4, "under " .. cap + 1, "too low", "ff6655")
          else row(nm, 3, least and least .. "+" or nil, "not sure", "ffd060") end
        else unk[#unk + 1] = nm end
      end
    end
  end
  table.sort(unk); for i, nm in ipairs(unk) do unk[i] = tint(nm) end; table.sort(rows, function(a, b) if a.rank ~= b.rank then return a.rank < b.rank end return a.nm < b.nm end)
  if #rows == 0 and #unk == 0 then return end
  ns.Tips.Line(out, "Party " .. prof, nil, .85, .85, .5)
  for _, r in ipairs(rows) do ns.Tips.Line(out, "  " .. tint(r.nm), r.r, .85, .85, .85) end
  if #unk > 0 then ns.Tips.Line(out, "  not known: " .. table.concat(unk, ", "), nil, .6, .6, .6) end
end, 64)
ns.Tips.Want("object", "party")
S.Define("party", {
  { key = "profTip", default = true, kind = "check", label = "Node tooltips", tip = "Point at an ore vein or herb: the tooltip lists who in your group can gather it. People running Mentor show their exact skill. For the others the game hides it, so you see the least it must be from what you saw them gather: 125+ means at least 125. Not sure: seen gathering, but nothing that hard yet." },
  { key = "hello", default = true, kind = "check", label = "Announce", tip = "Tell other Mentor users I run Mentor. Sends a tiny hello (version, class, level) over the addon channel once a minute while you are in a group. Nothing is typed in chat. Off: you do not show in their list." },
  { key = "updates", default = true, kind = "check", label = "Updates", tip = "A card when a newer Mentor was installed on this PC and needs a reload, and a card when at least two other players in your group or guild run a newer one. Mentor cannot look on the internet: it sees its own files and hears the version from their Mentor. It never downloads anything." },
  { key = "notes", default = true, kind = "check", label = "Notes", tip = "Remembers who you grouped with and lets you write a note about them, or mark them Good or Avoid. It shows on their tooltip and in the Party window. Kept on this PC only; nothing is sent." },
  { key = "noteJoin", default = true, kind = "check", label = "Heads-up", tip = "When someone you wrote a note about joins your group, Mentor shows you the note." },
  { key = "oneSpeaker", default = true, kind = "check", label = "One speaker", tip = "Only one Mentor posts upgrade lines. When several people in your group run Mentor and say upgrades in party chat, only one of them posts a line for each item (the party leader first, then by name). Off: you always post your own." },
})
ns.Mark("Helpers/Party")

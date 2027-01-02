-- ErrorLog (ported from the 4.6 ErrorLog): writes down every Lua error from every addon (message, short stack, which addon and file, how often), then passes it on to whatever handler was
-- there before (BugGrabber / BugSack / the game's own popup) unless you muted it. A muted error is still counted, but nothing else sees it. It costs nothing until an error happens.
-- Also remembers the last "blocked from an action only available to the Blizzard UI" popups (which function, which event). The module's off switch turns the collecting off and lets
-- every error through. Mentor never changes your other addons or their saved data.
local ns = AzerothMentor5NS
local E = {}
ns.ErrorLog = E
local A = ns.Api
local MAXLIST, MAXFILES = 60, 60
local mem = { list = {}, totals = {}, files = {}, mutedSig = {}, mutedAddon = {} }   -- errors seen before the saved data was there
E.session, E.busy, E.wraps = nil, false, 0
local function store()
  local m = AzerothMentor5DB and AzerothMentor5DB.m
  if not m then return mem end
  local d = m.errorlog
  if not d then d = mem; m.errorlog = d
  elseif d ~= mem and not E.merged then
    E.merged = true
    for _, x in ipairs(mem.list) do d.list[#d.list + 1] = x end
    for k, n in pairs(mem.totals) do d.totals[k] = (d.totals[k] or 0) + n end
    for k, n in pairs(mem.files) do d.files[k] = (d.files[k] or 0) + n end
  end
  d.list = d.list or {}; d.totals = d.totals or {}; d.files = d.files or {}; d.mutedSig = d.mutedSig or {}; d.mutedAddon = d.mutedAddon or {}
  return d
end
local function sessionId()
  if E.session then return E.session end
  local m = AzerothMentor5DB and AzerothMentor5DB.m
  if m then m.errSession = (m.errSession or 0) + 1; E.session = m.errSession end
  return E.session or 0
end
local function where(text)
  local addon, file, line = tostring(text):match("[Aa]dd[Oo]ns[\\/]([^\\/:%]]+)[\\/]([^:%]]-):(%d+)")
  if addon then return addon, (file:gsub("\\", "/")), tonumber(line) end
end
local function clean(m) return (tostring(m):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
function E.Enabled() return ns.Modules.IsOn("errorlog") end
local function count(s) local n = 0; for _ in pairs(s.files) do n = n + 1 end return n end
local function record(err)
  local msg = clean(err)
  if msg:find("ran too long", 1, true) and msg:find("AzerothMentor", 1, true) and ns.Ev and ns.Ev.Note then ns.Ev.Note(("script ran too long during %s, %s"):format(tostring(ns.Ev.cur), tostring(ns.Ev.who))) end
  local stack = _G.debugstack and _G.debugstack(3, 12, 0) or ""
  local addon, file, line = where(msg)
  if not addon then addon, file, line = where(stack) end
  addon = addon or "(game or unknown)"
  local tail = msg:gsub("^.-:%d+:%s*", ""):gsub("%d+", "#"):sub(1, 90)
  local sig = addon .. "|" .. tostring(file) .. "|" .. tail
  local s = store()
  local t = (_G.time and _G.time()) or 0
  local e
  for _, x in ipairs(s.list) do if x.sig == sig then e = x; break end end
  if not e then
    e = { sig = sig, addon = addon, file = file, line = line, msg = msg:sub(1, 400), stack = stack:sub(1, 600), n = 0, first = t, sess = sessionId(), muted = 0 }
    s.list[#s.list + 1] = e
    if #s.list > MAXLIST then
      table.sort(s.list, function(a, b) return (a.last or 0) > (b.last or 0) end)
      while #s.list > MAXLIST do table.remove(s.list) end
    end
  end
  if ns.Ev and ns.Ev.cur then e.at = tostring(ns.Ev.cur) .. (ns.Ev.who and (", " .. tostring(ns.Ev.who)) or "") end      -- 5.0.742: which game event and which feature were running
  e.n = e.n + 1; e.last = t; e.sess = sessionId(); e.line = line or e.line
  s.totals[addon] = (s.totals[addon] or 0) + 1
  if file then local key = addon .. "/" .. file; if s.files[key] or count(s) < MAXFILES then s.files[key] = (s.files[key] or 0) + 1 end end
  E.sessionCount = (E.sessionCount or 0) + 1
  E.sessionBy = E.sessionBy or {}; E.sessionBy[addon] = (E.sessionBy[addon] or 0) + 1
  if ns.Sender then pcall(ns.Sender.OnError, addon) end
  local muted = s.mutedSig[sig] or s.mutedAddon[addon]
  if muted then e.muted = (e.muted or 0) + 1; E.sessionMuted = (E.sessionMuted or 0) + 1 end
  return muted and true or false
end
E.Record = record
local function handler(err)
  if E.busy or not E.Enabled() then if E.prev then return E.prev(err) end return end
  E.busy = true
  local ok, muted = pcall(record, err)
  local prev = E.prev
  E.busy = false
  if ok and muted then return end
  if prev then return prev(err) end
end
function E.Install()
  if not (_G.geterrorhandler and _G.seterrorhandler) then return false end
  local cur = _G.geterrorhandler()
  if cur == handler then return true end
  E.prev = cur; _G.seterrorhandler(handler); E.wraps = E.wraps + 1
  return true
end
-- other addons (BugGrabber) may put their own handler back after login: look a few times, then stop (nothing keeps running)
local function recheck(n)
  if not E.Enabled() or E.wraps >= 6 then return end
  if _G.geterrorhandler and _G.geterrorhandler() ~= handler then E.Install() end
  if n < 4 then ns.Sched.After(15, function() recheck(n + 1) end) end
end
function E.OnLogin() pcall(E.Install); ns.Sched.After(15, function() recheck(1) end) end

-- ---- what the window uses ----
function E.List()
  local out = {}
  for _, x in ipairs(store().list) do out[#out + 1] = x end
  table.sort(out, function(a, b) return (a.last or 0) > (b.last or 0) or ((a.last or 0) == (b.last or 0) and (a.n or 0) > (b.n or 0)) end)
  return out
end
function E.IsMuted(e) local s = store(); return (s.mutedSig[e.sig] or s.mutedAddon[e.addon]) and true or false end
function E.MuteSig(sig, on) store().mutedSig[sig] = on or nil end
function E.MuteAddon(name, on) store().mutedAddon[name] = on or nil end
function E.UnmuteAll() local s = store(); s.mutedSig = {}; s.mutedAddon = {} end
function E.Clear() local s = store(); s.list = {}; E.sessionCount, E.sessionMuted, E.sessionBy = 0, 0, {} end
function E.Totals() return store().totals end
function E.Files() return store().files end
function E.MutedAddons() return store().mutedAddon end
function E.Text(e)
  return ("%s\n\nAddon: %s   File: %s:%s\nSeen %d time%s (this session started as #%s), last %s\n\n%s\n"):format(e.msg, e.addon, tostring(e.file or "?"), tostring(e.line or "?"), e.n, e.n == 1 and "" or "s",
    tostring(e.sess or "?"), (_G.date and e.last) and _G.date("%Y-%m-%d %H:%M:%S", e.last) or "?", e.stack or "")
end

-- ---- "blocked from an action only available to the Blizzard UI": the popup does not say which function; the event does ----
E.blocked = {}
ns.Ev.On("ADDON_ACTION_BLOCKED", "errorlog", function(_, addon, fn)
  if not E.Enabled() then return end
  local t = E.blocked; if #t >= 20 then table.remove(t, 1) end
  local trace = _G.debugstack and select(2, pcall(_G.debugstack, 3, 6, 0)) or nil
  t[#t + 1] = { at = _G.date and _G.date("%H:%M:%S") or "?", addon = tostring(addon), fn = tostring(fn), stack = type(trace) == "string" and trace:gsub("Interface\\AddOns\\", ""):sub(1, 500) or nil }
end)
function E.Report()
  local s = store()
  return ("Error collector: %s | errors this session %d (%d muted) | kinds saved %d | handler wrapped %d time(s) | BugGrabber %s | blocked-action popups %d"):format(E.Enabled() and "on" or "off",
    E.sessionCount or 0, E.sessionMuted or 0, #s.list, E.wraps, (_G.BugGrabber or _G.BugSack) and "found, errors are passed on" or "not found", #E.blocked)
    .. "\nOld game calls this version does not have (Mentor uses the new ones): " .. (A.OldMissing and (#A.OldMissing() > 0 and table.concat(A.OldMissing(), ", ") or "none missing") or "?")
end
-- ---- 5.0.742 Report: reports to the author, ONLY after the player said yes. An add-on cannot reach the internet: a report is written into the saved data when you reload or log out,
-- and AM Updater (the Windows app) sends it from there. Without that app: Copy, and paste it at the website. Never written while Allow is off; turning it off empties what waits.
-- In a report: Mentor's version, the game build and language, class and level, Mentor's own errors of this session, blocked actions of Mentor, and a note if you typed one.
-- Your own character and realm only with a second, separate yes (Names). Never in it, whatever you choose: other players' names,
-- Not in it otherwise: character, realm, guild or account names, chat, gold, and nothing about errors of other add-ons. ns.Sender.Text() is the exact text; "See" shows it.
do
  local X = {}
  ns.Sender = X
  X.LIVE = true
  X.SITE = "am.byrd90.com/report"
  local MAXTEXT, KEEP = 12000, 5
  local function cfg() AzerothMentor5DB = AzerothMentor5DB or {}; local d = AzerothMentor5DB; d.share = type(d.share) == "table" and d.share or {}; return d.share end
  function X.Shown() return X.LIVE or (ns.DevMode and ns.DevMode()) and true or false end
  function X.On() local d = AzerothMentor5DB; return type(d) == "table" and type(d.share) == "table" and d.share.ok == true end
  function X.Set(on)
    local c = cfg(); c.ok = on and true or false; c.at = _G.time and _G.time() or 0
    if not on then AzerothMentor5DB.outbox = nil; X.note = nil; c.names = nil end
    if ns.Dock then ns.Dock.Remove("share") end
    X.Paint()
  end
  function X.Names() return X.On() and AzerothMentor5DB.share.names == true end
  function X.SetNames(on) cfg().names = on and true or nil; if AzerothMentor5DB.outbox and X.id then X.Write() end X.Paint() end
  local function own(n) return tostring(n or ""):find("^!?AzerothMentor") ~= nil end
  -- names out: you, your realm, your group, and the game's own ids for players
  local function plain(p) return (p:gsub("%W", function(c) if c:byte() > 127 then return c end return "%" .. c end)) end
  function X.Clean(t)
    t = tostring(t):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("Player%-%d+%-%x+", "<player id>"):gsub("[A-Za-z]:[\\/][Uu]sers[\\/][^\\/%s\"']+", "<user folder>"):gsub("(WTF[\\/]Account[\\/])[^\\/%s\"']+", "%1<account>")
    local who = {}
    local function add(n, as) if type(n) == "string" and not A.IsSecret(n) and #n >= 2 then who[#who + 1] = { n, as } end end
    local realm = _G.GetRealmName and A.Safe(_G.GetRealmName); add(realm, "<realm>"); if type(realm) == "string" and not A.IsSecret(realm) then add((realm:gsub("[%s%-']", "")), "<realm>") end
    for _, u in ipairs({ "player", "pet", "party1", "party2", "party3", "party4" }) do local n = _G.UnitName and A.Safe(_G.UnitName, u); add(n, u == "player" and "<me>" or u == "pet" and "<pet>" or "<member>") end
    if _G.IsInRaid and A.Yes(_G.IsInRaid) then for i = 1, 40 do add(_G.UnitName and A.Safe(_G.UnitName, "raid" .. i), "<member>") end end
    local gd = _G.GetGuildInfo and A.Safe(_G.GetGuildInfo, "player"); add(gd, "<guild>")
    table.sort(who, function(a, b) return #a[1] > #b[1] end)
    for _, w in ipairs(who) do t = (" " .. t .. " "):gsub("([^%w\128-\255])" .. plain(w[1]) .. "%f[^%w\128-\255]", function(x) return x .. w[2] end):sub(2, -2) end
    return t
  end
  function X.Found()      -- Mentor's own errors and blocked actions of this session
    local l, b = {}, {}
    for _, e in ipairs(E.List()) do if own(e.addon) and e.sess == E.session and (E.sessionCount or 0) > 0 then l[#l + 1] = e end end
    for _, x in ipairs(E.blocked) do if own(x.addon) then b[#b + 1] = x end end
    return l, b
  end
  function X.Text()
    local l, b = X.Found()
    local v, build = "?", "?"; if _G.GetBuildInfo then v, build = _G.GetBuildInfo() end
    local class; if _G.UnitClass then class = select(2, _G.UnitClass("player")) end
    local L = { "AM5 report 1", ("Mentor %s | game %s.%s | %s | %s level %s"):format(tostring(ns.version), tostring(v), tostring(build), tostring(_G.GetLocale and _G.GetLocale() or "?"), tostring(class or "?"), tostring(_G.UnitLevel and A.Safe(_G.UnitLevel, "player") or "?")) }
    if X.note and X.note ~= "" then L[#L + 1] = ""; L[#L + 1] = "== Note"; L[#L + 1] = X.note end
    L[#L + 1] = ""; L[#L + 1] = ("== Errors: %d"):format(#l)
    for i = 1, math.min(#l, 15) do local e = l[i]; L[#L + 1] = ("%dx %s%s"):format(e.n or 1, e.msg or "?", e.at and (" (at " .. e.at .. ")") or ""); if e.stack and e.stack ~= "" then L[#L + 1] = "  " .. e.stack:gsub("Interface[\\/]AddOns[\\/]", ""):gsub("\n", "\n  ") end end
    L[#L + 1] = ("== Blocked actions: %d"):format(#b)
    for i = 1, math.min(#b, 10) do L[#L + 1] = ("%s %s"):format(b[i].at, b[i].fn) .. (b[i].stack and ("\n  " .. b[i].stack:gsub("\n", "\n  ")) or "") end
    local I = ns.errors or {}; L[#L + 1] = ("== Caught inside Mentor: %d"):format(#I); for i = math.max(1, #I - 9), #I do L[#L + 1] = tostring(I[i]):sub(1, 400) end
    local Z = AzerothMentor5DB and AzerothMentor5DB.m and AzerothMentor5DB.m.stalls; if type(Z) == "table" and #Z > 0 then L[#L + 1] = ("== Freezes at quest steps: %d"):format(#Z); for i = math.max(1, #Z - 5), #Z do L[#L + 1] = tostring(Z[i]) end end
    local t = X.Clean(table.concat(L, "\n"))
    if X.Names() then      -- added after the cleaning, so this one line is the only place a name can be
      local n, rl = _G.UnitName and A.Safe(_G.UnitName, "player"), _G.GetRealmName and A.Safe(_G.GetRealmName)
      if type(n) == "string" and not A.IsSecret(n) then
        if type(rl) == "string" and not A.IsSecret(rl) then n = n .. " - " .. rl end
        t = t:gsub("^([^\n]*\n[^\n]*)", function(h) return h .. "\nCharacter: " .. n end, 1)
      end
    end
    if #t > MAXTEXT then t = t:sub(1, MAXTEXT) .. "\n(cut)" end
    return t, #l + #b + #I + ((X.note and X.note ~= "") and 1 or 0)
  end
  local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  function X.Pack(t)
    local o = {}
    for i = 1, #t, 3 do
      local a, b, c = t:byte(i, i + 2); local n = a * 65536 + (b or 0) * 256 + (c or 0)
      local function ch(k) local d = math.floor(n / 64 ^ k) % 64; return B64:sub(d + 1, d + 1) end
      o[#o + 1] = ch(3) .. ch(2) .. (b and ch(1) or "=") .. (c and ch(0) or "=")
    end
    return table.concat(o)
  end
  -- one entry per session, written over while the session goes on; the app remembers which ones it has sent
  function X.Write()
    if not (X.Shown() and X.On()) then if AzerothMentor5DB and not X.On() then AzerothMentor5DB.outbox = nil end return end
    local ok, t, n = pcall(X.Text); if not ok or n == 0 then return end
    X.id = X.id or ("%x-%06x"):format(_G.time and _G.time() or 0, math.random(0, 16777215))
    local d = AzerothMentor5DB; d.outbox = type(d.outbox) == "table" and d.outbox or {}
    local line = "AM5OUT1:" .. X.id .. ":" .. X.Pack(t)
    for i = #d.outbox, 1, -1 do if type(d.outbox[i]) ~= "string" or d.outbox[i]:find("AM5OUT1:" .. X.id .. ":", 1, true) then table.remove(d.outbox, i) end end
    d.outbox[#d.outbox + 1] = line; while #d.outbox > KEEP do table.remove(d.outbox, 1) end
    return line
  end
  -- asked once, after the first error of Mentor's own and never in a fight
  function X.Ask(force)
    if not force and (not X.Shown() or cfg().ok ~= nil or X.asked) then return end
    if A.InCombat() then X.later = true; return end
    X.asked = true
    ns.Dock.Show("share", { title = "Report", icon = "Interface\\Icons\\INV_Letter_15", w = 260, fit = true, rows = { { text = "Mentor hit an error." }, { text = "|cffb8b8c4Send reports like this to the author?|r" }, { text = "|cffb8b8c4No names, no chat. Off until you say yes.|r" } },
      buttons = { { "Yes", function() X.Set(true); X.Open() end }, { "No", function() X.Set(false) end }, { "See", function() X.Open(true) end } },
      tip = "Reports help fix Mentor. See shows exactly what would be sent. You can change your mind at any time: Error log > Report." })
  end
  function X.OnError(addon) if own(addon) and X.Shown() and cfg().ok == nil and not X.asked and not X.later then X.later = true; ns.Sched.After(3, function() X.later = nil; X.Ask() end) end end

  function X.Paint()
    local f = X.win; if not f then return end
    local on = X.On(); f.sw:SetLabel(on and "Allow: On" or "Allow: Off")
    local _, n = X.Text()
    if X.Names() or not on then f.nameSure = nil end
    f.nm:SetLabel(X.Names() and "Names: On" or f.nameSure and "Send name?" or "Names: Off")
    f.info:SetText(on and "|cff66e673On.|r AM Updater sends it when you log out." or "|cffffb347Off.|r Nothing leaves your PC.")
    f.info2:SetText((X.note and X.note ~= "") and "Your note is in the next report. Thank you." or (n > 0 and ("Ready to report: %d"):format(n) or "No errors this session."))
    if f.view then f.eb:SetText((X.Text())); f.eb:SetCursorPosition(0) end
    f.see:SetLabel(f.view and "Back" or "See"); f.head:SetText(f.view and "Exactly this is sent" or "What went wrong, or an idea (optional)")
  end
  function X.Open(view)
    local W, f = ns.Window, X.win
    if not f then
      f = W.New({ key = "share", title = "Report", w = 420, h = 320 }); X.win = f; local b = f.body
      f.sw = W.Button(b, "Allow: Off", function() X.Set(not X.On()) end, 100, 22); f.sw:SetPoint("TOPLEFT", 0, 0)
      W.Tip(f.sw, "Allow", "On: Mentor's own errors and your notes go to the author through AM Updater.\nSent: Mentor's version, game build, language, class, level, the errors.\nTaken out: your group, guild, and your name and realm unless you turn on Names. Never sent: chat, gold, errors of other add-ons.")
      f.nm = W.Button(b, "Names: Off", function()
        if X.Names() then X.SetNames(false) elseif not X.On() then ns.Say("Press Allow first.") elseif f.nameSure then f.nameSure = nil; X.SetNames(true) else f.nameSure = true; X.Paint() end
      end, 100, 22); f.nm:SetPoint("TOPLEFT", 106, 0)
      W.Tip(f.nm, "Names", "Off: your name is taken out.\nOn: your character and realm go with the report, so the author can find you in the game. Press twice to agree.\nOther players' names are always taken out.")
      f.info = W.text(b, "GameFontHighlightSmall", "text"); f.info:SetPoint("TOPLEFT", 0, -28); f.info:SetPoint("TOPRIGHT", 0, -28); f.info:SetJustifyH("LEFT")
      f.head = W.text(b, "GameFontHighlightSmall", "text"); f.head:SetPoint("TOPLEFT", 0, -48)
      f.bx = CreateFrame("Frame", nil, b); f.bx:SetPoint("TOPLEFT", 0, -64); f.bx:SetPoint("BOTTOMRIGHT", 0, 48); f.bx:EnableMouse(true)
      f.bx.bg = W.fill(f.bx, "BACKGROUND", "head"); f.bx.bg:SetAllPoints()
      f.sc = CreateFrame("ScrollFrame", nil, f.bx); f.sc:SetPoint("TOPLEFT", 6, -6); f.sc:SetPoint("BOTTOMRIGHT", -6, 6); f.sc:EnableMouseWheel(true)
      f.eb = CreateFrame("EditBox", nil, f.sc); f.eb:SetMultiLine(true); f.eb:SetAutoFocus(false); f.eb:SetFontObject("ChatFontNormal"); f.eb:SetSize(400, 120); f.sc:SetScrollChild(f.eb)
      f.eb:SetScript("OnEscapePressed", function(s) s:ClearFocus() end); f.bx:SetScript("OnMouseDown", function() f.eb:SetFocus() end)
      f.sc:SetScript("OnMouseWheel", function(s, d) local top = math.max(0, (tonumber(f.eb:GetHeight()) or 0) - (tonumber(s:GetHeight()) or 0)); s:SetVerticalScroll(math.max(0, math.min(top, (tonumber(s:GetVerticalScroll()) or 0) - d * 30))) end)
      f.send = W.Button(b, "Send", function()
        if f.view then f.view = nil; f.eb:SetText(X.note or "") end
        if not X.On() then ns.Say("Reports are off. Press Allow first, or press Copy and paste it at " .. X.SITE .. "."); return end
        X.note = (f.eb:GetText() or ""):sub(1, 2000); X.Write(); X.Paint(); ns.Say(select(2, X.Text()) > 0 and "Saved. AM Updater sends it after you log out or reload." or "Nothing to send yet.")
      end, 70, 22); f.send:SetPoint("BOTTOMLEFT", 0, 0)
      W.Tip(f.send, "Send", "Puts your note in the report. AM Updater sends it after you log out or reload.")
      f.see = W.Button(b, "See", function() if f.view then f.view = nil; f.eb:SetText(X.note or "") else X.note = (f.eb:GetText() or ""):sub(1, 2000); f.view = true end X.Paint() end, 70, 22); f.see:SetPoint("LEFT", f.send, "RIGHT", 6, 0)
      W.Tip(f.see, "See", "Shows the exact text of the report.")
      f.cp = W.Button(b, "Copy", function() if not f.view then X.note = (f.eb:GetText() or ""):sub(1, 2000) end ns.TestWin.Copy((X.Text())); ns.Say("Paste it at " .. X.SITE .. ".") end, 70, 22); f.cp:SetPoint("LEFT", f.see, "RIGHT", 6, 0)
      W.Tip(f.cp, "Copy", "Without AM Updater: copy the report and paste it at " .. X.SITE .. ".")
      f.info2 = W.text(b, "GameFontDisableSmall", "dim"); f.info2:SetPoint("BOTTOMLEFT", 0, 28)
    end
    f.view = view and true or nil; if not f.view then f.eb:SetText(X.note or "") end
    f:Show(); if f.Raise then f:Raise() end; X.Paint()
  end
  ns.Ev.On("PLAYER_LOGOUT", "share", X.Write)
  ns.Ev.On("PLAYER_REGEN_ENABLED", "share", function() if X.later == true and not X.asked and cfg().ok == nil and X.Shown() then X.later = nil; X.Ask() end end)
end
ns.Mark("Errors/ErrorLog")
AzerothMentor5NS.disk = "5.0.854"      -- the version of these files (Core/Lazy.lua: Disk)

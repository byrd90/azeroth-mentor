-- Ask a group member for their Mentor report (ported from the 4.6 PartySync "pull", developer use). The other player is ALWAYS asked first: they see a prompt with Send / Not now / Always send
-- (Settings > Party: "When a developer in my group asks for my report" can be set to Ask, Always or Never). Nothing leaves a player's computer unless they pressed Send (or chose Always), and the report
-- holds no chat messages and no passwords: the Mentor version, game, settings summary, dev report and test marks. It travels over the addon channel as a whisper, in paced pieces; missing pieces are asked for again.
-- Nothing runs until someone asks: the only work is answering a request that arrives.
local ns = AzerothMentor5NS
local Pt = ns.Party
local S, A = ns.Settings, ns.Api
local PIECE, GAP = 200, 0.35
local pulls, outbox = {}, {}
local function say(t) if ns.Say then ns.Say(t) end end
-- the small progress window (Debug's, shared with the reports) for both sides of a pull: asking / receiving, and gathering / sending
local function prog(fn, ...)
  local D = ns.Debug; if not D and ns.Load then ns.Load("tools"); D = ns.Debug end
  if D and D[fn] then pcall(D[fn], ...) end
end
local function whisper(target, text)
  Pt.Reg()
  local fn = (_G.C_ChatInfo and _G.C_ChatInfo.SendAddonMessage) or _G.SendAddonMessage
  if fn and target then pcall(fn, Pt.PREFIX, text, "WHISPER", target) end
end
-- a table as text, cut at `cap` characters (for the lab and collector data a developer asks for)
local function ser(v, cap)
  local out, n, cut = {}, 0, false
  local function w(x) if cut then return end out[#out + 1] = x; n = n + #x; if n > cap then cut = true end end
  local function walk(t, ind, d)
    if cut then return end
    if type(t) ~= "table" then w(ind .. tostring(t) .. "\n"); return end
    if d > 8 then w(ind .. "{...}\n"); return end
    local keys = {}; for k in pairs(t) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    for _, k in ipairs(keys) do
      local x = t[k]
      if type(x) == "table" then w(ind .. tostring(k) .. ":\n"); walk(x, ind .. "  ", d + 1) else w(ind .. tostring(k) .. " = " .. tostring(x) .. "\n") end
    end
  end
  walk(v, "", 0)
  return table.concat(out), cut
end
local function dataText(title, v, cap)
  if v == nil then return ("\n=================== %s ===================\n(none)"):format(title) end
  local body, cut = ser(v, cap)
  return ("\n=================== %s ===================\n%s%s"):format(title, body, cut and "\n(cut at the size limit)" or "")
end
local function labText()
  ns.Load("lab")
  local L = { "=================== ROTATION LAB SUMMARY ===================" }
  local ok, sec = pcall(function() local R = ns.NPRec; if R and R.DamageSection then return R.DamageSection() end end)
  L[#L + 1] = ok and type(sec) == "table" and #sec > 0 and table.concat(sec, "\n") or ("(no damage summary: " .. (ok and (ns.NPRec and "nothing recorded yet" or "the lab did not load") or tostring(sec)) .. ")")
  local db = AzerothMentor5DB and AzerothMentor5DB.m and AzerothMentor5DB.m.lab
  L[#L + 1] = dataText("ROTATION LAB SAVED DATA (m.lab)", db, 150000)
  return table.concat(L, "\n")
end
local function allText()
  ns.Load("tools")
  local ok, t = pcall(ns.Debug.Everything)
  local L = { ok and tostring(t):sub(1, 200000) or ("report failed: " .. tostring(t)) }
  L[#L + 1] = dataText("COLLECTOR DATA (AzerothMentor5Data)", rawget(_G, "AzerothMentor5Data") or rawget(_G, "AzerothMentorData"), 150000)
  L[#L + 1] = dataText("ROTATION LAB SAVED DATA (m.lab)", AzerothMentor5DB and AzerothMentor5DB.m and AzerothMentor5DB.m.lab, 80000)
  L[#L + 1] = dataText("MENTOR SETTINGS (m)", AzerothMentor5DB and AzerothMentor5DB.m, 60000)
  return table.concat(L, "\n"):sub(1, 400000)
end
local function reportText(kind)
  if kind == "lab" then return labText():sub(1, 200000) end
  if kind == "all" then return allText() end
  ns.Load("tools")
  local ok, t = pcall(function()
    local L = { "Azeroth Mentor 5 report  " .. tostring(ns.version) .. "  " .. ns.Game.label, "", ns.Debug.Header(), ns.Dev.Report() }
    if kind == "full" then L[#L + 1] = ""; L[#L + 1] = "== Test marks =="; L[#L + 1] = ns.TestWin.Export() end
    return table.concat(L, "\n")
  end)
  return (ok and t or ("report failed: " .. tostring(t))):sub(1, kind == "full" and 60000 or 12000)
end
local function pieces(text, id)
  local n = math.max(1, math.ceil(#text / PIECE)); local t = {}
  for i = 1, n do t[i] = ("D|%s|%d|%d|%s"):format(id, i, n, text:sub((i - 1) * PIECE + 1, i * PIECE)) end
  return t
end
local function sendAll(to, id, text, gap, nm)
  gap = gap or GAP; nm = nm or to
  local t = pieces(text, id)
  outbox[id] = { to = to, t = t, gap = gap, nm = nm }
  ns.Sched.After(900, function() outbox[id] = nil end)
  prog("Progress", "Sending report to " .. nm)
  for i = 1, #t do ns.Sched.After((i - 1) * gap, function()
    whisper(to, t[i])
    if i < #t then prog("ProgressSet", i / #t, ("Sending to %s: piece %d of %d"):format(nm, i, #t))
    else prog("ProgressDone", ("Sent all %d pieces to %s. Lost ones are resent when asked."):format(#t, nm)) end
  end) end
  say(("Sending your report (%d pieces, about %d seconds)."):format(#t, math.ceil(#t * gap)))
end

-- ask someone (the asking side)
function Pt.Pull(name, kind)
  local who
  for _, u in ipairs(Pt.Users()) do if u.name == name then who = u end end
  if not who or not who.full or who.unit == "player" then say("That player does not run Mentor (or is not in your group)."); return end
  kind = (kind == "full" or kind == "lab" or kind == "all") and kind or "setup"
  local id = tostring(math.floor(A.Now() * 10) % 100000)
  pulls[id] = { name = name, full = who.full, kind = kind, parts = {} }
  whisper(who.full, ("Q|%s|%s"):format(id, kind))
  prog("Progress", "Report from " .. name); prog("ProgressSet", 0, ("Asked %s. Waiting for them to press Send ..."):format(name))
  say(("Asked %s for a %s report. They get a prompt; it comes back in a copy window%s."):format(name, kind, kind == "all" and " (it can take several minutes)" or ""))
  -- give up only when nothing is happening: no answer at all for 2 minutes (5 for All, which gathers slowly), or no new piece for 60 seconds once they started
  local t0 = A.Now()
  local function lapse()
    local p = pulls[id]; if not p or p.done then return end
    local quiet = A.Now() - (p.last or t0)
    if (p.got or 0) == 0 and quiet > (kind == "all" and 300 or 120) then pulls[id] = nil; say(name .. " did not answer in time."); prog("ProgressDone", name .. " did not answer. Nothing was received.", true); return end
    if (p.got or 0) > 0 and quiet > 60 then pulls[id] = nil; say(name .. "'s report stopped arriving."); prog("ProgressDone", ("The pieces from %s stopped arriving at %d of %d. Ask again."):format(name, p.got, p.n or 0), true); return end
    ns.Sched.After(10, lapse)
  end
  ns.Sched.After(10, lapse)
end

-- messages that arrive (both sides): Q ask, D piece, N not now, R resend these pieces
function Pt.PullMsg(tag, b, from, nm)
  if tag == "Q" then
    local id, k = b:match("^Q|([^|]+)|(%a+)$"); if not id then return end
    if k ~= "full" and k ~= "lab" and k ~= "all" then k = "setup" end
    local mode = S.Get("party", "share") or "ask"
    if mode == "never" then whisper(from, "N|" .. id); return end
    local function go()
      prog("Progress", "Sending report to " .. nm); prog("ProgressSet", 0, "Gathering your " .. k .. " report ...")
      ns.Sched.After(.15, function() sendAll(from, id, reportText(k), (k == "all" or k == "lab") and 0.22 or GAP, nm) end)
    end
    if mode == "allow" then go(); return end
    if not (_G.StaticPopupDialogs and _G.StaticPopup_Show) then whisper(from, "N|" .. id); return end
    _G.StaticPopupDialogs["AM5_PULL"] = _G.StaticPopupDialogs["AM5_PULL"] or { button1 = "Send", button2 = "Not now", button3 = "Always send", timeout = 60, whileDead = true, hideOnEscape = true, preferredIndex = 3 }
    local d = _G.StaticPopupDialogs["AM5_PULL"]
    d.text = ("%s (an Azeroth Mentor developer in your group) asks for your Mentor %s report.\n\nIt holds %s. No chat messages or passwords. Send it?"):format(nm, k, k == "all" and "the full debug report plus what Mentor saved while you played (collector data, rotation lab results) and your settings" or k == "lab" and "your rotation lab results" or ("the Mentor version, game, settings summary" .. (k == "full" and " and test marks" or "")))
    d.OnAccept = go; d.OnCancel = function() whisper(from, "N|" .. id) end
    d.OnAlt = function() S.Set("party", "share", "allow"); say("Mentor will now send reports to a developer in your group without asking. Change this in Settings > Party."); go() end
    _G.StaticPopup_Show("AM5_PULL")
  elseif tag == "R" then
    local id, list = b:match("^R|([^|]+)|([%d,]+)$"); local ob = id and outbox[id]; if not ob then return end
    local k = 0
    for idx in list:gmatch("%d+") do local piece = ob.t[tonumber(idx)]; if piece then ns.Sched.After(k * GAP, function() whisper(ob.to, piece) end); k = k + 1 end end
    if k > 0 then prog("ProgressSet", 1, ("%s missed %d pieces: sending them again"):format(ob.nm or "They", k)); ns.Sched.After(k * GAP, function() prog("ProgressDone", ("Sent again the %d pieces %s missed."):format(k, ob.nm or "they")) end) end
  elseif tag == "N" then
    local id = b:match("^N|(.+)$"); local p = id and pulls[id]; if p then pulls[id] = nil; say(p.name .. " said not now."); prog("ProgressDone", p.name .. " said not now. Nothing was sent.", true) end
  elseif tag == "D" then
    local id, i, n, piece = b:match("^D|([^|]+)|(%d+)|(%d+)|(.*)$"); local p = id and pulls[id]; if not p then return end
    i, n = tonumber(i), tonumber(n)
    if not p.parts[i] then p.got = (p.got or 0) + 1 end
    p.parts[i] = piece; p.n = n; p.last = A.Now()
    if p.got < n then prog("ProgressSet", p.got / n, ("Receiving from %s: %d of %d pieces"):format(p.name, p.got, n)) end
    if not p.watch then   -- every 6 quiet seconds, ask again for what is missing (the game drops some messages)
      p.watch = true
      local function check()
        local q = pulls[id]; if not q or q.done then return end
        if A.Now() - (q.last or 0) >= 5 then
          local miss = {}
          for k2 = 1, q.n do if not q.parts[k2] then miss[#miss + 1] = k2; if #miss >= 40 then break end end end
          if #miss > 0 then whisper(q.full, ("R|%s|%s"):format(id, table.concat(miss, ","))); q.asks = (q.asks or 0) + 1 end
        end
        if (q.asks or 0) < 30 then ns.Sched.After(6, check) end
      end
      ns.Sched.After(6, check)
    end
    if p.got >= n then
      p.done = true; pulls[id] = nil
      local t = {}; for k = 1, n do t[k] = p.parts[k] or "" end
      ns.TestWin.Copy("== Mentor report from " .. p.name .. " ==\n" .. table.concat(t))
      prog("ProgressDone", ("Received all %d pieces from %s. The copy window is open."):format(n, p.name))
    end
  end
end

-- the window: who in your group runs Mentor, and two buttons each
local win
function Pt.PullOpen()
  if not win then
    win = ns.Window.New({ key = "partypull", title = "Ask for a report", w = 350, h = 190 })
    win.note = win.body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); win.note:SetPoint("TOPLEFT", 0, 0); win.note:SetWidth(330); win.note:SetJustifyH("LEFT")
    win.note:SetText("Ask a group member who runs Mentor for their report. They are asked first and can say no.")
    win.rows = {}
  end
  for _, r in ipairs(win.rows) do r:Hide() end
  local n = 0
  for _, u in ipairs(Pt.Users()) do
    if u.unit ~= "player" and u.full then
      n = n + 1
      local r = win.rows[n]
      if not r then
        r = CreateFrame("Frame", nil, win.body); r:SetSize(330, 24)
        r.t = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); r.t:SetPoint("LEFT", 0, 0); r.t:SetWidth(96); r.t:SetJustifyH("LEFT")
        r.a = ns.Window.Button(r, "Setup", function() Pt.Pull(r.name, "setup") end, 56, 20); r.a:SetPoint("RIGHT", -174, 0)
        r.b = ns.Window.Button(r, "Full", function() Pt.Pull(r.name, "full") end, 56, 20); r.b:SetPoint("RIGHT", -116, 0)
        r.c = ns.Window.Button(r, "Lab", function() Pt.Pull(r.name, "lab") end, 56, 20); r.c:SetPoint("RIGHT", -58, 0)
        r.d = ns.Window.Button(r, "All", function() Pt.Pull(r.name, "all") end, 56, 20); r.d:SetPoint("RIGHT", 0, 0)
        win.rows[n] = r
      end
      r.name = u.name; r.t:SetText(tostring(u.name):match("^[^%-]+") or u.name); r.t:SetWordWrap(false)
      r.tip = u.v and ("Mentor " .. tostring(u.v)) or nil; r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -34 - (n - 1) * 26); r:Show()
    end
  end
  if n == 0 then win.note:SetText("Nobody else in your group runs Azeroth Mentor 5 yet (they say hello once a minute).") else win.note:SetText("Ask a group member who runs Mentor for their report. They are asked first and can say no.") end
  win.fullH = 60 + math.max(1, n) * 26; win:Apply(); win:Show(); win:Raise()
end

S.Define("party", {
  { key = "share", default = "ask", kind = "choice", label = "Share report", tip = "When a developer in my group asks for my report. Another Mentor user can ask for your Mentor report (version, game, settings summary, test marks; never chat or passwords). Ask: you get a prompt each time. Always: it is sent without asking. Never: always say no.", choices = { { "ask", "Ask me" }, { "allow", "Always send" }, { "never", "Never" } }, tab = "Reports" },
})
ns.Mark("Helpers/PartyPull")

-- Group wins: who won every group loot roll, and how (Need, Greed or Disenchant). Read from the game's own loot lines (CHAT_MSG_LOOT): "X has selected Need for: [item]",
-- "X won: [item]" with the winning roll, "Everyone passed on: [item]". One entry is kept per item that was rolled for: day, time, item, winner, how, roll, who else rolled
-- and how, group and content. Two views: the "Group wins" dock card (this login only, newest first) and the Group win history window (every day, copyable, with a total per player).
-- Idle cost: one chat event that is read only when the line is a loot roll line; nothing runs by itself. Lines about other things are ignored at the first test.
local ns = AzerothMentor5NS
local GW = {}
ns.GroupWins = GW
local S, A = ns.Settings, ns.Api
local function opt(k) return S.Get("groupwins", k) end
local MAX = 800
local function db()
  local d = AzerothMentor5DB; if not d then return { list = {} } end
  d.gw = d.gw or {}; d.gw.list = d.gw.list or {}
  return d.gw
end
-- 5.0.821: the session is saved per character, so a /reload or a crash does not empty the card. It goes on until two hours pass without a roll or a login; New on the card starts a fresh one.
local KEEP = 2 * 3600
local function clock() return _G.time and _G.time() or 0 end
local function myName() return A.Str(A.Safe(_G.UnitName, "player")) or "?" end
local function isMe(n) local me = myName(); return n == me or (type(n) == "string" and n:sub(1, #me + 1) == me .. " ") end      -- this game writes a first name alone in one place and the full name in another
local sessOf, sessNow
local function sess()
  local me = myName(); if sessNow and sessOf == me then return sessNow end
  local d = db(); d.sess = type(d.sess) == "table" and d.sess or {}; local s = d.sess[me]; local now = clock()
  if not s or now - math.max(s.last or 0, s.start or 0) > KEEP or (s.start or 0) > now + 600 then s = { start = now, last = now }; d.sess[me] = s end
  s.last = now; if me ~= "?" then sessOf, sessNow = me, s end
  return s
end
GW.unsaved = 0      -- rolls since the game last wrote its files (it does that only on a reload or a logout)
-- the game's loot roll sentences, with the order of their values. who = player, roll = number, item = link. A sentence that is missing in this game is skipped.
local SPEC = {
  { "LOOT_ROLL_WON_NO_SPAM_NEED", "won", "Need", { "who", "roll", "item" } },
  { "LOOT_ROLL_WON_NO_SPAM_GREED", "won", "Greed", { "who", "roll", "item" } },
  { "LOOT_ROLL_WON_NO_SPAM_DE", "won", "Disenchant", { "who", "roll", "item" } },
  { "LOOT_ROLL_YOU_WON_NO_SPAM_NEED", "won", "Need", { "roll", "item" }, true },
  { "LOOT_ROLL_YOU_WON_NO_SPAM_GREED", "won", "Greed", { "roll", "item" }, true },
  { "LOOT_ROLL_YOU_WON_NO_SPAM_DE", "won", "Disenchant", { "roll", "item" }, true },
  { "LOOT_ROLL_WON", "won", nil, { "who", "item" } },
  { "LOOT_ROLL_YOU_WON", "won", nil, { "item" }, true },
  { "LOOT_ROLL_NEED", "pick", "Need", { "who", "item" } },
  { "LOOT_ROLL_NEED_SELF", "pick", "Need", { "item" }, true },
  { "LOOT_ROLL_GREED", "pick", "Greed", { "who", "item" } },
  { "LOOT_ROLL_GREED_SELF", "pick", "Greed", { "item" }, true },
  { "LOOT_ROLL_DISENCHANT", "pick", "Disenchant", { "who", "item" } },
  { "LOOT_ROLL_DISENCHANT_SELF", "pick", "Disenchant", { "item" }, true },
  { "LOOT_ROLL_ALL_PASSED", "allpass", nil, { "item" } },      -- 5.0.653: before "X passed on", which also fits "Everyone passed on" and saved a player called Everyone
  { "LOOT_ROLL_PASSED", "pick", "Pass", { "who", "item" } },
  { "LOOT_ROLL_PASSED_SELF", "pick", "Pass", { "item" }, true },
  { "LOOT_ROLL_ROLLED_NEED", "rolled", "Need", { "roll", "item", "who" } },
  { "LOOT_ROLL_ROLLED_GREED", "rolled", "Greed", { "roll", "item", "who" } },
  { "LOOT_ROLL_ROLLED_DE", "rolled", "Disenchant", { "roll", "item", "who" } },
}
local compiled
local function compile()
  if compiled then return compiled end
  compiled = {}
  for _, sp in ipairs(SPEC) do
    local fmt = _G[sp[1]]
    if type(fmt) == "string" and fmt ~= "" then
      local fields, order = sp[4], {}
      -- 5.0.629: this game's roll sentences start with an extra value (the id inside the "[Loot]" link), so every value sat one place off: the card showed
      -- the id as the winner and the winner as the item. A sentence with more values than expected gets "id" in front for each extra one.
      do local cnt = 0; for _ in fmt:gmatch("%%%d*%$?[sd]") do cnt = cnt + 1 end
        if cnt > #fields then local nf = {}; for _ = 1, cnt - #fields do nf[#nf + 1] = "id" end; for _, f in ipairs(fields) do nf[#nf + 1] = f end; fields = nf end
      end
      local pat, seq = "", 0
      local i = 1
      while i <= #fmt do
        local c = fmt:sub(i, i)
        if c == "%" then
          local n, conv = fmt:match("^%%(%d+)%$([sd])", i)
          local len
          if n then len = #n + 3 else conv = fmt:match("^%%([sd])", i); len = 2 end
          if conv then
            seq = seq + 1
            order[#order + 1] = fields[tonumber(n) or seq]
            pat = pat .. (conv == "d" and "(%d+)" or "(.-)")
            i = i + len
          elseif fmt:sub(i + 1, i + 1) == "%" then pat = pat .. "%%"; i = i + 2
          else pat = pat .. "%%"; i = i + 1 end
        else
          pat = pat .. (c:match("[%^%$%(%)%.%[%]%*%+%-%?]") and ("%" .. c) or c)
          i = i + 1
        end
      end
      compiled[#compiled + 1] = { pat = "^" .. pat .. "$", order = order, kind = sp[2], how = sp[3], me = sp[5] }
    end
  end
  if #compiled == 0 then local c = compiled; compiled = nil; return c end      -- the game's sentences were not there yet: look again next time
  return compiled
end
local function plain(s) return (s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
-- one loot line -> { kind, how, who, roll, item } or nil
function GW.Parse(text)
  if type(text) ~= "string" or A.IsSecret(text) or not text:find("|Hitem:", 1, true) then return nil end
  -- 5.0.626: the last few raw lines are kept for the check report (a card showed a number where the item should be), and this game's "[Loot]: " start is cut off first
  GW.raw = GW.raw or {}; GW.raw[#GW.raw + 1] = text; while #GW.raw > 6 do table.remove(GW.raw, 1) end
  local stripped = text:gsub("^|H[^|]*|h%[[^%]]-%]|h:%s*", ""):gsub("^%[[^%]]-%]:%s*", "")
  for _, c in ipairs(compile()) do
    -- 5.0.653: the line without its "[Loot]: " start is tried first; matched whole, that start ended up inside the player's name
    local m = { stripped:match(c.pat) }
    if m[1] == nil and stripped ~= text then m = { text:match(c.pat) } end
    if m[1] ~= nil then
      local r = { kind = c.kind, how = c.how }
      for i, f in ipairs(c.order) do r[f] = m[i] end
      -- the item must be the item link and the player must not be one: if this game orders the values differently, put them right
      local link = text:match("(|c[^|]*|Hitem:.-|h|r)") or text:match("(|Hitem:.-|h)")
      if r.who and r.who:find("|Hitem:", 1, true) then local w = r.item; r.item = link or r.who; r.who = (w and not w:find("|Hitem:", 1, true)) and w or nil end
      if link and not (r.item and r.item:find("|Hitem:", 1, true)) then
        if r.item and not r.who and not r.item:match("^%d+$") then r.who = r.item end
        r.item = link
      end
      if r.who and r.who:match("^%d+$") then r.who = nil end
      if r.who then r.who = r.who:gsub("^|H[^|]*|h%[[^%]]-%]|h:%s*", "") end
      if c.me or r.who == "You" then r.who = (_G.UnitName and A.Safe(_G.UnitName, "player")) or "You"; r.me = true end
      if r.roll then r.roll = tonumber(r.roll) end
      if r.who then r.who = plain(r.who):gsub("^Loot:%s*", ""):gsub("%-.+$", "") end
      return r
    end
  end
end
-- items still being rolled for: item link -> { picks = { name = how }, rolls = { name = {how, roll} }, t = time }
local open = {}
local function groupText()
  local n = (_G.GetNumGroupMembers and A.Safe(_G.GetNumGroupMembers)) or 0
  if type(n) ~= "number" or A.IsSecret(n) or n <= 1 then return "Solo" end
  local raid = _G.IsInRaid and A.Safe(_G.IsInRaid)
  if not A.IsSecret(raid) and raid == true then return "Raid " .. n end
  return "Party " .. n
end
local function contentText()
  local r = _G.GetInstanceInfo and { A.Safe(_G.GetInstanceInfo) }
  if r and type(r[1]) == "string" and not A.IsSecret(r[1]) then
    local ty = r[2]
    if ty == "party" or ty == "raid" or ty == "pvp" or ty == "arena" then return r[1] .. (ty == "party" and " (dungeon)" or (ty == "raid" and " (raid)" or " (battleground)")) end
  end
  local z = _G.GetZoneText and A.Safe(_G.GetZoneText)
  if type(z) ~= "string" or A.IsSecret(z) or z == "" then return "Unknown" end
  return z
end
local function itemKey(link) return link:match("|Hitem:(%d+)") or link end
local function get(item)
  local k = itemKey(item)
  local o = open[k]
  local now = _G.time and _G.time() or 0
  if not o or now - (o.t or 0) > 180 then o = { picks = {}, rolls = {}, t = now, link = item }; open[k] = o end
  return o
end
local function record(e)
  local t = _G.time and _G.time() or 0
  e.t = t
  e.day = _G.date and _G.date("%Y-%m-%d", t) or "?"
  e.hm = _G.date and _G.date("%H:%M", t) or "?"
  e.me = (_G.UnitName and A.Safe(_G.UnitName, "player")) or "?"
  e.group, e.content = groupText(), contentText()
  local lg = db().list
  lg[#lg + 1] = e; sess().last = t; GW.unsaved = GW.unsaved + 1
  while #lg > MAX do table.remove(lg, 1) end
  GW.ToRun(e)
end
function GW.ToRun(e)      -- 5.0.722: the dungeon run history shows who won each roll, and how
  local B = ns.DungeonBar; local id = type(e.item) == "string" and e.item:match("|Hitem:(%d+)")
  if B and B.Roll and id then pcall(B.Roll, id, e.item:match("|h%[(.-)%]|h"), e.winner, e.how, e.roll) end
end
local function others(o, winner)
  local out = {}
  for n, h in pairs(o.picks) do if n ~= winner then out[#out + 1] = { n = n, how = h, roll = o.rolls[n] and o.rolls[n].roll } end end
  for n, r in pairs(o.rolls) do if n ~= winner and not o.picks[n] then out[#out + 1] = { n = n, how = r.how, roll = r.roll } end end
  table.sort(out, function(a, b) return (a.roll or 0) > (b.roll or 0) end)
  return out
end
function GW.OnEvent(ev, text)
  if ev ~= "CHAT_MSG_LOOT" then return end
  -- 5.0.628: when the roll line did not name the winner (the card said "? won"), the "X receives loot: [item]" line that follows does
  if type(text) == "string" and not A.IsSecret(text) and text:find("|Hitem:", 1, true) then
    local t2 = text:gsub("^|H[^|]*|h%[[^%]]-%]|h:%s*", ""):gsub("^%[[^%]]-%]:%s*", "")
    local who = t2:match("^(.-) receives loot: ") or t2:match("^(.-) receives item: ")
    local mine = t2:find("^You receive") ~= nil
    if who or mine then
      local id = t2:match("|Hitem:(%d+)"); local lg = db().list; local now = _G.time and _G.time() or 0
      for i = #lg, math.max(1, #lg - 4), -1 do
        local e = lg[i]
        if e and (e.winner == "?" or e.winner == nil) and not e.passed and now - (e.t or 0) <= 30 and type(e.item) == "string" and e.item:match("|Hitem:(%d+)") == id then
          if mine then e.winner = (_G.UnitName and A.Safe(_G.UnitName, "player")) or "You"; e.mine = true
          else e.winner = plain(who):gsub("^Loot:%s*", ""):gsub("%-.+$", "") end
          if ns.DungeonBar and ns.DungeonBar.RollWho then pcall(ns.DungeonBar.RollWho, id, e.winner) end
          GW.Card(); break
        end
      end
    end
  end
  local r = GW.Parse(text); if not r then return end
  local o = get(r.item)
  if r.kind == "pick" and r.who then o.picks[r.who] = r.how
  elseif r.kind == "rolled" and r.who then o.rolls[r.who] = { how = r.how, roll = r.roll }; o.picks[r.who] = o.picks[r.who] or r.how
  elseif r.kind == "won" then
    local how = r.how or (o.picks[r.who or ""]) or "Roll"
    if how == "Pass" then how = "Roll" end
    local oth = others(o, r.who)
    local list = {}; for _, x in ipairs(oth) do list[#list + 1] = { n = x.n, h = x.how, r = x.roll } end
    local wr = o.rolls[r.who or ""]      -- 5.0.653: the "won" line of the older style has no number; the winner's own roll line had it
    record({ item = r.item, winner = r.who or "?", how = how, roll = r.roll or (wr and wr.roll) or nil, others = list, passed = false, mine = r.me or nil })
    open[itemKey(r.item)] = nil
    GW.Card()
  elseif r.kind == "allpass" then
    record({ item = r.item, winner = "Nobody", how = "Pass", others = {}, passed = true })
    open[itemKey(r.item)] = nil
    GW.Card()
  end
end
-- ---- after a crash: the rolls that were never written are asked back from a group member who has Mentor (5.0.821) ----
-- Question "Q;<seconds back>", answers "E;<seconds ago>;<how>;<roll>;<winner>;<quality colour>;<item string>;<name>". One question per login, answers only for 20 seconds after it, everything checked before it is kept.
local PRE, regd, asked, heard = "AM5GW", false, nil, 0
local function channel() if not A.Yes(_G.IsInGroup) then return nil end if _G.LE_PARTY_CATEGORY_INSTANCE and A.Yes(_G.IsInGroup, _G.LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end return A.Yes(_G.IsInRaid) and "RAID" or "PARTY" end
local function send(t) local f = (_G.C_ChatInfo and _G.C_ChatInfo.SendAddonMessage) or _G.SendAddonMessage; local ch = channel(); if f and ch and #t <= 250 then pcall(f, PRE, t, ch) end end
local function pack(e, now)
  if e.passed or type(e.item) ~= "string" or not e.winner then return nil end
  local istr, nm = e.item:match("|H(item:[%d:%-]+)|h%[(.-)%]"); if not istr then return nil end
  return table.concat({ "E", math.max(0, now - (e.t or now)), e.how or "Roll", e.roll or 0, (e.winner:gsub(";", "")), e.item:match("|c(%x%x%x%x%x%x%x%x)") or "ffffffff", istr, (nm:gsub(";", "")) }, ";")
end
local HOWS = { Need = true, Greed = true, Disenchant = true, Roll = true }
function GW.Take(text, who)      -- one answer -> true when it was a roll Mentor did not have
  local age, how, roll, win, col, istr, nm = text:match("^E;(%d+);(%a+);(%d+);([^;|]+);(%x%x%x%x%x%x%x%x);(item:[%d:%-]+);([^;|]+)$")
  age, roll = tonumber(age), tonumber(roll); if not age or age > 3 * 3600 or not HOWS[how] or roll > 100 or #win > 40 or #nm > 80 then return false end
  local t, id, lg = clock() - age, istr:match("item:(%d+)"), db().list; if roll == 0 then roll = nil end
  for i = #lg, math.max(1, #lg - 120), -1 do local e = lg[i]; if type(e.item) == "string" and e.item:match("|Hitem:(%d+)") == id and math.abs((e.t or 0) - t) < 300 and (e.roll == roll or not e.roll or not roll) and (e.winner == win or e.winner == "?" or e.mine) then return false end end
  local me = myName(); local e = { item = "|c" .. col .. "|H" .. istr .. "|h[" .. nm .. "]|h|r", winner = win, how = how, roll = roll, others = {}, passed = false, mine = isMe(win) or nil, from = who, t = t, me = me,
    day = _G.date and _G.date("%Y-%m-%d", t) or "?", hm = _G.date and _G.date("%H:%M", t) or "?", group = groupText(), content = contentText() }
  local at = #lg + 1; while at > 1 and (lg[at - 1].t or 0) > t do at = at - 1 end; table.insert(lg, at, e); while #lg > MAX do table.remove(lg, 1) end
  if t < (sess().start or 0) and clock() - t < KEEP then sess().start = t end
  GW.unsaved, GW.restored = GW.unsaved + 1, (GW.restored or 0) + 1
  return true
end
local function onAddon(_, prefix, text, _, from)
  if prefix ~= PRE or type(text) ~= "string" or A.IsSecret(text) or type(from) ~= "string" or A.IsSecret(from) then return end
  from = from:gsub("%-.+$", ""); if isMe(from) then return end
  local back = tonumber(text:match("^Q;(%d+)$")); local now = clock()
  if back then      -- somebody came back: send what they may have missed, unless another member is already doing it
    if opt("share") == false then return end
    local out = {}; back = math.min(back, 3 * 3600)
    for _, e in ipairs(db().list) do if now - (e.t or 0) <= back then local p = pack(e, now); if p then out[#out + 1] = p end end end
    if #out == 0 then return end
    heard = 0; local wait = .5 + math.random() * 2.5
    ns.Sched.After(wait, function() if heard > 0 then return end for i = math.max(1, #out - 39), #out do ns.Sched.After((i - math.max(1, #out - 39)) * .15, function() send(out[i]) end) end end)
  elseif text:sub(1, 2) == "E;" then
    heard = heard + 1
    if asked and now - asked <= 20 and GW.Take(text, from) then ns.Ev.Coalesce("gwback", 1.5, function() GW.Card(); if GW.restored and GW.restored > 0 then ns.Say(("Group wins: got %d roll%s back from %s."):format(GW.restored, GW.restored == 1 and "" or "s", from)); GW.restored = 0 end end) end
  end
end
GW.OnAddon = onAddon
function GW.Ask()
  if opt("share") == false or not channel() then return false end
  asked = clock(); local s = sess(); local lg = db().list; local lastT = lg[#lg] and lg[#lg].t or 0
  send("Q;" .. math.max(60, math.min(3 * 3600, asked - math.max(lastT, asked - 3 * 3600) + 300))); return true
end
function GW.New() local s = sess(); s.start = clock() + 1; s.last = s.start; GW.Card(true) end
function GW.Save() if A.InCombat() then ns.Say("Group wins: not in a fight. Press Save when it is over.") return end if _G.ReloadUI then _G.ReloadUI() end end
function GW.Session()
  local out = {}
  local from, me = sess().start or 0, myName()
  for _, e in ipairs(db().list) do if (e.t or 0) >= from and (e.me == nil or e.me == me) then out[#out + 1] = e end end
  return out
end
local HOWCOL = { Need = "|cffff8060", Greed = "|cffffd060", Disenchant = "|cffb080ff", Roll = "|cffc0c0c0", Pass = "|cff909090" }
local function line(e)
  if e.passed then return "everyone passed" end
  local r = e.roll and (" " .. e.roll) or ""
  return ("%s won with %s%s|r%s"):format(e.winner or "?", HOWCOL[e.how] or "|cffffffff", e.how or "?", r)
end
-- 5.0.626 looks: the item by its name in its quality colour (with its picture), the winner in their class colour
local QHEX = { [0] = "9d9d9d", "ffffff", "1eff00", "0070dd", "a335ee", "ff8000" }
local function itemText(link, info)
  local nm = (info and info.name) or (type(link) == "string" and link:match("%[(.-)%]")) or nil
  if not nm then local id = type(link) == "string" and link:match("item:(%d+)"); nm = id and ("item " .. id) or "item" end
  return ("|cff%s%s|r"):format(QHEX[info and info.quality or -1] or "ffffff", nm)
end
local function whoText(n)
  if not n then return "?" end
  local tok
  local function try(u) if A.Yes(_G.UnitExists, u) then local un = A.Str(A.Safe(_G.UnitName, u)); if un and (un == n or n:find(un, 1, true) == 1) then local _, t = A.Safe(_G.UnitClass, u); tok = A.Str(t) end end end
  try("player"); for i = 1, 4 do if not tok then try("party" .. i) end end
  if not tok and A.Yes(_G.IsInRaid) then for i = 1, 40 do if not tok then try("raid" .. i) end end end
  local c = tok and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[tok]
  if c and c.r then return ("|cff%02x%02x%02x%s|r"):format(c.r * 255, c.g * 255, c.b * 255, n) end
  return "|cffe6e6e6" .. n .. "|r"
end
local LT = { { key = "win", label = "Wins" }, { key = "head", label = "Total" } }
function GW.Card(force)
  if not (ns.Modules.IsOn("groupwins") and opt("card") ~= false) and not force then ns.Dock.Hide("groupwins"); return end
  local list = GW.Session()
  if #list == 0 and not force then ns.Dock.Hide("groupwins"); return end
  local need, greed = 0, 0
  for _, e in ipairs(list) do if e.how == "Need" then need = need + 1 elseif e.how == "Greed" then greed = greed + 1 end end
  local rows = { { type = "head", text = #list == 0 and "No group rolls yet" or (#list .. (#list == 1 and " roll" or " rolls") .. ": " .. need .. " Need, " .. greed .. " Greed") } }
  local show = tonumber(opt("rows")) or 6
  for i = #list, math.max(1, #list - show + 1), -1 do
    local e = list[i]
    local info = A.ItemInfo(e.item)
    local tl = {}
    for _, x in ipairs(e.others or {}) do tl[#tl + 1] = ("%s  %s%s"):format(x.n, x.h or "?", x.r and (" " .. x.r) or "") end
    rows[#rows + 1] = { type = "win", icon = info and info.icon, link = e.item,
      text = e.passed and (itemText(e.item, info) .. "  |cff909090everyone passed|r")
        or ("%s  %s |cff9a9aa6won|r %s%s|r%s"):format(itemText(e.item, info), e.mine and "|cff66e673You|r" or whoText(e.winner), HOWCOL[e.how] or "|cffffffff", e.how or "?", e.roll and (" |cff9a9aa6" .. e.roll .. "|r") or ""),
      tip = { plain(e.item), ("%s, %s\n%s\n%s"):format(line(e), e.hm or "?", e.group or "?", e.content or "?") .. (#tl > 0 and ("\nAlso rolled:\n" .. table.concat(tl, "\n")) or "") } }
  end
  ns.Dock.Show("groupwins", { title = "Group wins", icon = "Interface\\Buttons\\UI-GroupLoot-Dice-Up", w = 360, fit = true, rows = rows, lineTypes = LT, force = force,
    buttons = { { "History", function() GW.History() end, "Every roll ever saved, by day, with a total per player." },
      GW.unsaved > 0 and { "Save", GW.Save, ("%d roll%s only in memory so far. The game writes add-on data only on a reload or a logout, so a crash would lose them. Save reloads the screen (a few seconds)."):format(GW.unsaved, GW.unsaved == 1 and " is" or "s are") } or { "New", GW.New, "Start a fresh count on this card. The history keeps everything." } },
    tip = "Who won each group loot roll this session, and with Need or Greed. It stays through a reload, and goes on for two hours after the last roll. Hover a line for the others who rolled. Right-click to snooze." })
end
function GW.Text()
  local lg, out, day = db().list, {}, nil
  if #lg == 0 then return "No group rolls recorded yet. Loot with a group on Need before Greed and every roll appears here." end
  local per, tot = {}, {}
  for _, e in ipairs(lg) do
    per[e.day or "?"] = (per[e.day or "?"] or 0) + 1
    if not e.passed and e.winner then
      local p = tot[e.winner] or { need = 0, greed = 0, de = 0, other = 0 }; tot[e.winner] = p
      if e.how == "Need" then p.need = p.need + 1 elseif e.how == "Greed" then p.greed = p.greed + 1 elseif e.how == "Disenchant" then p.de = p.de + 1 else p.other = p.other + 1 end
    end
  end
  local names = {}; for n in pairs(tot) do names[#names + 1] = n end
  table.sort(names, function(a, b) return (tot[a].need + tot[a].greed + tot[a].de + tot[a].other) > (tot[b].need + tot[b].greed + tot[b].de + tot[b].other) end)
  out[#out + 1] = "WINS PER PLAYER (all saved rolls)"
  for _, n in ipairs(names) do local p = tot[n]; out[#out + 1] = ("  %-18s %d won:  %d Need, %d Greed, %d Disenchant%s"):format(n, p.need + p.greed + p.de + p.other, p.need, p.greed, p.de, p.other > 0 and (", " .. p.other .. " other") or "") end
  for i = #lg, 1, -1 do
    local e = lg[i]
    if e.day ~= day then day = e.day; out[#out + 1] = ""; out[#out + 1] = ("%s  (%d rolls)"):format(day or "?", per[day or "?"] or 0) end
    local oth = {}; for _, x in ipairs(e.others or {}) do oth[#oth + 1] = ("%s %s%s"):format(x.n, x.h or "?", x.r and (" " .. x.r) or "") end
    out[#out + 1] = ("%s  %s  -  %s  |  %s  |  %s%s"):format(e.hm or "?", e.item or "?", line(e):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""), e.group or "?", e.content or "?", #oth > 0 and ("  |  also: " .. table.concat(oth, ", ")) or "")
  end
  return table.concat(out, "\n")
end
function GW.History()
  local f = ns.Window.TextWindow("groupwinhist", "Group win history", 760, 480, true)
  f:SetText(GW.Text()); f:Show()
end
function GW.Clear() db().list = {}; open = {}; GW.unsaved = 0; GW.Card() end
function GW.Status()
  local L = { ("Group wins: %d saved, %d this session, %d being rolled for now"):format(#db().list, #GW.Session(), (function() local n = 0 for _ in pairs(open) do n = n + 1 end return n end)()) }
  L[#L + 1] = ("Session since %s | not written to disk yet: %d | asked the group for missing rolls: %s"):format(_G.date and _G.date("%H:%M", sess().start) or "?", GW.unsaved, asked and (clock() - asked) .. " s ago" or "no (not in a group, or Recover is off)")
  L[#L + 1] = "Last loot lines as the game sent them (colour codes shown with !):"
  for _, t in ipairs(GW.raw or {}) do L[#L + 1] = "  " .. tostring(t):gsub("|", "!") end
  local lg = db().list; local e = lg[#lg]
  if e then L[#L + 1] = ("Last saved win: item [%s] winner [%s] how [%s] roll [%s]"):format(tostring(e.item):gsub("|", "!"), tostring(e.winner), tostring(e.how), tostring(e.roll)) end
  return table.concat(L, "\n")
end
function GW.OnLogin()
  compile(); sess()
  if not regd then regd = true; local r = _G.C_ChatInfo and _G.C_ChatInfo.RegisterAddonMessagePrefix or _G.RegisterAddonMessagePrefix; if r then pcall(r, PRE) end; ns.Ev.On("CHAT_MSG_ADDON", "groupwins", onAddon) end
  if #GW.Session() > 0 then GW.Card() end      -- the card is back after a reload
  ns.Sched.After(4, GW.Ask)
end
function GW.Preview()
  ns.Preview.Show("groupwins", "Group wins preview", function(p)
    p:Box(0, 0, 330, 120, .09, .09, .12, .96)
    p:Text(8, 8, "3 rolls: 1 Need, 2 Greed", .95, .95, .6, 314)
    p:Text(8, 28, "Soldier's Wristguards  Ana won with Need 91", .78, .78, .82, 314)
    p:Text(8, 44, "Linen Cloak  Bo won with Greed 64", .78, .78, .82, 314)
    p:Text(8, 60, "Copper Ring  everyone passed", .78, .78, .82, 314)
  end)
end
S.Define("groupwins", {
  { key = "card", default = true, kind = "check", label = "Session card", tip = "The Group wins dock card: who won each group roll this session. It stays through a reload. It appears with the first roll.", tab = "Group wins", preview = true },
  { key = "share", default = true, kind = "check", label = "Recover", tip = "After a crash, Mentor asks your group for the rolls it lost, and answers when a group member asks. Only works with somebody who has Mentor too. Nothing is shown in chat to others.", tab = "Group wins" },
  { key = "rows", default = 6, kind = "slider", min = 3, max = 12, step = 1, label = "Lines on the card", tip = "How many of the newest rolls the card lists.", tab = "Group wins", preview = true },
})
S.OnChange("groupwins", "groupwins", function() GW.Card() end)
ns.Mark("Helpers/GroupWins")

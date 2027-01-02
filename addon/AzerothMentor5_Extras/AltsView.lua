-- Alts overview: one row per character you have played with Mentor on: level, zone, gold, rested, professions, mail, and when you last played it. Each line type has its own switch.
-- It writes a short record of THIS character a few seconds after login, on level-up, at the mailbox and at logout, and reads the others' records. Nothing else runs, and nothing is sent anywhere.
local ns = AzerothMentor5NS
local AV = {}
ns.AltsView = AV
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("altview", k) end
local function store() AzerothMentor5DB = AzerothMentor5DB or {}; AzerothMentor5DB.altsv = AzerothMentor5DB.altsv or {}; return AzerothMentor5DB.altsv end
local function now() return (_G.time and _G.time()) or 0 end
local function num(v) if A.IsSecret(v) then return nil end return tonumber(v) end      -- 5.0.744: the game can hide these numbers; a hidden one is skipped

-- what to remember about this character
function AV.Record()
  local guid = A.Safe(_G.UnitGUID, "player"); if type(guid) ~= "string" or A.IsSecret(guid) then return end
  -- 5.0.737: when you leave the game (not on a reload) it has already emptied your money, experience and gear: everything reads 0. Nobody has 0 strength, so then the last good record stays.
  if num(A.Safe(_G.UnitStat, "player", 1)) == 0 then local old = store()[guid]; if old then old.seen = now() end return end
  local p = ns.State and ns.State.Player and ns.State.Player() or {}
  local r = store()[guid] or {}
  r.name = p.name or r.name; r.classKey = p.classKey or r.classKey; r.class = p.class or r.class; r.level = num(p.level) or r.level
  r.xp, r.xpMax = num(A.Safe(_G.UnitXP, "player")) or r.xp, num(A.Safe(_G.UnitXPMax, "player")) or r.xpMax
  r.rested = num(A.Safe(_G.GetXPExhaustion))                       -- nil when none
  r.resting = A.Yes(_G.IsResting)
  r.money = num(A.Safe(_G.GetMoney))
  r.zone = A.Safe(_G.GetRealZoneText); if type(r.zone) ~= "string" or r.zone == "" or A.IsSecret(r.zone) then r.zone = nil end
  r.bind = A.Safe(_G.GetBindLocation); if type(r.bind) ~= "string" or A.IsSecret(r.bind) then r.bind = nil end
  local pr = ns.State and ns.State.Professions and ns.State.Professions() or {}
  local list = {}
  for name, t in pairs(pr) do
    if type(name) == "string" and type(t) == "table" and (ns.AltsView.PROF[name]) then list[#list + 1] = { n = name, r = t.rank or 0, m = t.max or 0 } end
  end
  table.sort(list, function(a, b) if a.r ~= b.r then return a.r > b.r end return a.n < b.n end)
  r.profs = list
  -- 5.0.441: more to show on a character's own page (all read from the game once, at these same moments)
  do
    local function str(v) if type(v) == "string" and v ~= "" and not A.IsSecret(v) then return v end end
    r.race = str(A.Safe(_G.UnitRace, "player")) or r.race
    r.raceID = num((select(3, A.Safe(_G.UnitRace, "player")))) or r.raceID; r.sex = num(A.Safe(_G.UnitSex, "player")) or r.sex      -- for the body on the paperdoll
    r.faction = str(A.Safe(_G.UnitFactionGroup, "player")) or r.faction
    r.guild = str(A.Safe(_G.GetGuildInfo, "player"))
    r.hp = num(A.Safe(_G.UnitHealthMax, "player")) or r.hp
    r.pw = num(A.Safe(_G.UnitPowerMax, "player")) or r.pw
    r.pwType = num(A.Safe(_G.UnitPowerType, "player")) or r.pwType
    r.armor = num(A.Safe(_G.UnitArmor, "player")) or r.armor
    local st = {}; for i = 1, 5 do st[i] = num(A.Safe(_G.UnitStat, "player", i)) end; if st[1] then r.stats = st end
    if _G.GetAverageItemLevel then local ok, _, eq = pcall(_G.GetAverageItemLevel); if ok and num(eq) then r.ilvl = math.floor(num(eq) + .5) end end
    local C = _G.C_Container; local fr, tot = 0, 0
    local nf = (C and C.GetContainerNumFreeSlots) or _G.GetContainerNumFreeSlots; local ng = (C and C.GetContainerNumSlots) or _G.GetContainerNumSlots
    if nf and ng then for bag = 0, (tonumber(_G.NUM_TOTAL_EQUIPPED_BAG_SLOTS) or 4) do local f = num(A.Safe(nf, bag)); local t = num(A.Safe(ng, bag)); if f and t then fr = fr + f; tot = tot + t end end; if tot > 0 then r.bagFree, r.bagTotal = fr, tot end end
  end
  if A.Yes(_G.HasNewMail) then r.newMail = true end
  r.seen = now()
  store()[guid] = r
  r.me = nil
  AV.me = guid
end
-- the skills worth listing (primary and secondary professions); weapon skills and languages are left out
AV.PROF = { Alchemy = 1, Blacksmithing = 1, Enchanting = 1, Engineering = 1, Herbalism = 1, Leatherworking = 1, Mining = 1, Skinning = 1, Tailoring = 1, Cooking = 1, ["First Aid"] = 1, Fishing = 1, Lockpicking = 1, Poisons = 1 }

function AV.MailSeen()
  local guid = AV.me or A.Safe(_G.UnitGUID, "player"); local r = guid and store()[guid]; if not r then return end
  local n = num(A.Safe(_G.GetInboxNumItems)); if n then r.mail = n; r.newMail = nil; r.mailAt = now() end
end

local function money(c)
  c = num(c); if not c then return nil end
  local g, s = math.floor(c / 10000), math.floor((c % 10000) / 100)
  if g > 0 then return g .. "g" .. (s > 0 and (" " .. s .. "s") or "") end
  return s .. "s"
end
local function ago(t)
  t = num(t); if not t or t <= 0 then return nil end
  local d = math.max(0, now() - t)
  if d < 120 then return "now" elseif d < 7200 then return math.floor(d / 60) .. " min ago" elseif d < 172800 then return math.floor(d / 3600) .. " h ago" end
  return math.floor(d / 86400) .. " days ago"
end
-- rested % of a level bar: the saved amount, grown while the character was logged out (in an inn a full bar takes 8 hours x 20; outside it grows a quarter as fast)
local function restedPct(r, isMe)
  local mx = num(r.xpMax); if not mx or mx <= 0 then return nil end
  local have = num(r.rested) or 0
  if not isMe and r.seen then
    local hrs = math.max(0, (now() - r.seen) / 3600)
    have = have + hrs * (mx * 0.05 / 8) * (r.resting and 1 or .25)
  end
  have = math.min(have, mx * 1.5)
  return math.floor(have / mx * 100 + .5)
end

AV.upgOf = setmetatable({}, { __mode = "k" })   -- character record -> what other characters could give it (filled when the list is built)
local function upText(l) local u = l[1]; return "|cff66ff66upgrade: " .. tostring(u.name) .. " from " .. tostring(u.holder) .. "|r" .. (#l > 1 and ("  +" .. (#l - 1) .. " more") or "") end
local LINES = {   -- key, label, builder(r, isMe) -> text or nil
  { "upg", "Upgrades", function(r) local l = AV.upgOf[r]; if l and #l > 0 then return upText(l) end end },
  { "zone", "Zone", function(r) return r.zone end },
  { "xp", "XP", function(r) local m = num(r.xpMax); if m and m > 0 and num(r.xp) then return ("xp %d%%"):format(math.floor(r.xp / m * 100)) end end },
  { "rested", "Rested", function(r, me) local p = restedPct(r, me); if p and p > 0 then return ("rested %s%d%%"):format(me and "" or "~", p) end end },
  { "gold", "Gold", function(r) return money(r.money) end },
  { "profs", "Professions", function(r) local t = {}; for _, x in ipairs(r.profs or {}) do t[#t + 1] = x.n .. " " .. x.r end; if #t > 0 then return table.concat(t, ", ") end end },
  { "mail", "Mail", function(r) if r.newMail then return "new mail" end if r.mail and r.mail > 0 then return "mail " .. r.mail end end },
  { "seen", "Seen", function(r, me) return me and "playing now" or ago(r.seen) end },
}
AV.LINES = LINES

local function classColor(token)
  local c = type(token) == "string" and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[token]
  if c then return ("|cff%02x%02x%02x"):format(math.floor((c.r or 1) * 255), math.floor((c.g or 1) * 255), math.floor((c.b or 1) * 255)) end
  return "|cffffffff"
end
local function title(s) s = tostring(s or ""); return (s:sub(1, 1):upper() .. s:sub(2):lower()) end
local function classIcon(r)
  local k = r.classKey or (r.class and r.class:upper()); if type(k) ~= "string" then return nil end
  return "Interface\\Icons\\ClassIcon_" .. title(k)
end

-- the page rows: this character first, then the others by level
function AV.Overview()
  AV.Record()
  local list = {}
  for guid, r in pairs(store()) do if type(r) == "table" and r.name then list[#list + 1] = { guid = guid, r = r } end end
  table.sort(list, function(a, b)
    local am, bm = a.guid == AV.me, b.guid == AV.me
    if am ~= bm then return am end
    if (a.r.level or 0) ~= (b.r.level or 0) then return (a.r.level or 0) > (b.r.level or 0) end
    return tostring(a.r.name) < tostring(b.r.name)
  end)
  local rows = {}
  -- 5.0.435: a quick look across every character: what alts hold for you, who has which profession, who has mail, what alts could send for your professions
  if #list >= 2 then
    rows[#rows + 1] = { head = true, a = "Across your characters" }
    local nameOf, dup, cn = {}, {}, {}
    for _, e in ipairs(list) do nameOf[e.guid] = e.r.name; cn[e.r.name] = (cn[e.r.name] or 0) + 1 end
    for n, c in pairs(cn) do if c > 1 then dup[n] = true end end
    local function lab(r) return dup[r.name] and ("%s L%s"):format(r.name, tostring(r.level or "?")) or tostring(r.name) end
    -- upgrades from alts' gear
    if ns.Alts and ns.Alts.Evaluate then
      local ok, up = pcall(ns.Alts.Evaluate)
      if ok and type(up) == "table" and #up > 0 then
        local tip = { "Upgrades on alts", "Gear that is not bound on another character and beats what this one wears." }
        for i, u in ipairs(up) do if i <= 8 then tip[#tip + 1] = ("%s on %s: %s"):format(tostring(u.name), tostring(u.who), tostring(u.text or "")) end end
        rows[#rows + 1] = { a = "Upgrades for you on alts", b = #up .. " item" .. (#up == 1 and "" or "s") .. ": " .. tostring(up[1].name) .. " (" .. tostring(up[1].who) .. ")", c = "|cff66ff66", tip = tip, click = function() ns.Alts.Card(true) end }
      end
    end
    -- who has which profession
    local byProf, order = {}, {}
    for _, e in ipairs(list) do
      for _, x in ipairs(e.r.profs or {}) do
        if not byProf[x.n] then byProf[x.n] = {}; order[#order + 1] = x.n end
        byProf[x.n][#byProf[x.n] + 1] = { name = lab(e.r), rank = x.r, me = e.guid == AV.me }
      end
    end
    table.sort(order)
    for _, pn in ipairs(order) do
      local t = {}
      table.sort(byProf[pn], function(a, b) return a.rank > b.rank end)
      for _, w in ipairs(byProf[pn]) do t[#t + 1] = ("%s %d"):format(w.name, w.rank) end
      rows[#rows + 1] = { a = pn, b = table.concat(t, ", "), icon = ns.Professions and ns.Professions.Icon and ns.Professions.Icon(pn:upper():gsub(" ", "")) or nil, tip = { pn, "Characters that have this profession, best first.", table.concat(t, "\n") } }
    end
    -- mail
    local mt = {}
    for _, e in ipairs(list) do if e.r.newMail or (e.r.mail and e.r.mail > 0) then mt[#mt + 1] = ("%s %s"):format(lab(e.r), e.r.newMail and "new" or tostring(e.r.mail)) end end
    if #mt > 0 then rows[#rows + 1] = { a = "Mail waiting", b = table.concat(mt, ", "), c = "|cffffcc66", tip = { "Mail waiting", "Characters with letters in their mailbox when last seen." } } end
    -- what alts hold for this character's professions
    local P, I = ns.Professions, ns.Inv
    if P and P.Have and P.Needs and I and I.Count then
      local seenName, cnt = {}, 0
      for _, h in ipairs(P.Have()) do
        if h.rank < 300 then
          local okn, needs = pcall(P.Needs, h.key, h.rank, h.max)
          for _, e in ipairs(okn and needs or {}) do
            if (e.lack or 0) > 0 and e.id and not seenName[e.name] and cnt < 6 then
              seenName[e.name] = true
              local okc, _, who = pcall(I.Count, e.id)
              local t = {}
              for _, r in ipairs(okc and who or {}) do
                if not r.me then local n = (r.bags or 0) + (r.bank or 0) + (r.mail or 0); if n > 0 then t[#t + 1] = ("%s %d"):format(r.name or "?", n) end end
              end
              if #t > 0 then cnt = cnt + 1; rows[#rows + 1] = { a = e.name, b = "alts have: " .. table.concat(t, ", "), c = "|cff9ad0ff", tip = { e.name, ("%s needs %d more for %s."):format(tostring(nameOf[AV.me] or "This character"), e.lack, h.name), "Held by: " .. table.concat(t, ", ") } } end
            end
          end
        end
      end
    end
    rows[#rows + 1] = { head = true, a = "Characters" }
  end
  if #list < 2 then rows[#rows + 1] = { a = "Log in with your other characters once and they appear here.", dim = true, tip = { "Alts overview", "Mentor writes a short record of each character a few seconds after login, on level-up and at logout." } } end
  for _, e in ipairs(list) do
    local r, me = e.r, e.guid == AV.me
    local bits, tip = {}, { (r.name or "?") .. "  level " .. tostring(r.level or "?") .. " " .. title(r.class or r.classKey) }
    for _, ln in ipairs(LINES) do
      local ok, t = pcall(ln[3], r, me)
      if ok and t then
        tip[#tip + 1] = ln[2] .. ": " .. t
        if get(ln[1]) ~= false and not (ln[1] == "seen" and me) then bits[#bits + 1] = t end
      end
    end
    if r.bind then tip[#tip + 1] = "Hearthstone: " .. r.bind end
    rows[#rows + 1] = { c = classColor(r.classKey or (r.class and r.class:upper())), a = (r.name or "?") .. (me and " (you)" or "") .. "  " .. tostring(r.level or "?"), b = table.concat(bits, "  -  "), icon = classIcon(r), tip = tip }
  end
  return rows
end

local SLOT = { [1] = "Head", [2] = "Neck", [3] = "Shoulders", [5] = "Chest", [6] = "Waist", [7] = "Legs", [8] = "Feet", [9] = "Wrists", [10] = "Hands", [11] = "Ring", [12] = "Ring", [13] = "Trinket", [14] = "Trinket", [15] = "Back", [16] = "Main hand", [17] = "Off hand", [18] = "Ranged" }
local QCOL = { [0] = "9d9d9d", [1] = "ffffff", [2] = "1eff00", [3] = "0070dd", [4] = "a335ee", [5] = "ff8000" }
local STATN = { "Strength", "Agility", "Stamina", "Intellect", "Spirit" }
local POWER = { [0] = "Mana", [1] = "Rage", [2] = "Focus", [3] = "Energy" }
local function tintOf(r)
  local k = r.classKey or (r.class and r.class:upper()); local c = type(k) == "string" and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[k]
  if c then return { c.r or .6, c.g or .6, c.b or .7 } end
  return { .6, .6, .75 }
end
local function xpFrac(r) local m = num(r.xpMax); if m and m > 0 and num(r.xp) then return math.max(0, math.min(1, r.xp / m)) end end
local function goTo(guid) AV.sel = guid; AV.tries = nil; if ns.Shell and ns.Shell.Layout then ns.Shell.Layout() end end

-- one character's own page: who it is, the numbers, the professions with bars, and what it wears
function AV.Detail(guid, r)
  local me = guid == AV.me
  local rows = {}
  rows[#rows + 1] = { a = "< All characters", hot = true, click = function() goTo(nil) end, tip = { "Back", "Back to the list of your characters." } }
  local who = {}; for _, x in ipairs({ r.race, title(r.class or r.classKey), r.faction }) do if x and x ~= "" then who[#who + 1] = x end end
  if r.guild then who[#who + 1] = "<" .. r.guild .. ">" end
  rows[#rows + 1] = { card = true, gap = 4, icon = classIcon(r), tint = tintOf(r), c = classColor(r.classKey or (r.class and r.class:upper())), a = (r.name or "?") .. (me and " (you)" or ""), tag = "Level " .. tostring(r.level or "?"), b = table.concat(who, "  -  "), bc = "|cffa8adb8", bar = xpFrac(r),
    tip = { r.name or "?", "The bar is the progress to the next level." } }
  local function line(label, text, tip, col) if text and text ~= "" then rows[#rows + 1] = { a = label, b = tostring(text), bc = col, tip = tip or { label, tostring(text) } } end end
  -- the paperdoll, like the Me page: what it wears, its numbers and its body (what Bags and items wrote down)
  local rec = AzerothMentor5DB and AzerothMentor5DB.alts and AzerothMentor5DB.alts[guid]
  local worn = rec and rec.worn; local doll = get("doll") ~= false and type(worn) == "table" and next(worn) ~= nil and ns.Shell and ns.Shell.AltDoll
  local stats = {}
  local function stat(l, v) if v and v ~= 0 then stats[#stats + 1] = { l, tostring(v) } end end
  stat("Health", r.hp); stat(POWER[r.pwType or 0] or "Power", r.pw); for k, v in ipairs(r.stats or {}) do stat(STATN[k], v) end; stat("Armor", r.armor); stat("Item level", r.ilvl)
  local beside = false
  if doll then
    local links = {}; for sl, l in pairs(worn) do if type(l) == "string" then links[sl] = l end end
    beside = ns.Shell.win and (tonumber(ns.Shell.win.pwUsed) or 0) >= 570
    rows[#rows + 1] = { a = "", h = ns.Shell.AltDollH(beside and 600 or 400), gap = 4, embed = function(host, w)
      local fr, _, wait = ns.Shell.AltDoll(host, w, { links = links, classKey = r.classKey or rec.classKey, race = r.race, raceID = r.raceID, sex = r.sex, me = me, icon = classIcon(r), names = get("dollNames") ~= false, stats = stats })
      if wait and (AV.tries or 0) < 6 then AV.tries = (AV.tries or 0) + 1; ns.Sched.After(.7, function() if AV.sel == guid and ns.Shell.win and ns.Shell.win:IsShown() then ns.Shell.Layout() end end) end      -- item names arrive a moment later
      return fr
    end }
  end
  rows[#rows + 1] = { head = true, a = "Overview" }
  line("Zone", r.zone, { "Zone", "Where this character was when you last played it." })
  line("Hearthstone", r.bind, { "Hearthstone", "Where this character's Hearthstone is set." })
  do local m = num(r.xpMax); if m and m > 0 and num(r.xp) then line("Experience", ("%d / %d  (%d%%)"):format(r.xp, m, math.floor(r.xp / m * 100)), { "Experience", "Points into the current level." }) end end
  do local p = restedPct(r, me); if p and p > 0 then line("Rested", ("%s%d%% of a level"):format(me and "" or "~", p), { "Rested", me and "Your rested bar." or "Estimated: it grows while a character is logged out (faster in an inn)." }) end end
  line("Gold", money(r.money), { "Gold", "What this character carried when last seen." }, "|cffffd24d")
  if r.newMail or (r.mail and r.mail > 0) then line("Mail", r.newMail and "new mail" or (r.mail .. " letter" .. (r.mail == 1 and "" or "s")), nil, "|cffffcc66") end
  if r.bagTotal then line("Bag space", ("%d free of %d"):format(r.bagFree or 0, r.bagTotal), { "Bag space", "Free slots in the carried bags when last seen." }) end
  line("Last seen", me and "playing now" or ago(r.seen))
  -- stats
  local hasStats = (r.hp or r.armor or r.stats or r.ilvl) and not beside      -- a wide window has them beside the paperdoll
  if hasStats then
    rows[#rows + 1] = { head = true, a = "Stats" }
    if r.hp then line("Health", tostring(r.hp), nil, "|cff66ff66") end
    if r.pw and r.pw > 0 then line(POWER[r.pwType or 0] or "Power", tostring(r.pw), nil, "|cff66aaff") end
    if r.armor then line("Armor", tostring(r.armor)) end
    if r.ilvl and r.ilvl > 0 then line("Item level", tostring(r.ilvl), { "Item level", "The average level of what this character wears." }) end
    for k, v in ipairs(r.stats or {}) do if v then line(STATN[k], tostring(v)) end end
  end
  -- professions
  if r.profs and #r.profs > 0 then
    rows[#rows + 1] = { head = true, a = "Professions" }
    for _, x in ipairs(r.profs) do
      local key = tostring(x.n):upper():gsub(" ", "")
      local icon = ns.Professions and ns.Professions.Icon and ns.Professions.Icon(key) or nil
      local mx = (x.m and x.m > 0) and x.m or 300
      rows[#rows + 1] = { icon = icon, a = x.n, b = ("%d / %d"):format(x.r or 0, mx), bar = math.min(1, (x.r or 0) / mx), barc = { .55, .6, .95 }, tip = { x.n, ("Skill %d of %d."):format(x.r or 0, mx) } }
    end
  end
  if get("upg") ~= false and ns.Alts and ns.Alts.UpgradeMap then
    local ok, m = pcall(ns.Alts.UpgradeMap); local ul = ok and type(m) == "table" and m[guid]
    if ul and #ul > 0 then
      rows[#rows + 1] = { head = true, a = "Upgrades from other characters" }
      for _, u in ipairs(ul) do rows[#rows + 1] = { a = tostring(u.name), b = ("on %s  %s"):format(tostring(u.holder), tostring(u.text)), bc = "|cff66ff66", tip = { tostring(u.name), ("Carried by %s, not soulbound. %s."):format(tostring(u.holder), tostring(u.text)), "Move it by mail or the bank." } } end
    end
  end
  -- what it wears (recorded by Bags and items)
  -- which jobs this character's gear is judged for (specs): tick every spec you play, e.g. a Paladin that heals, tanks and does damage
  if rec and ns.Alts and ns.Alts.GOALS then
    rows[#rows + 1] = { head = true, a = "Upgrades for" }
    local roles = rec.roles or {}
    local auto = rec.autoGoal and ns.Alts.GOALS[rec.autoGoal]
    local none = true; for _ in pairs(roles) do none = false end
    for _, k in ipairs({ "DPS", "TANK", "HEAL" }) do
      local on = roles[k] == true
      rows[#rows + 1] = { a = ns.Alts.GOALS[k], b = on and "on" or "off", bc = on and "|cff66e666" or "|cff9a9aa6", hot = true,
        click = function() local rr = AzerothMentor5DB.alts[guid]; if not rr then return end rr.roles = rr.roles or {}; rr.roles[k] = (not rr.roles[k]) or nil; if next(rr.roles) == nil then rr.roles = nil end; goTo(guid) end,
        tip = { ns.Alts.GOALS[k], "Judge this character's upgrades for " .. ns.Alts.GOALS[k]:lower() .. " gear. Tick every spec you play: the tooltip says it is an upgrade when any of them gains.", "Click to switch on or off." } }
    end
    rows[#rows + 1] = { a = "Automatic", b = none and (auto and ("talents say " .. auto:lower()) or "class default") or "off", dim = not none,
      tip = { "Automatic", "With nothing ticked, upgrades follow the spec this character's talents say (Tank and Heal trees) or the class default. It is read when you play the character." } }
  end
  if not doll then
  rows[#rows + 1] = { head = true, a = "Wearing" }
  local any = false
  for slot = 1, 18 do
    local l = worn and worn[slot]
    if l then
      local info = ns.Api.ItemInfo(l)
      any = true
      rows[#rows + 1] = { icon = info and info.icon or nil, a = SLOT[slot] or ("Slot " .. slot), b = info and info.name or "loading...", bc = info and ("|cff" .. (QCOL[info.quality or 1] or "ffffff")) or nil, link = l, tip = {} }
    end
  end
  if not any then rows[#rows + 1] = { a = "Not recorded yet. Log in on this character with Bags and items on.", dim = true, tip = { "Wearing", "Mentor writes down what a character wears a few seconds after login, on a gear change and when bags change." } } end
  end
  return rows
end

function AV.Rows()
  if AV.sel then
    AV.Record()
    local r = store()[AV.sel]
    if type(r) == "table" and r.name then return AV.Detail(AV.sel, r) end
    AV.sel = nil
  end
  local rows = AV.Overview()
  -- the characters become cards: class colour, a level bar, a click opens that character's page
  local out, total, topL, nchar = {}, 0, 0, 0
  for guid, r in pairs(store()) do if type(r) == "table" and r.name then nchar = nchar + 1; total = total + (num(r.money) or 0); topL = math.max(topL, num(r.level) or 0) end end
  -- 5.0.764: a banner on top: how many characters, their gold together, the highest level, mail waiting and upgrades found
  do
    local mail, ups, mine = 0, 0, store()[AV.me]
    for _, r in pairs(store()) do if type(r) == "table" and r.name then if (num(r.mail) or 0) > 0 or r.mailNew then mail = mail + 1 end end end
    if ns.Alts and ns.Alts.UpgradeMap then local ok, m = pcall(ns.Alts.UpgradeMap); if ok and type(m) == "table" then for _, l in pairs(m) do ups = ups + (type(l) == "table" and #l or 0) end end end
    local cc = mine and tintOf(mine) or nil
    out[#out + 1] = { hero = true, h = 100, icon = mine and classIcon(mine) or "Interface\\Icons\\INV_Misc_GroupLooking", tint = type(cc) == "table" and cc or nil,
      a = nchar .. (nchar == 1 and " character" or " characters"), b = "Click a character for its gear, professions and bags.",
      chips = { { "Gold", money(total) or "0s", { 1, .82, .3 }, { "Gold", "What all your characters carry together, as last seen." } }, { "Top level", tostring(topL), { .45, .72, 1 } },
        { "Mail", mail > 0 and (mail .. " waiting") or "none", mail > 0 and { 1, .6, .25 } or { .5, .5, .5 }, { "Mail", "Characters with mail waiting, as last seen at a mailbox." } },
        { "Upgrades", tostring(ups), ups > 0 and { .38, .85, .42 } or { .5, .5, .5 }, { "Upgrades", "Items one character holds that another could wear." } } } }
  end
  local chars, rest, seenHead = {}, {}, false
  local cards = {}
  for guid, r in pairs(store()) do if type(r) == "table" and r.name then cards[#cards + 1] = { guid = guid, r = r } end end
  if get("upg") ~= false and ns.Alts and ns.Alts.UpgradeMap then
    local ok, m = pcall(ns.Alts.UpgradeMap)
    if ok and type(m) == "table" then for _, c in ipairs(cards) do AV.upgOf[c.r] = m[c.guid] end end
  end
  table.sort(cards, function(a, b) local am, bm = a.guid == AV.me, b.guid == AV.me; if am ~= bm then return am end if (a.r.level or 0) ~= (b.r.level or 0) then return (a.r.level or 0) > (b.r.level or 0) end return tostring(a.r.name) < tostring(b.r.name) end)
  for _, e in ipairs(cards) do
    local r, me = e.r, e.guid == AV.me
    local bits = {}
    for _, ln in ipairs(LINES) do
      local ok, t = pcall(ln[3], r, me)
      if ok and t and get(ln[1]) ~= false and not (ln[1] == "seen" and me) and ln[1] ~= "xp" then bits[#bits + 1] = t end
    end
    local tip = { (r.name or "?") .. "  level " .. tostring(r.level or "?") .. " " .. title(r.class or r.classKey) }
    for _, ln in ipairs(LINES) do local ok, t = pcall(ln[3], r, me); if ok and t then tip[#tip + 1] = ln[2] .. ": " .. t end end
    do local ul = AV.upgOf[r]; if ul and #ul > 0 then tip[#tip + 1] = " "; for _, u in ipairs(ul) do tip[#tip + 1] = ("%s - on %s: %s"):format(tostring(u.name), tostring(u.holder), tostring(u.text)) end end end
    tip[#tip + 1] = " "; tip[#tip + 1] = "Click to open this character's page."
    out[#out + 1] = { card = true, gap = 3, icon = classIcon(r), tint = tintOf(r), c = classColor(r.classKey or (r.class and r.class:upper())), a = (r.name or "?") .. (me and " (you)" or ""),
      tag = (me and "playing now  " or "") .. "Level " .. tostring(r.level or "?"), b = table.concat(bits, "   -   "), bc = "|cffa8adb8", bar = xpFrac(r), tip = tip, click = function() goTo(e.guid) end }
  end
  -- then the block of cross-character lines the overview already builds (everything before its own "Characters" heading)
  local keep = {}
  for _, rw in ipairs(rows) do
    if rw.head and rw.a == "Characters" then break end
    keep[#keep + 1] = rw
  end
  if #cards == 0 then return rows end
  for _, rw in ipairs(keep) do out[#out + 1] = rw end
  return out
end
ns.PageRows = ns.PageRows or {}
ns.PageRows.altview = AV.Rows

function AV.Report()
  local out = {}
  for _, r in ipairs(AV.Rows()) do out[#out + 1] = (r.a or "") .. "  " .. (r.b or "") end
  return table.concat(out, "\n")
end
function AV.Open() ns.Shell.OpenModule("altview") end
function AV.Preview()
  ns.Preview.Show("altview", "Alts overview preview", function(p)
    p:Box(0, 0, 420, 70, .09, .09, .12, .96)
    local y = 6
    for _, ln in ipairs({
      { "|cffc79c6eDemo Warrior (you)  32|r", "Wetlands  -  rested 60%  -  12g 40s  -  Mining 190" },
      { "|cff69ccf0Demo Mage  18|r", "Elwynn Forest  -  rested ~85%  -  3g  -  Tailoring 120  -  2 days ago" },
      { "|cffffffffDemo Priest  9|r", "Stormwind  -  1g 5s  -  mail 3  -  5 h ago" } }) do
      p:Text(8, y, ln[1], 1, 1, 1, 190); p:Text(150, y, ln[2], .75, .8, .9, 262); y = y + 20
    end
  end)
end

local active = false
local function mailSeen() ns.Ev.Coalesce("altvmail", 1, AV.MailSeen) end
function AV.Apply()
  local want = ns.Modules.IsOn("altview")
  if want and not active then
    active = true
    ns.Ev.On("PLAYER_LEVEL_UP", "altview", function() ns.Ev.Coalesce("altvrec", 3, AV.Record) end)
    ns.Ev.On("PLAYER_LOGOUT", "altview", AV.Record)
    for _, e in ipairs({ "PLAYER_MONEY", "PLAYER_XP_UPDATE", "PLAYER_EQUIPMENT_CHANGED", "ZONE_CHANGED_NEW_AREA" }) do ns.Ev.On(e, "altview", function() ns.Ev.Coalesce("altvrec", 30, AV.Record) end) end      -- so the last good record is a fresh one
    ns.Ev.On("MAIL_INBOX_UPDATE", "altview", mailSeen)
    ns.Ev.On("CHAT_MSG_SKILL", "altview", function() ns.Ev.Coalesce("altvrec", 5, AV.Record) end)
  elseif not want and active then
    active = false
    for _, e in ipairs({ "PLAYER_LEVEL_UP", "PLAYER_LOGOUT", "MAIL_INBOX_UPDATE", "CHAT_MSG_SKILL", "PLAYER_MONEY", "PLAYER_XP_UPDATE", "PLAYER_EQUIPMENT_CHANGED", "ZONE_CHANGED_NEW_AREA" }) do ns.Ev.Off(e, "altview") end
  end
end
function AV.OnLogin() AV.Apply(); ns.Sched.After(8, AV.Record) end

local specs = {}
for _, ln in ipairs(LINES) do
  specs[#specs + 1] = { key = ln[1], default = true, kind = "check", label = ln[2], tip = "Show the " .. ln[2]:lower() .. " on each character's row. The tooltip on a row always lists everything." }
end
specs[#specs + 1] = { key = "doll", default = true, kind = "check", label = "Paperdoll", tip = "On a character's own page: what it wears around its body, like the Me page. Off: a plain list.", tab = "Character" }
specs[#specs + 1] = { key = "body", default = 75, kind = "slider", min = 50, max = 120, step = 5, label = "Body size", tip = "How big the body stands between the item slots, in percent of the room. Smaller if the head or feet are cut off.", tab = "Character" }
specs[#specs + 1] = { key = "dollNames", default = true, kind = "check", label = "Names", tip = "The item's name beside each slot of the paperdoll.", tab = "Character" }
S.Define("altview", specs)
-- 5.0.704 Thanks: the players behind the ideas and the donations. NAMES ships with the addon; in Dev mode Add puts a name in your saved list, which goes into NAMES with the next release.
-- It only says thanks: it never asks for anything (the game's addon rules do not allow asking for donations in the game).
local TH = { NAMES = { { "idea", "Zai", "Route by price, Legacy points in the Planner" } } }
ns.Thanks = TH
local KINDS = { { "idea", "Ideas" }, { "gift", "Donations" } }
local tw, addw
local function mineT() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local t = AzerothMentor5DB.m.thanks or {}; AzerothMentor5DB.m.thanks = t; return t end
function TH.List(kind)
  local out, seen = {}, {}
  local function put(e, i) if e[1] == kind and not seen[tostring(e[2]):lower() .. tostring(e[3])] then seen[tostring(e[2]):lower() .. tostring(e[3])] = true; out[#out + 1] = { name = e[2], what = e[3] or "", i = i } end end
  for _, e in ipairs(TH.NAMES) do put(e) end
  if ns.DevMode() then for i, e in ipairs(mineT()) do put(e, i) end end
  return out
end
function TH.Add(kind, name, what)
  name = tostring(name or ""):gsub("|", ""):match("^%s*(.-)%s*$"); if name == "" then return false end
  local t = mineT(); t[#t + 1] = { kind == "gift" and "gift" or "idea", name:sub(1, 40), (tostring(what or ""):gsub("|", ""):sub(1, 80)) }; TH.Fill(); return true
end
function TH.Fill()
  if not (tw and tw:IsShown()) then return end
  local dev, rows = ns.DevMode(), {}
  for _, k in ipairs(KINDS) do
    local l = TH.List(k[1])
    if #l > 0 or dev then
      rows[#rows + 1] = { head = true, a = k[2], b = tostring(#l) }
      for _, e in ipairs(l) do rows[#rows + 1] = { a = "|cffffd24d" .. e.name .. "|r", b = e.what, tip = { e.name, e.what ~= "" and e.what or (k[1] == "gift" and "Thank you for the support." or "Thank you for the idea."), e.i and "Yours, not in a release yet. Right-click to remove." or nil },
        rclick = e.i and function() table.remove(mineT(), e.i); TH.Fill() end or nil } end
      if #l == 0 then rows[#rows + 1] = { a = "|cffa0a0a0No names yet|r" } end
    end
  end
  for _, b in ipairs(tw.footBtns or {}) do b:SetShown(dev) end
  tw:Set(rows, 0)
end
function TH.AddOpen()
  if not addw then
    addw = ns.Window.New({ key = "thanksadd", title = "Add name", w = 300, h = 210 }); addw.kind, addw.name2, addw.what = "idea", "", ""
    addw.v = ns.View.New(addw.body, 276)
    function addw:Draw()
      local v = self.v:Begin(276)
      v:Choice("For", self.kind, { { "idea", "Idea" }, { "gift", "Donation" } }, function(x) self.kind = x; self:Draw() end, "What to thank them for.")
      v:Input("Player", self.name2, function(t) self.name2 = t end, "The player's name.")
      v:Input("For what", self.what, function(t) self.what = t end, "A few words. Can be empty.")
      v:Button("Add", function() if TH.Add(self.kind, self.name2, self.what) then self.name2, self.what = "", ""; self:Draw() end end, "Puts the name on the Thanks page.")
      v:End()
    end
  end
  addw:Show(); addw:Raise(); addw:Draw()
end
function TH.Report()
  local L = { "Thanks list:" }; for _, k in ipairs(KINDS) do for _, e in ipairs(TH.List(k[1])) do L[#L + 1] = ("%s | %s | %s%s"):format(k[1], e.name, e.what, e.i and " | new" or "") end end
  return table.concat(L, "\n")
end
function TH.Open()
  if not tw then
    tw = ns.LineWin.New({ key = "thanks", title = "Thanks", w = 420, rows = 10, grow = 3, rh = 20, aw = 120, compact = true, empty = "", foot = { { "Add", function() TH.AddOpen() end }, { "Copy", function() ns.TestWin.Copy(TH.Report()) end } } }); TH.win = tw
  end
  tw:Show(); tw:Raise(); TH.Fill()
end
function TH.Preview() TH.Open() end
ns.Mark("Extras/AltsView")

-- Gold ledger: a character's life in numbers (gold earned and where it came from, kills, quests, deaths, dungeons, PvP, professions), read from the game's own statistics (the same
-- counters as the Statistics tab of the achievement window) for you and for a player you target. Idea, statistic ids and the careful reading of the coin text come from the
-- Forever IRS addon (MIT licence, Forever IRS contributors); see LedgerData.LICENSE.txt. The window is Mentor's own.
-- Yours is read at once; another player's with the game's compare request (they must be near you, one request per 5 seconds, no automatic retry).
-- Saved per character (up to 20 looks), with "since last time" in green. Read-only: nothing here changes play. Nothing runs until you open it, apart from one saved look at login.
local ns = AzerothMentorNS_Guard or AzerothMentor5NS
local Lg = {}
ns.Ledger = Lg
local A = ns.Api
local D                  -- ns.LedgerData
local KEEP = 20
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.ledger2; if not d then d = { chars = {}, sort = "peak" }; AzerothMentor5DB.m.ledger2 = d end return d end
local function now() return _G.time and _G.time() or 0 end
local function clock() return _G.GetTime and _G.GetTime() or 0 end
local function say(m) if ns.Say then ns.Say("Gold ledger: " .. m) end end

-- ---------- reading values (from Forever IRS) ----------
local function secret(v) return A.IsSecret(v) end
local function number(v)
  if secret(v) then return nil end
  local n = tonumber(v)
  if n and n == n and n >= 0 and n <= 9007199254740991 then return n end
end
local function integerText(text)
  text = text:gsub("\194\160", " "):gsub("\226\128\175", " "):match("^%s*(.-)%s*$")
  if text:match("^%d+$") then return number(text) end
  local first, sep, rest = text:match("^(%d%d?%d?)([,. ])(.*)$")
  if not first then return nil end
  local digits = first
  while true do
    local g = rest:sub(1, 3)
    if not g:match("^%d%d%d$") then return nil end
    digits = digits .. g
    if #rest == 3 then return number(digits) end
    if rest:sub(4, 4) ~= sep then return nil end
    rest = rest:sub(5)
  end
end
local function parseMoney(raw)
  local n = number(raw)
  if n then return n % 1 == 0 and n or nil end
  if type(raw) ~= "string" or secret(raw) or #raw > 400 then return nil end
  local text = raw:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
  local units = { gold = { "g", 10000 }, silver = { "s", 100 }, copper = { "c", 1 } }
  local function token(icon, atlas)
    local name = icon:lower():gsub("\\", "/")
    local metal
    if atlas then metal = name:match("^:?coin%-(%a+):") else metal = name:match("^interface/moneyframe/ui%-(%a+)icon:") end
    return units[metal] and ("\001" .. units[metal][1] .. "\002") or "?"
  end
  text = text:gsub("|T(.-)|t", function(i) return token(i, false) end):gsub("|A(.-)|a", function(i) return token(i, true) end)
  local values = { g = 10000, s = 100, c = 1 }
  local total, last, pos, count = 0, 10001, 1, 0
  while true do
    local first, finish, unit = text:find("\001([gsc])\002", pos)
    if not first then break end
    local amount = integerText(text:sub(pos, first - 1)); local mult = values[unit]
    if amount == nil or mult >= last or (unit ~= "g" and amount > 99) then return nil end
    total = total + amount * mult; last = mult; pos = finish + 1; count = count + 1
  end
  if count > 0 and text:sub(pos):match("^%s*$") then return number(total) end
end
-- one stored value: a number (copper for money) or a plain display text
local function entry(raw, money)
  if secret(raw) then return nil end
  local n
  if money then n = parseMoney(raw)
  else
    n = number(raw); if n and n % 1 ~= 0 then n = nil end
    if not n and type(raw) == "string" then n = integerText(raw) end
  end
  if n ~= nil then return n end
  if type(raw) ~= "string" or #raw > 400 or not raw:find("%d") then return nil end
  return (raw:gsub("|", "||"):gsub("%c", " "))
end
local function group(n)
  return (tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end
local function coins(n, plain)
  n = math.floor(n)
  local g, s, c = math.floor(n / 10000), math.floor(n / 100) % 100, n % 100
  if plain then return group(g) .. "g " .. s .. "s " .. c .. "c" end
  if g == 0 then return (s > 0 and ("|cffcbd5e1%d|rs "):format(s) or "") .. ("|cffcb9977%d|rc"):format(c) end      -- no "0g" in front of silver
  return ("|cffffd17a%s|rg |cffcbd5e1%d|rs |cffcb9977%d|rc"):format(group(g), s, c)
end
local function shown(key, v)
  if type(v) ~= "number" then return tostring(v) end
  local f = D.byKey[key]
  return f and f.kind == "money" and coins(v) or group(v)
end

-- ---------- reading the game ----------
local function validId(id)
  if _G.C_AchievementInfo and type(_G.C_AchievementInfo.IsValidAchievement) == "function" then
    local ok, yes = pcall(_G.C_AchievementInfo.IsValidAchievement, id); return ok and yes
  end
  return true
end
local function read(own)
  local getter = own and _G.GetStatistic or _G.GetComparisonStatistic
  local vals, n = {}, 0
  if type(getter) ~= "function" then return vals, 0 end
  for _, f in ipairs(D.fields) do
    if not (f.ownOnly and not own) and validId(f.id) then
      local ok, raw, skip = pcall(getter, f.id)
      if ok and not skip and not secret(raw) then
        local e
        if f.kind == "text" then if type(raw) == "string" and raw ~= "" and raw ~= "--" and raw ~= "-" and #raw <= 200 then e = (raw:gsub("|", "||"):gsub("%c", " ")) end
        else e = entry(raw, f.kind == "money") end
        if e ~= nil then vals[f.key] = e; n = n + 1 end
      end
    end
  end
  return vals, n
end
function Lg.Available() return type(_G.GetStatistic) == "function" end

-- ---------- saved characters ----------
local function classTok(u) local _, c = A.Safe(_G.UnitClass, u); return A.Str(c) end
local function subject(u)
  if not (A.Safe(_G.UnitExists, u) and A.Safe(_G.UnitIsPlayer, u)) then return nil end
  local guid = A.Str(A.Safe(_G.UnitGUID, u)); if not guid then return nil end
  local first, second = A.Safe(_G.UnitFullName, u)
  local name = type(_G.GetUnitName) == "function" and A.Str(A.Safe(_G.GetUnitName, u, true)) or nil
  if not name or name == "" then name = A.Str(first) end
  return { guid = guid, name = name or "Unknown", class = classTok(u), level = tonumber(A.Safe(_G.UnitLevel, u)) }
end
local function save(subj, vals, money)
  local d = db(); local c = d.chars[subj.guid]
  if not c then c = { snaps = {} }; d.chars[subj.guid] = c end
  c.name, c.class, c.level, c.seen = subj.name, subj.class or c.class, subj.level or c.level, now()
  if c.vals and next(vals) then
    if not c.valsAt or now() - c.valsAt > 300 then c.prev, c.prevAt = c.vals, c.valsAt end   -- "since last time" compares with the look before this visit
  end
  if next(vals) then c.vals, c.valsAt = vals, now() end
  c.peak, c.total = (vals.peakGold or c.peak), (vals.acquired or c.total)
  local s = { t = now(), money = money, total = c.total, peak = c.peak }
  local last = c.snaps[#c.snaps]
  if last and last.money == s.money and last.total == s.total and now() - (last.t or 0) < 300 then last.t = s.t else c.snaps[#c.snaps + 1] = s end
  while #c.snaps > KEEP do table.remove(c.snaps, 1) end
  return c
end
function Lg.SnapSelf(withStats)
  if not D then D = ns.LedgerData end
  local s = subject("player"); if not s then return nil end
  local vals = {}
  if withStats and Lg.Available() then vals = read(true) end
  return save(s, vals, tonumber(A.Safe(_G.GetMoney)) or 0), s.guid
end

-- ---------- asking about another player (the same careful steps as Forever IRS) ----------
local pending, nextRequest, externalUntil, owns, internal, hooked = nil, 0, 0, false, false, false
local function release()
  if owns then owns = false; if type(_G.ClearAchievementComparisonUnit) == "function" then internal = true; pcall(_G.ClearAchievementComparisonUnit); internal = false end end
end
local function cancel(msg, rel)
  pending = nil
  if rel ~= false then release() end
  if msg then say(msg) end
  Lg.Paint()
end
local function installHooks()
  if hooked or type(_G.hooksecurefunc) ~= "function" or type(_G.SetAchievementComparisonUnit) ~= "function" or type(_G.ClearAchievementComparisonUnit) ~= "function" then return end
  local function displaced()
    if internal then return end
    owns = false; externalUntil = clock() + 5
    if pending then cancel("another addon changed the compare request. Try again.", false) end
  end
  hooked = pcall(_G.hooksecurefunc, "SetAchievementComparisonUnit", displaced) and pcall(_G.hooksecurefunc, "ClearAchievementComparisonUnit", displaced)
end
-- Blizzard's own comparison window listens for the answer even while hidden; it is told to listen only while it is shown, or an unrelated inspect confuses it
local function guard()
  local cmp = _G.AchievementFrameComparison
  if not cmp or Lg.guarded == cmp then return end
  local function sync(s) if s:IsVisible() then s:RegisterEvent("INSPECT_ACHIEVEMENT_READY") else s:UnregisterEvent("INSPECT_ACHIEVEMENT_READY") end end
  cmp:HookScript("OnShow", sync); cmp:HookScript("OnHide", sync); Lg.guarded = cmp; sync(cmp)
end
local function startAsk()
  local p = pending; if not p then return end
  if A.Str(A.Safe(_G.UnitGUID, p.unit)) ~= p.guid then cancel("the target changed. Press Target again."); return end
  if A.InCombat and A.InCombat() then cancel("leave combat, then press Target."); return end
  if type(_G.SetAchievementComparisonUnit) ~= "function" or type(_G.GetComparisonStatistic) ~= "function" or not hooked then cancel("this game cannot read another player's statistics."); return end
  if type(_G.CanInspect) ~= "function" or not A.Safe(_G.CanInspect, p.unit, false) then cancel("that player is not inspectable right now. Move closer."); return end
  if _G.AchievementFrame and _G.AchievementFrame:IsShown() and _G.AchievementFrame.isComparison then cancel("close the achievement comparison window first."); return end
  local readyAt = math.max(nextRequest, externalUntil)
  if readyAt > clock() then p.queuedUntil = readyAt; Lg.Status("Waiting " .. math.max(0, math.ceil(readyAt - clock())) .. "s before asking..."); return end
  p.queuedUntil = nil; p.deadline = clock() + 15; nextRequest = clock() + 5
  owns, internal = true, true
  local ok, res = pcall(_G.SetAchievementComparisonUnit, p.unit)
  internal = false
  if not ok or res == false then cancel("the request was refused. Try again when they are nearby."); return end
  Lg.Status("Asking " .. p.subject.name .. "...")
  ns.Sched.After(16, function() if pending and pending.guid == p.guid and pending.deadline and clock() >= pending.deadline then cancel("no answer after 15s. Move closer and press Target again; nothing is retried by itself.") end end)
end
function Lg.AskTarget(unit)
  if not Lg.Available() then say("this game has no statistics to read."); return end
  if not D then D = ns.LedgerData end
  unit = unit or "target"
  local s = subject(unit)
  if not s then say("target another player first."); return end
  if A.Safe(_G.UnitIsUnit, unit, "player") then Lg.view = nil; Lg.Paint(); return end
  if A.InCombat and A.InCombat() then say("not in combat."); return end
  installHooks(); guard()
  ns.Ev.Off("INSPECT_ACHIEVEMENT_READY", "ledger")
  ns.Ev.On("INSPECT_ACHIEVEMENT_READY", "ledger", function(_, guid)
    local p = pending
    if not p or p.queuedUntil or p.guid ~= guid then return end
    if clock() > p.deadline then cancel("the answer came too late. Press Target again."); return end
    if A.InCombat and A.InCombat() then cancel("combat interrupted the request."); return end
    local vals, n = read(false)
    pending = nil; release()
    if n > 0 then save(p.subject, vals, nil); Lg.view = p.guid; Lg.status = nil; say("got " .. p.subject.name .. "'s numbers."); Lg.Paint(); if Lg.UpdateSummary then pcall(Lg.UpdateSummary) end
    else Lg.Status("The game sent no statistics. Press Target again."); end
  end)
  pending = { guid = s.guid, unit = unit, subject = s }
  Lg.view = s.guid
  startAsk()
  ns.Sched.After(5.2, function() if pending and pending.queuedUntil then startAsk() end end)
end

-- ---------- pages ----------
local win
local function ago(t) local d = now() - (t or 0); if d < 90 then return "just now" elseif d < 5400 then return ("%d min ago"):format(d / 60) elseif d < 129600 then return ("%d h ago"):format(d / 3600) end return ("%d days ago"):format(d / 86400) end
local function icon(c) return c and ("Interface\\Icons\\ClassIcon_" .. c:sub(1, 1):upper() .. c:sub(2):lower()) or nil end
local SORTS = { peak = "Peak", total = "Total", level = "Level", name = "Name", seen = "Seen" }
local SORTORDER = { "peak", "total", "level", "name", "seen" }
local TABS = { { "sum", "Summary", "Interface\\Icons\\INV_Misc_Note_06" }, { "details", "Details", "Interface\\Icons\\INV_Misc_Map_01" }, { "pvp", "PvP", "Interface\\Icons\\INV_BannerPVP_01" },
  { "skills", "Skills", "Interface\\Icons\\INV_Misc_Gear_01" }, { "dung", "Dungeons", "Interface\\Icons\\INV_Misc_Key_03" }, { "cmp", "Compare", "Interface\\Icons\\Ability_DualWield" }, { "saved", "Saved", "Interface\\Icons\\INV_Misc_Note_01" }, { "opts", "Options", "Interface\\Icons\\INV_Gizmo_01" } }
local PAGES = {
  wealth = { { "Gold", { "peakGold", "acquired", "looted", "questGold", "vendors", "auctions", "travel" } } },
  combat = { { "Kills and deaths", { "kills", "critters", "killingBlows", "deaths", "falling", "dungeonDeaths", "raidDeaths", "hogger" } },
    { "Records", { "damage", "healing", "bigHit", "bigHitTaken", "bigHeal" } } },
  adv = { { "Adventure", { "quests", "questsAbandoned", "questsPerDay", "dungeons", "raids10", "raids20", "raids40", "flights", "hearth", "summons", "factions", "camped" } },
    { "Consumed and collected", { "food", "drinks", "healthPotions", "bandages", "epics", "mounts" } },
    { "Social", { "hugs", "waves", "cheers", "lols", "facepalms" } } },
  pvp = { { "Player vs player", { "honorKills", "worldHonorKills", "bgHonorKills", "worldKillingBlows", "bgKillingBlows", "duelsWon", "duelsLost", "pvpDeaths", "factionDeaths", "bgPlayed", "bgWon" } },
    { "Warsong Gulch", { "wsgBattles", "wsgWins", "wsgFlags", "wsgReturns", "wsgHonor", "wsgBlows", "wsgDeaths" } },
    { "Arathi Basin", { "abBattles", "abWins", "abAssaulted", "abDefended", "abHonor", "abBlows", "abDeaths" } },
    { "Alterac Valley", { "avBattles", "avWins", "avTowersTaken", "avTowersHeld", "avHonor", "avBlows", "avDeaths" } },
    { "Darkspear Islands", { "dsBattles", "dsWins", "dsAssaulted", "dsDefended", "dsFlags", "dsHonor", "dsBlows", "dsDeaths" } },
    { "Records (yours only)", { "continentHonor", "continentBlows", "bgHonorMost", "bgBlowsMost", "bgPlayedMost", "bgWonMost" } } },
  skills = { { "Professions", { "professionsLearned", "professionsMaxed", "secondaryMaxed", "weaponsMaxed" } },
    { "Skill levels", { "alchemy", "blacksmithing", "enchanting", "engineering", "herbalism", "leatherworking", "mining", "skinning", "tailoring", "firstAid", "cooking", "fishing" } },
    { "Recipes known", { "alchemyRecipes", "blacksmithingPlans", "enchantingFormulae", "engineeringSchematics", "leatherworkingPatterns", "tailoringPatterns", "smeltingRecipes", "cookingRecipes", "firstAidManuals" } },
    { "Gathering and more", { "fishCaught", "allCaught", "cookingDailies", "fishingDailies", "disenchanted", "disenchantMats" } } },
}
local function viewed()
  local d = db(); local g = Lg.view or Lg.myGuid
  if not g then local s = subject("player"); g = s and s.guid; Lg.myGuid = g end
  return g, g and d.chars[g]
end
local function delta(c, key, v)
  local pv = c.prev and c.prev[key]
  if type(v) == "number" and type(pv) == "number" and v > pv then
    local f = D.byKey[key]; return "  |cff55ee55+" .. (f and f.kind == "money" and coins(v - pv) or group(v - pv)) .. "|r"
  end
  return ""
end
local function head(c, mine)
  local carried = mine and (tonumber(A.Safe(_G.GetMoney)) or 0) or (c.snaps[#c.snaps] and c.snaps[#c.snaps].money)
  return { a = ("%s%s%s"):format(c.name or "?", c.level and ("  L" .. c.level) or "", mine and " (you)" or ""), head = true, icon = icon(c.class) }, carried
end
local function pageStats(tab)
  local out = {}
  local g, c = viewed()
  if not c then out[#out + 1] = { a = "Nothing saved yet.", head = true }; return out end
  local mine = (g == Lg.myGuid)
  if mine and (not Lg.lastRead or now() - Lg.lastRead > 20) then Lg.lastRead = now(); Lg.SnapSelf(true); c = db().chars[g] end
  local h, carried = head(c, mine); out[#out + 1] = h
  if tab == "wealth" and carried then out[#out + 1] = { a = "Carried now", b = coins(carried), tip = { "Carried now", mine and "The gold in your bags right now." or "What they carried when you last saw them (the game only shares it for you)." } } end
  local any = false
  for _, sec in ipairs(PAGES[tab]) do
    local rows = {}
    for _, key in ipairs(sec[2]) do
      local v = c.vals and c.vals[key]
      local f = D.byKey[key]
      if v ~= nil and f then rows[#rows + 1] = { a = f.label, b = shown(key, v) .. delta(c, key, v), tip = { f.label, f.ownOnly and "The game only shares this one for your own character." or "From the game's own statistics." .. (c.prev and c.prev[key] and v ~= c.prev[key] and "  Green: change since your last look." or "") } } end
    end
    if #rows > 0 then any = true; out[#out + 1] = { a = sec[1], head = true }; for _, r in ipairs(rows) do out[#out + 1] = r end end
  end
  if not any then out[#out + 1] = { a = mine and "The game gave no statistics yet. Try again in a moment." or "No statistics saved for them. Press Target while they are near.", head = false } end
  return out
end

local DEFAULTPICK = { "peakGold", "acquired", "kills", "deaths", "quests", "honorKills", "dungeons" }
local function picks()
  local d = db()
  if not d.pick then d.pick = {}; for _, k in ipairs(DEFAULTPICK) do d.pick[k] = true end end
  return d.pick
end
local function pickedFields()
  local p, out = picks(), {}
  for _, f in ipairs(D.fields) do if p[f.key] then out[#out + 1] = f end end
  return out
end
local function pageOpts()
  local out = {}
  local d = db()
  local function onoff(v) return v and "|cff55ee55On|r" or "|cff9a9da8Off|r" end
  out[#out + 1] = { a = "When you inspect a player", head = true }
  out[#out + 1] = { a = "Open this window", b = onoff(d.auto), tip = { "Open this window", "Opens the Gold ledger by itself when you inspect a player and asks for their numbers. Click to switch." }, click = function() d.auto = not d.auto; Lg.Paint() end }
  out[#out + 1] = { a = "Summary beside Inspect", b = onoff(d.sum), tip = { "Summary beside Inspect", "A small card next to the Inspect window with your chosen numbers. Click it to open the full window. Click here to switch." }, click = function() d.sum = not d.sum; if Lg.UpdateSummary then pcall(Lg.UpdateSummary) end; Lg.Paint() end }
  out[#out + 1] = { a = "Numbers in player tooltip", b = onoff(d.tip), tip = { "Numbers in player tooltip", "Adds your chosen numbers to a player's tooltip once you have looked at them. Click to switch." }, click = function() d.tip = not d.tip; Lg.Paint() end }
  out[#out + 1] = { a = "Choose what to show (summary and tooltip)", head = true }
  local p = picks()
  for _, tab in ipairs({ "wealth", "combat", "adv", "pvp", "skills" }) do
    for _, sec in ipairs(PAGES[tab]) do
      for _, key in ipairs(sec[2]) do
        local f = D.byKey[key]
        if f then out[#out + 1] = { a = f.label, b = p[key] and "|cff55ee55Shown|r" or "|cff555555-|r", sel = p[key], tip = { f.label, sec[1] .. ". Click to " .. (p[key] and "hide" or "show") .. " it in the summary and the tooltip." }, click = function() p[key] = (not p[key]) or nil; Lg.Paint(); if Lg.UpdateSummary then pcall(Lg.UpdateSummary) end end } end
      end
    end
  end
  return out
end

-- ---------- Overview (the Summary tab): Mentor's own page: a gold card with where the gold came from, and small cards for the rest ----------
local ov, ovB
local EMPTY = "Nothing saved yet. Open this window on each character, or target another player and press Target."
local function ovReset() for _, q in pairs(ov.gp or {}) do q.n = 0; for _, t in ipairs(q) do t:Hide() end end ov.nt = 0; ov.maxY = 0; for _, p in pairs(ov.fs) do p.n = 0; for _, x in ipairs(p) do x:Hide() end end for _, x in ipairs(ov.tx) do x:Hide() end end
local function ovF(font, x, y, w, just, r, g, b)      -- one pool of text lines per font, so a reused line never changes its font
  local p = ov.fs[font]; if not p then p = { n = 0 }; ov.fs[font] = p end
  p.n = p.n + 1
  local f = p[p.n]
  if not f then f = ov:CreateFontString(nil, "OVERLAY", font); p[p.n] = f end
  f:ClearAllPoints(); f:SetPoint("TOPLEFT", ov, "TOPLEFT", x, -(y - (ov.dy or 0))); f:SetWidth(w); f:SetJustifyH(just or "LEFT"); f:SetWordWrap(false)
  f:SetTextColor(r or 1, g or 1, b or 1); f:Show(); return f
end
local function ovT(x, y, w, h, r, g, b, a, tex)
  ov.nt = ov.nt + 1
  local t = ov.tx[ov.nt]; if not t then t = ov:CreateTexture(nil, "ARTWORK"); ov.tx[ov.nt] = t end
  t:ClearAllPoints(); t:SetPoint("TOPLEFT", ov, "TOPLEFT", x, -(y - (ov.dy or 0))); t:SetSize(w, h)
  if tex then t:SetTexture(tex); t:SetTexCoord(.08, .92, .08, .92); t:SetVertexColor(1, 1, 1, 1) else t:SetTexCoord(0, 1, 0, 1); t:SetColorTexture(r or 1, g or 1, b or 1, a or 1) end
  t:Show(); return t
end
local function vtext(c, key)
  local v = c.vals and c.vals[key]
  if v == nil then return "|cff555555-|r" end
  return shown(key, v) .. delta(c, key, v)
end
local function sumKeys(c, keys)
  local t, any = 0, false
  for _, k in ipairs(keys) do local v = c.vals and c.vals[k]; if type(v) == "number" then t = t + v; any = true end end
  return any and t or nil
end
local PROFS = { "alchemy", "blacksmithing", "enchanting", "engineering", "herbalism", "leatherworking", "mining", "skinning", "tailoring", "firstAid", "cooking", "fishing" }
local GRAY = { .62, .64, .7 }
local function ovR(x, y, w, h, r, g, b, a)      -- a rounded card (Mentor's own corner shape); a plain rectangle if the shape is not available
  ov.nr = (ov.nr or 0) + 1
  local t = ov.rt[ov.nr]
  if not t then
    local ok, rt = pcall(ns.Window.RTex, ov, "BACKGROUND", 0, "card", { always = 6 })
    t = ok and rt or ov:CreateTexture(nil, "BACKGROUND"); ov.rt[ov.nr] = t
  end
  ov.maxY = math.max(ov.maxY or 0, y + h)      -- how far down the cards reach: the window is cut to this (no big empty strip under them)
  t:ClearAllPoints(); t:SetPoint("TOPLEFT", ov, "TOPLEFT", x, -(y - (ov.dy or 0))); t:SetSize(w, h); t:SetColorTexture(r, g, b, a or 1); t:Show(); return t
end
-- 5.0.827 the looks: fading washes and bars, small rounded tiles, a picture on every row. Pools again: kind "wash" lies on the card, "fill" on the bars, "chip" is a rounded tile
local IC = "Interface\\Icons\\"
local KIC = { kills = "Ability_Creature_Cursed_02", killingBlows = "Ability_Rogue_Ambush", deaths = "INV_Misc_Bone_HumanSkull_01", quests = "INV_Misc_Note_01", honorKills = "INV_BannerPVP_02", ratio = "Ability_DualWield",
  damage = "Ability_Warrior_BattleShout", healing = "Spell_Holy_FlashHeal", bigHit = "Ability_Warrior_DecisiveStrike", bigHitTaken = "Ability_Defend", bigHeal = "Spell_Holy_GreaterHeal",
  dungeons = "INV_Misc_Key_03", raids = "INV_Misc_Head_Dragon_01", flights = "Ability_Mount_WhiteTiger", hearth = "INV_Misc_Rune_01", summons = "Spell_Shadow_Twilight", factions = "INV_Misc_Note_02",
  bgWon = "INV_BannerPVP_01", duelsWon = "Ability_DualWield", duelsLost = "Ability_Rogue_FeignDeath", factionDeaths = "Ability_Creature_Cursed_03", wsgFlags = "INV_BannerPVP_02",
  looted = "INV_Misc_Bag_10", questGold = "INV_Misc_Note_01", vendors = "INV_Misc_Coin_01", auctions = "INV_Hammer_15", travel = "Ability_Mount_WhiteTiger", acquired = "INV_Misc_Coin_02",
  alchemy = "Trade_Alchemy", blacksmithing = "Trade_BlackSmithing", enchanting = "Trade_Engraving", engineering = "Trade_Engineering", herbalism = "Trade_Herbalism", leatherworking = "Trade_LeatherWorking", mining = "Trade_Mining",
  skinning = "INV_Misc_Pelt_Wolf_01", tailoring = "Trade_Tailoring", firstAid = "Spell_Holy_SealOfSacrifice", cooking = "INV_Misc_Food_15", fishing = "Trade_Fishing" }
local TIC = { ["Gold"] = "INV_Misc_Coin_02", ["Combat"] = "Ability_DualWield", ["Adventure"] = "INV_Misc_Map_01", ["PvP"] = "INV_BannerPVP_01", ["Crafts"] = "Trade_BlackSmithing", ["Kills and deaths"] = "INV_Misc_Bone_HumanSkull_01", ["Records"] = "Ability_Warrior_BattleShout",
  ["Consumed and collected"] = "INV_Misc_Food_15", ["Social"] = "Ability_Warrior_RallyingCry", ["Player vs player"] = "INV_BannerPVP_01", ["Professions"] = "Trade_BlackSmithing", ["Skill levels"] = "INV_Misc_Gear_01", ["Recipes known"] = "INV_Scroll_03",
  ["Gathering and more"] = "Trade_Herbalism", ["Entered"] = "INV_Misc_Key_03", ["Final bosses"] = "INV_Misc_Head_Dragon_01", ["Warsong Gulch"] = "INV_BannerPVP_02", ["Arathi Basin"] = "INV_BannerPVP_01", ["Alterac Valley"] = "INV_BannerPVP_02", ["Darkspear Islands"] = "INV_BannerPVP_01", ["Records (yours only)"] = "INV_Misc_Note_02" }
local function ovP(kind, x, y, w, h)
  ov.gp = ov.gp or {}; local q = ov.gp[kind]; if not q then q = { n = 0 }; ov.gp[kind] = q end
  q.n = q.n + 1; local t = q[q.n]
  if not t then
    if kind == "chip" or kind == "fillr" then local ok, rt = pcall(ns.Window.RTex, ov, "BORDER", kind == "chip" and 2 or 4, "chip", { always = kind == "chip" and 5 or 3 }); t = ok and rt or ov:CreateTexture(nil, "BORDER")
    else t = ov:CreateTexture(nil, kind == "wash" and "BORDER" or "ARTWORK", nil, kind == "wash" and 1 or 3) end
    q[q.n] = t
  end
  t:ClearAllPoints(); t:SetPoint("TOPLEFT", ov, "TOPLEFT", x, -(y - (ov.dy or 0))); t:SetSize(w, h); t:Show(); return t
end
local function ovG(kind, x, y, w, h, dir, r, g, b, a, r2, g2, b2, a2) local t = ovP(kind, x, y, w, h); ns.Window.Grad(t, dir, r, g, b, a, r2 or r, g2 or g, b2 or b, a2 or 0); return t end
local function bar(x, y, w, h, part, r, g, b)      -- a track, its fading fill, a light upper half and a bright end
  ovP("chip", x, y, w, h):SetColorTexture(.05, .055, .08, 1)
  local f = math.max(2, math.floor((w - 2) * math.max(0, math.min(1, part))))
  ovG("fill", x + 1, y + 1, f, h - 2, "H", r * .5, g * .5, b * .5, 1, math.min(1, r * 1.1), math.min(1, g * 1.1), math.min(1, b * 1.1), 1)
  local sh = ovP("fill", x + 1, y + 1, f, math.max(1, math.floor((h - 2) / 2))); ns.Window.Grad(sh, "V", 1, 1, 1, .04, 1, 1, 1, .24)
end
local function pic(x, y, sz, tex, r, g, b)      -- an icon with a thin edge in the card's colour
  ovT(x - 1, y - 1, sz + 2, sz + 2, r or .3, g or .32, b or .4, .8); ovT(x, y, sz, sz, 0, 0, 0, 1, tex)
end
local function card(x, y, w, h, title, r, g, b)
  ovR(x, y, w, h, .095 + r * .018, .1 + g * .018, .14 + b * .018, 1)
  ovG("wash", x + 3, y + 3, w - 6, 22, "H", r, g, b, .26, r, g, b, .02)
  ovG("wash", x + 3, y + 25, w - 6, 2, "H", r, g, b, 1, r, g, b, .1)
  local ic = TIC[title]; if ic then pic(x + 9, y + 7, 14, IC .. ic, r, g, b) end
  ovF("GameFontNormalSmall", x + (ic and 29 or 10), y + 8, w - 40, "LEFT", r, g, b):SetText(title:upper())
end
local function line(x, y, w, label, val, n, ic, r, g, b)
  if n and n % 2 == 1 then ovG("wash", x + 4, y - 2, w - 8, ic and 17 or 14, "H", 1, 1, 1, .055, 1, 1, 1, .015) end
  if ic then pic(x + 10, y - 1, 13, IC .. ic, r, g, b) end
  local lx = ic and 29 or 10
  ovF("GameFontHighlightSmall", x + lx, y, w * 0.66, "LEFT", .74, .76, .83):SetText(label)
  ovF("GameFontHighlightSmall", x + 10, y, w - 20, "RIGHT", 1, 1, 1):SetText(val)
end
-- who this is: the class colour over the whole strip, the class picture in a ring, name, level and when the numbers were read. Returns where the next thing starts
local function hero(c, mine, right)
  local cc = c.class and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[c.class:upper()]
  local r, g, b = cc and cc.r or .6, cc and cc.g or .6, cc and cc.b or 1
  ovR(0, 0, 748, 52, .09 + r * .05, .095 + g * .05, .13 + b * .05, 1)
  ovG("wash", 3, 3, 742, 46, "H", r, g, b, .42, r, g, b, .03); ovG("wash", 6, 1, 736, 2, "H", r, g, b, 1, r, g, b, 0)
  ovP("chip", 9, 6, 40, 40):SetColorTexture(r, g, b, 1); local ic = icon(c.class); if ic then ovT(11, 8, 36, 36, 0, 0, 0, 1, ic) end
  ovF("GameFontNormalLarge", 60, 9, 380, "LEFT", r, g, b):SetText(c.name or "?")
  local cls = c.class and (c.class:sub(1, 1):upper() .. c.class:sub(2):lower()) or ""
  ovF("GameFontHighlightSmall", 60, 30, 380, "LEFT", .86, .88, .94):SetText((c.level and ("Level " .. c.level .. "  ") or "") .. cls .. (mine and "" or ("  |cff9a9da8seen " .. ago(c.seen) .. "|r")))
  local carried = mine and (tonumber(A.Safe(_G.GetMoney)) or 0) or (c.snaps[#c.snaps] and c.snaps[#c.snaps].money)
  if carried then ovF("GameFontNormal", 430, 9, 306, "RIGHT", 1, 1, 1):SetText("|cffb8bcc8Carried|r  " .. coins(carried)) end
  if right and right ~= "" then ovF("GameFontHighlightSmall", 430, carried and 30 or 20, 306, "RIGHT", .4, .92, .45):SetText(right) end
  return 60, r, g, b
end
function Lg.PaintOverview()
  if not win then return end
  if not ov then
    local clip = CreateFrame("Frame", nil, win.body)      -- everything is drawn inside this one, so a tab taller than the window is cut at its edge (Compare scrolls)
    clip:SetPoint("TOPLEFT", win.body, "TOPLEFT", 4, -30); clip:SetPoint("BOTTOMRIGHT", win.body, "BOTTOMRIGHT", -4, 32)
    if clip.SetClipsChildren then clip:SetClipsChildren(true) end
    ov = CreateFrame("Frame", nil, clip); ov.fs, ov.tx, ov.rt, ov.bt = {}, {}, {}, {}; ov.clip = clip
    ov:SetAllPoints(clip)
    ov:EnableMouseWheel(true)
    ov:SetScript("OnMouseWheel", function(_, d) if win and win.tab == "cmp" then Lg.cmpOff = math.max(0, (Lg.cmpOff or 0) - d * 42); Lg.Paint() end end)
  end
  ovReset(); ov.nr = 0; ov.dy = 0; for _, t in ipairs(ov.rt) do t:Hide() end
  local g, c = viewed()
  if not c then ovF("GameFontDisable", 8, 8, 500, "LEFT"):SetText(EMPTY); ov:Show(); return end
  local mine = (g == Lg.myGuid)
  if mine and (not Lg.lastRead or now() - Lg.lastRead > 20) then Lg.lastRead = now(); Lg.SnapSelf(true); c = db().chars[g] end
  local V = c.vals or {}
  local top = hero(c, mine, c.prevAt and ("Green: new since " .. ago(c.prevAt)) or "")
  ov.nb = 0; if ov.bt then for _, b in ipairs(ov.bt) do b:Hide() end end
  -- the big numbers: one tile each
  local function plus(key) return (delta(c, key, V[key]):gsub("^%s+", "")) end
  local kd = type(V.kills) == "number" and type(V.deaths) == "number" and V.deaths > 0 and V.kills / V.deaths or nil
  local big = { { "kills", "Killed", 1, .62, .3, "Creatures killed" }, { "killingBlows", "Blows", 1, .42, .38, "Killing blows" }, { "deaths", "Deaths", .72, .74, .84, "Deaths" }, { "ratio", "Per death", .35, .8, .85, "How many creatures you kill for every time you die" }, { "quests", "Quests", 1, .82, .3, "Quests completed" }, { "honorKills", "Honor", .85, .5, .95, "Honorable kills" } }
  for i, e in ipairs(big) do
    local x, w, r, g, b = (i - 1) * 126, 118, e[3], e[4], e[5]
    ovR(x, top, w, 58, .095 + r * .03, .1 + g * .03, .14 + b * .03, 1); ovG("wash", x + 3, top + 3, w - 6, 52, "V", r, g, b, .02, r, g, b, .24); ovG("wash", x + 6, top + 1, w - 12, 2, "H", r, g, b, 1, r, g, b, .15)
    pic(x + 9, top + 11, 24, IC .. KIC[e[1]], r, g, b)
    local v = V[e[1]]; local txt = e[1] == "ratio" and (kd and (kd >= 100 and group(kd) or ("%.1f"):format(kd)) or nil) or type(v) == "number" and group(v) or nil
    ovF("GameFontNormalLarge", x + 41, top + 8, w - 44, "LEFT", 1, 1, 1):SetText(txt or "|cff6a6d78-|r")
    ovF("GameFontHighlightSmall", x + 41, top + 26, w - 44, "LEFT", r, g, b):SetText(e[2])
    local d = e[1] ~= "ratio" and plus(e[1]) or ""; ovF("GameFontHighlightSmall", x + 9, top + 41, w - 18, "RIGHT", 1, 1, 1):SetText(d)
    ovB(x, top, w, 58, { tip = { e[6], (txt or "The game gave no number for this.") .. (d ~= "" and ("  " .. d .. " since " .. ago(c.prevAt)) or "") } })
  end
  top = top + 66
  -- Gold: the most ever owned, where the gold came from as one bar, and each source with its share
  local gw = 292; card(0, top, gw, 196, "Gold", 1, .82, .3)
  local peak = V.peakGold
  ovF("GameFontNormalLarge", 10, top + 33, gw - 20, "LEFT", 1, 1, 1):SetText(type(peak) == "number" and coins(peak) or "|cff6a6d78-|r")
  ovF("GameFontHighlightSmall", 10, top + 36, gw - 20, "RIGHT", 1, 1, 1):SetText(plus("peakGold"))
  ovF("GameFontHighlightSmall", 10, top + 51, gw - 20, "LEFT", .74, .76, .83):SetText("Most owned at once")
  local SRC = { { "looted", "Looted", 1, .78, .25 }, { "questGold", "Quests", .4, .85, .5 }, { "vendors", "Vendors", .45, .65, 1 }, { "auctions", "Auctions", .82, .5, .95 } }
  local tot = 0; for _, e in ipairs(SRC) do if type(V[e[1]]) == "number" then tot = tot + V[e[1]] end end
  ovP("chip", 10, top + 68, gw - 20, 12):SetColorTexture(.05, .055, .08, 1)
  if tot > 0 then
    local x, W0 = 11, gw - 22
    for _, e in ipairs(SRC) do
      local v = V[e[1]]
      if type(v) == "number" and v > 0 then
        local w = math.max(2, math.min(11 + W0 - x, math.floor(W0 * v / tot + .5))); ovG("fill", x, top + 69, math.max(1, w - 1), 10, "V", e[3] * .55, e[4] * .55, e[5] * .55, 1, e[3], e[4], e[5], 1); x = x + w
      end
    end
  end
  for i, e in ipairs(SRC) do
    local y, v = top + 88 + (i - 1) * 17, V[e[1]]; local num = type(v) == "number"
    line(0, y, gw, e[2], num and coins(v) or "|cff6a6d78-|r", i, KIC[e[1]], e[3], e[4], e[5])
    if num and tot > 0 then ovF("GameFontHighlightSmall", 96, y, 50, "RIGHT", e[3], e[4], e[5]):SetText(("%d%%"):format(math.floor(v / tot * 100 + .5))) end
  end
  ovG("wash", 10, top + 158, gw - 20, 1, "H", 1, .82, .3, .5, 1, .82, .3, 0)
  line(0, top + 163, gw, "Earned in total", type(V.acquired) == "number" and coins(V.acquired) or "|cff6a6d78-|r", nil, KIC.acquired, 1, .82, .3)
  line(0, top + 179, gw, "Spent on travel", type(V.travel) == "number" and coins(V.travel) or "|cff6a6d78-|r", nil, KIC.travel, .6, .62, .7)
  -- the rest in two columns, each card under the shorter one. A number the game does not give is left out, and counted at the top of its card (point at it for the names)
  local colX, colW, colY = { 300, 528 }, 220, { top, top }
  local function put(title, r, g, b, h, paint) local k = colY[2] < colY[1] and 2 or 1; local x, y = colX[k], colY[k]; card(x, y, colW, h, title, r, g, b); paint(x, y); colY[k] = y + h + 8 end
  local function list(title, r, g, b, rows)
    local have, none = {}, {}
    for _, e in ipairs(rows) do if e[3] then have[#have + 1] = e else none[#none + 1] = e[2] end end
    if #have == 0 then return end
    put(title, r, g, b, 34 + #have * 17, function(x, y)
      for i, e in ipairs(have) do line(x, y + 33 + (i - 1) * 17, colW, e[2], e[3], i, KIC[e[1]], r, g, b) end
      if #none > 0 then ovF("GameFontDisableSmall", x + 10, y + 8, colW - 20, "RIGHT"):SetText(#none .. " empty"); ovB(x + colW - 60, y + 4, 56, 18, { tip = { "No number from the game yet", table.concat(none, ", ") } }) end
    end)
  end
  local function val(k) return V[k] ~= nil and vtext(c, k) or nil end
  local function row(k, label) return { k, label or D.byKey[k].label, val(k) } end
  local raids = sumKeys(c, { "raids10", "raids20", "raids40" }); local bw, bp = V.bgWon, V.bgPlayed
  list("Adventure", .4, .85, .6, { row("dungeons"), { "raids", "Raids entered", raids and group(raids) }, row("flights"), row("hearth"), row("summons"), row("factions") })
  local pro = {}
  for _, k in ipairs(PROFS) do local v = V[k]; if type(v) == "number" and v > 0 then pro[#pro + 1] = { k, v } end end
  table.sort(pro, function(p, q) return p[2] > q[2] end)
  if #pro > 0 then
    local n = math.min(8, #pro)
    put("Crafts", .5, .72, 1, 34 + n * 17, function(x, y)
      for i = 1, n do
        local yy, e = y + 33 + (i - 1) * 17, pro[i]
        line(x, yy, colW, D.byKey[e[1]].label, e[2], i, KIC[e[1]], .5, .72, 1)
        bar(x + 104, yy + 2, 78, 9, e[2] / 300, .5, .72, 1); for t = 1, 3 do ovG("fill", x + 104 + math.floor(78 * t / 4), yy + 3, 1, 7, "V", 0, 0, 0, .5, 0, 0, 0, .5) end      -- a notch at 75, 150 and 225: where a trainer is due
      end
    end)
  end
  list("PvP", .85, .5, .95, { { "bgWon", "BGs won", type(bw) == "number" and type(bp) == "number" and (bw .. " of " .. bp) or val("bgWon") }, row("duelsWon"), row("duelsLost"), row("factionDeaths", "Killed by enemies"), row("wsgFlags") })
  list("Combat", 1, .45, .4, { row("damage"), row("healing"), row("bigHit"), row("bigHeal") })
  ov:Show()
end

-- ---------- Details / PvP / Skills / Dungeons: the same card look, laid out in three columns ----------
local PAL = { { 1, .82, .3 }, { .95, .45, .4 }, { .4, .8, .6 }, { .5, .7, 1 }, { .85, .5, .9 }, { .35, .8, .85 } }
function ovB(x, y, w, h, e)
  ov.nb = (ov.nb or 0) + 1
  local b = ov.bt[ov.nb]
  if not b then
    b = CreateFrame("Button", nil, ov); b.hl = b:CreateTexture(nil, "HIGHLIGHT"); b.hl:SetAllPoints(); b.hl:SetColorTexture(1, 1, 1, .07)
    b:SetScript("OnEnter", function(self) if self.tip then _G.GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); _G.GameTooltip:AddLine(self.tip[1], 1, 1, 1); if self.tip[2] then _G.GameTooltip:AddLine(self.tip[2], .8, .8, .85, true) end _G.GameTooltip:Show() end end)
    b:SetScript("OnLeave", function() _G.GameTooltip:Hide() end)
    b:SetScript("OnClick", function(self) if self.fn then self.fn() end end)
    ov.bt[ov.nb] = b
  end
  b:ClearAllPoints(); b:SetPoint("TOPLEFT", ov, "TOPLEFT", x, -(y - (ov.dy or 0))); b:SetSize(w, h); b.tip, b.fn = e.tip, e.click; b:Show()
end
local function sectionsFor(tab, c)
  local out = {}
  local v = c.vals or {}
  local function fromPages(list)
    for _, sec in ipairs(list) do
      local rows = {}
      for _, key in ipairs(sec[2]) do
        local f = D.byKey[key]; local val = v[key]
        if f and val ~= nil then rows[#rows + 1] = { f.label, shown(key, val) .. delta(c, key, val), { f.label, f.ownOnly and "The game only shares this one for your own character." or "From the game's own statistics. Green: change since your last look." } } end
      end
      if #rows > 0 then out[#out + 1] = { sec[1], rows } end
    end
  end
  if tab == "details" then for _, t in ipairs({ "wealth", "combat", "adv" }) do fromPages(PAGES[t]) end
  elseif tab == "pvp" or tab == "skills" then fromPages(PAGES[tab])
  elseif tab == "dung" then
    local rows = {}
    for _, k in ipairs({ "dungeons", "raids10", "raids20", "raids40" }) do if v[k] ~= nil then rows[#rows + 1] = { D.byKey[k].label, shown(k, v[k]) } end end
    if #rows > 0 then out[#out + 1] = { "Entered", rows } end
    local killed, chunk, n = 0, nil, 0
    for _, b in ipairs(D.bosses) do
      local cnt = v[b.key]
      if type(cnt) == "number" and cnt > 0 then killed = killed + 1 end
      if not chunk or n >= 12 then chunk = { "Final bosses", {} }; out[#out + 1] = chunk; n = 0 end
      n = n + 1
      chunk[2][#chunk[2] + 1] = { b.label, (type(cnt) == "number" and cnt > 0) and ("|cff55ee55" .. cnt .. "x|r") or ("|cff555555" .. (cnt ~= nil and "0x" or "-") .. "|r"), { b.label, b.place .. (b.forever and " (new in Forever)" or "") .. ". How many times its final boss fell." } }
    end
    out.killed, out.total = killed, #D.bosses
  end
  return out
end
function Lg.PaintGrid(tab)
  if not win then return end
  if not ov then Lg.PaintOverview() end
  ovReset(); ov.nr = 0; ov.nb = 0; ov.dy = 0; for _, t in ipairs(ov.rt) do t:Hide() end; for _, b in ipairs(ov.bt) do b:Hide() end
  local g, c = viewed()
  if not c then ovF("GameFontDisable", 8, 8, 500, "LEFT"):SetText(EMPTY); ov:Show(); return end
  local mine = (g == Lg.myGuid)
  if mine and (not Lg.lastRead or now() - Lg.lastRead > 20) then Lg.lastRead = now(); Lg.SnapSelf(true); c = db().chars[g] end
  local secs = sectionsFor(tab, c)
  local right = c.prevAt and ("changes since " .. ago(c.prevAt)) or ""
  if secs.killed then right = ("%d of %d final bosses defeated"):format(secs.killed, secs.total) end
  if not secs.killed and right ~= "" then right = "Green: new since " .. ago(c.prevAt) end
  local base = hero(c, mine, right)
  if #secs == 0 then ovF("GameFontDisable", 8, 70, 600, "LEFT"):SetText(mine and "The game gave no numbers here yet." or "No numbers saved for them here. Press Target while they are near."); ov:Show(); return end
  local colW, gap = 244, 8
  local colY = { base, base, base }
  for i, sec in ipairs(secs) do
    local col = 1; for k = 2, 3 do if colY[k] < colY[col] then col = k end end
    local x, y = (col - 1) * (colW + gap), colY[col]
    local h = 33 + #sec[2] * 14 + 4
    local pal = PAL[(i - 1) % #PAL + 1]
    card(x, y, colW, h, sec[1], pal[1], pal[2], pal[3])
    for j, e in ipairs(sec[2]) do
      local ry = y + 32 + (j - 1) * 14
      line(x, ry, colW, e[1], e[2], j)
      if e[3] then ovB(x + 4, ry - 1, colW - 8, 14, { tip = e[3] }) end
    end
    colY[col] = y + h + 8
  end
  ov:Show()
end

-- ---------- Compare: two saved characters side by side (you against a player, or any two players) ----------
local LOWER = { deaths = true, falling = true, dungeonDeaths = true, raidDeaths = true, questsAbandoned = true, duelsLost = true, pvpDeaths = true, factionDeaths = true, travel = true, hogger = true, camped = true }
local function cmpList()
  local arr = {}
  for k, c in pairs(db().chars) do if c.vals and next(c.vals) then arr[#arr + 1] = k end end
  table.sort(arr, function(x, y) return (db().chars[x].name or x) < (db().chars[y].name or y) end)
  return arr
end
local function cmpCycle(which)
  local arr = cmpList(); if #arr == 0 then return end
  local cur = Lg[which]; local i = 0
  for n, k in ipairs(arr) do if k == cur then i = n end end
  Lg[which] = arr[i % #arr + 1]
  Lg.Paint()
end
local function cmpSides()
  local d = db()
  if not Lg.myGuid then local s = subject("player"); Lg.myGuid = s and s.guid end
  local a = Lg.cmpA or Lg.myGuid
  local b = Lg.cmpB
  if not (a and d.chars[a]) then a = Lg.myGuid end
  if not (b and d.chars[b]) or b == a then
    b = nil
    local best
    for k, c in pairs(d.chars) do if k ~= a and c.vals and next(c.vals) and (not best or (c.seen or 0) > (d.chars[best].seen or 0)) then best = k end end
    b = best
  end
  return a, b
end
local function cmpCycle(which, dir)
  local arr = cmpList(); if #arr == 0 then return end
  local ga, gb = cmpSides()
  local cur = which == "cmpA" and ga or gb
  local other = which == "cmpA" and gb or ga
  local i = 0
  for n, k in ipairs(arr) do if k == cur then i = n end end
  for _ = 1, #arr do i = (i - 1 + (dir or 1)) % #arr + 1; if arr[i] ~= other or #arr < 2 then break end end
  Lg.cmpA, Lg.cmpB = ga, gb; Lg[which] = arr[i]
  Lg.Paint()
end
local function ctext(key, v)
  if v == nil then return "-" end
  if type(v) == "number" then local f = D.byKey[key]; return (f and f.kind == "money") and coins(v, true) or group(v) end
  return tostring(v)
end
local function cmpData()
  local d = db()
  local ga, gb = cmpSides()
  local A1, B1 = ga and d.chars[ga], gb and d.chars[gb]
  if Lg.myGuid and ga == Lg.myGuid and (not Lg.lastRead or now() - Lg.lastRead > 20) and Lg.Available() then Lg.lastRead = now(); Lg.SnapSelf(true); A1 = d.chars[ga] end
  if not A1 or not B1 then return nil end
  local R = { A = A1, B = B1, ga = ga, gb = gb, secs = {}, wa = 0, wb = 0, tie = 0 }
  local nameA, nameB = A1.name or "?", B1.name or "?"
  for _, tab in ipairs({ "wealth", "combat", "adv", "pvp", "skills" }) do
    for _, sec in ipairs(PAGES[tab]) do
      local S = { title = sec[1], rows = {}, wa = 0, wb = 0 }
      for _, key in ipairs(sec[2]) do
        local f = D.byKey[key]
        local va, vb = A1.vals and A1.vals[key], B1.vals and B1.vals[key]
        if f and (va ~= nil or vb ~= nil) then
          local na, nb = type(va) == "number" and va or nil, type(vb) == "number" and vb or nil
          local wins, note
          if na and nb then
            if na == nb then R.tie = R.tie + 1
            else
              wins = LOWER[key] and ((na < nb) and "a" or "b") or ((na > nb) and "a" or "b")
              if wins == "a" then R.wa = R.wa + 1; S.wa = S.wa + 1 else R.wb = R.wb + 1; S.wb = S.wb + 1 end
              local hi, lo = math.max(na, nb), math.min(na, nb)
              note = (wins == "a" and nameA or nameB) .. " is ahead by " .. ctext(key, hi - lo) .. (lo > 0 and (" (%d%% apart)"):format(math.floor((hi / lo - 1) * 100 + .5)) or "") .. "."
            end
          end
          S.rows[#S.rows + 1] = { key = key, label = f.label, va = va, vb = vb, wins = wins, same = (va == vb), note = note, low = LOWER[key] }
        end
      end
      if #S.rows > 0 then R.secs[#R.secs + 1] = S end
    end
  end
  return R
end
function Lg.CmpText()
  local R = cmpData(); if not R then return nil end
  local L = { ("Gold ledger compare: %s vs %s  (%d ahead - %d ahead, %d tied)"):format(R.A.name or "?", R.B.name or "?", R.wa, R.wb, R.tie) }
  for _, S in ipairs(R.secs) do
    L[#L + 1] = ""; L[#L + 1] = S.title
    for _, r in ipairs(S.rows) do L[#L + 1] = ("  %s: %s%s  |  %s%s"):format(r.label, ctext(r.key, r.va), r.wins == "a" and " *" or "", ctext(r.key, r.vb), r.wins == "b" and " *" or "") end
  end
  return table.concat(L, "\n")
end
function Lg.PaintCmp()
  if not win then return end
  if not ov then Lg.PaintOverview() end
  ovReset(); ov.nr = 0; ov.nb = 0; ov.dy = -(Lg.cmpOff or 0); for _, t in ipairs(ov.rt) do t:Hide() end; for _, b in ipairs(ov.bt) do b:Hide() end
  local R = cmpData()
  if not R then ovF("GameFontDisable", 8, 8, 700, "LEFT"):SetText("Compare needs two characters with numbers. Open this window on each of your characters, or target a nearby player and press Target."); ov:Show(); return end
  local function ccol(c) local cc = c.class and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[c.class:upper()]; if cc then return cc.r, cc.g, cc.b end return .6, .65, 1 end
  local ar, ag, ab = ccol(R.A); local br, bg, bb = ccol(R.B)
  local W = 748
  local function first(n) return (tostring(n or "?"):match("^%S+")) or "?" end
  local sameFirst = R.A and R.B and first(R.A.name) == first(R.B.name)      -- "Byrds Warlock" against "Byrds Paladin": the second word tells them apart
  local function short(n) return sameFirst and tostring(n or ""):match("%s(%S+)$") or first(n) end
  local function player(x, w, c, which, r, g, b)
    ovR(x, 0, w, 44, .09 + r * .05, .095 + g * .05, .13 + b * .05, 1); ovG("wash", x + 3, 3, w - 6, 38, "H", r, g, b, .42, r, g, b, .04); ovG("wash", x + 6, 1, w - 12, 2, "H", r, g, b, 1, r, g, b, .1)
    local ic = icon(c.class); if ic then pic(x + 9, 7, 30, ic, r, g, b) end
    ovF("GameFontNormalLarge", x + 46, 5, w - 84, "LEFT", r, g, b):SetText(short(c.name))
    ovF("GameFontDisableSmall", x + 46, 25, w - 84, "LEFT"):SetText((c.level and ("Level " .. c.level .. "  ") or "") .. (c.class or "") .. (c.peak and ("  -  peak " .. coins(c.peak, true)) or ""))
    ovR(x + w - 28, 11, 22, 22, .16, .17, .23, 1); ovF("GameFontHighlight", x + w - 28, 15, 22, "CENTER"):SetText("<")
    ovB(x, 0, w - 32, 44, { tip = { c.name or "?", "Click: next saved character on this side. Right-click a character in the Saved tab to set it here." }, click = function() cmpCycle(which, 1) end })
    ovB(x + w - 28, 11, 22, 22, { tip = { "Previous", "Previous saved character on this side." }, click = function() cmpCycle(which, -1) end })
  end
  player(0, 300, R.A, "cmpA", ar, ag, ab)
  player(448, 300, R.B, "cmpB", br, bg, bb)
  ovF("GameFontNormalLarge", 304, 13, 140, "CENTER", .65, .67, .75):SetText("VS")
  -- score bar
  local total = math.max(1, R.wa + R.wb + R.tie)
  ovF("GameFontHighlight", 0, 52, 250, "LEFT", ar, ag, ab):SetText(R.wa .. " ahead")
  ovF("GameFontDisableSmall", 250, 54, 248, "CENTER"):SetText(R.tie .. " tied")
  ovF("GameFontHighlight", 498, 52, 250, "RIGHT", br, bg, bb):SetText(R.wb .. " ahead")
  ovP("chip", 0, 69, W, 10):SetColorTexture(.05, .055, .08, 1)
  local wa = math.floor(W * R.wa / total); local wb = math.floor(W * R.wb / total)
  if wa > 0 then ovG("fill", 1, 70, math.max(1, wa - 2), 8, "V", ar * .5, ag * .5, ab * .5, 1, ar, ag, ab, 1) end
  if wb > 0 then ovG("fill", W - wb + 1, 70, math.max(1, wb - 2), 8, "V", br * .5, bg * .5, bb * .5, 1, br, bg, bb, 1) end
  -- toolbar
  local d = db()
  local function button(x, w, label, tip, fn)
    ovR(x, 86, w, 20, .16, .17, .23, 1); ovG("wash", x + 4, 88, w - 8, 9, "V", 1, 1, 1, 0, 1, 1, 1, .09); ovF("GameFontHighlightSmall", x, 90, w, "CENTER"):SetText(label); ovB(x, 86, w, 20, { tip = tip, click = fn })
  end
  button(0, 110, "Swap sides", { "Swap sides", "Put the left character on the right and the other way round." }, function() Lg.cmpA, Lg.cmpB = R.gb, R.ga; Lg.Paint() end)
  button(118, 170, "Differences only: " .. (d.cmpDiff and "on" or "off"), { "Differences only", "Hide every row where both characters have the same number." }, function() d.cmpDiff = not d.cmpDiff; Lg.Paint() end)
  button(296, 130, "Me vs latest", { "Me vs latest", "You on the left, the most recently seen saved character on the right." }, function() Lg.cmpA, Lg.cmpB = Lg.myGuid, nil; Lg.Paint() end)
  ovF("GameFontDisableSmall", 440, 91, 308, "RIGHT", .4, .9, .4):SetText("green = better   (fewer is better for deaths)")
  -- cards
  local colW, gap, top = 370, 8, 114
  local colY = { top, top }
  local n = 0
  for _, S in ipairs(R.secs) do
    local rows = {}
    for _, r in ipairs(S.rows) do if not (d.cmpDiff and r.same) then rows[#rows + 1] = r end end
    if #rows > 0 then
      n = n + 1
      local col = colY[2] < colY[1] and 2 or 1
      local x, y = (col - 1) * (colW + gap), colY[col]
      local h = 30 + #rows * 14 + 4
      local pal = PAL[(n - 1) % #PAL + 1]
      card(x, y, colW, h, S.title, pal[1], pal[2], pal[3])
      ovF("GameFontDisableSmall", x + 160, y + 8, 102, "RIGHT", ar, ag, ab):SetText(short(R.A.name))
      ovF("GameFontDisableSmall", x + 264, y + 8, 98, "RIGHT", br, bg, bb):SetText(short(R.B.name))
      for j, r in ipairs(rows) do
        local ry = y + 29 + (j - 1) * 14
        if r.wins == "a" then ovT(x + 150, ry - 1, 116, 13, .3, .9, .4, .16) elseif r.wins == "b" then ovT(x + 268, ry - 1, 98, 13, .3, .9, .4, .16) end
        ovF("GameFontHighlightSmall", x + 10, ry, 140, "LEFT", GRAY[1], GRAY[2], GRAY[3]):SetText(r.label)
        local function cell(cx, cw, v, win)
          local f = ovF("GameFontHighlightSmall", cx, ry, cw, "RIGHT", win and .45 or .86, win and .98 or .88, win and .5 or .94)
          if v == nil then f:SetTextColor(.35, .36, .4) end
          f:SetText(ctext(r.key, v))
        end
        cell(x + 150, 112, r.va, r.wins == "a"); cell(x + 264, 98, r.vb, r.wins == "b")
        ovB(x + 4, ry - 1, colW - 8, 14, { tip = { r.label, (r.low and "Fewer is better here." or "More is better here.") .. (r.note and ("\n" .. r.note) or "") } })
      end
      colY[col] = y + h + 8
    end
  end
  if n == 0 then ovF("GameFontDisable", 8, top + 6, 700, "LEFT"):SetText("Every number is the same.") end
  -- scrolling: the content is taller than the window, so the mouse wheel moves it
  local H, view = math.max(colY[1], colY[2]), tonumber(ov:GetHeight()) or 0
  local maxOff = (view > 0) and math.max(0, H - view + 6) or 0
  if (Lg.cmpOff or 0) > maxOff then Lg.cmpOff = maxOff; if not Lg.cmpRe then Lg.cmpRe = true; Lg.PaintCmp(); Lg.cmpRe = nil; return end end
  ov.dy = 0
  if maxOff > 0 then
    ovT(W + 6, 0, 4, view, 1, 1, 1, .06)
    local th = math.max(24, view * view / (H + 6)); local ty = (view - th) * ((Lg.cmpOff or 0) / maxOff)
    ovT(W + 6, ty, 4, th, .6, .65, .9, .8)
  end
  ov:Show()
end
local function pageSaved()
  local out = {}
  local d = db(); local arr = {}
  for k, c in pairs(d.chars) do arr[#arr + 1] = { k = k, c = c } end
  local so = d.sort or "peak"
  table.sort(arr, function(x, y)
    local a, b = x.c, y.c
    if so == "name" then return (a.name or x.k) < (b.name or y.k) end
    local va = so == "peak" and (a.peak or 0) or so == "total" and (a.total or 0) or so == "level" and (a.level or 0) or (a.seen or 0)
    local vb = so == "peak" and (b.peak or 0) or so == "total" and (b.total or 0) or so == "level" and (b.level or 0) or (b.seen or 0)
    if va ~= vb then return va > vb end
    return (a.name or x.k) < (b.name or y.k)
  end)
  local cur = Lg.view or Lg.myGuid
  local top = 1; for _, e in ipairs(arr) do top = math.max(top, so == "total" and (e.c.total or 0) or so == "level" and (e.c.level or 0) or (e.c.peak or 0)) end
  if #arr > 0 then out[1] = { a = #arr .. " characters, by " .. SORTS[so]:lower(), head = true } end
  for _, e in ipairs(arr) do
    local c = e.c
    out[#out + 1] = { a = ("%s  |cff9a9da8%s|r"):format(c.name or e.k, c.level and ("L" .. c.level) or ""), b = (c.peak and ("|cffb8bcc8peak|r " .. coins(c.peak)) or "no statistics") .. "   |cff9a9da8" .. ago(c.seen) .. "|r", icon = icon(c.class), sel = (e.k == cur), accent = ns.Window.ClassRGB(c.class), right = true, meter = { (so == "total" and (c.total or 0) or so == "level" and (c.level or 0) or (c.peak or 0)) / top, ns.Window.ClassRGB(c.class) },
      tip = { c.name or e.k, "Click to open this character's numbers. Right-click to compare with you. Sorted by: " .. SORTS[so] .. " (the Sort button changes it)." }, click = function() Lg.view = e.k; win.tab = "sum"; win.off = 0; Lg.Paint() end, rclick = function() Lg.cmpA = Lg.myGuid; Lg.cmpB = e.k; win.tab = "cmp"; win.off = 0; Lg.Paint() end }
  end
  local g, c = viewed()
  if c and #c.snaps > 0 then
    out[#out + 1] = { a = ("%s: saved looks"):format(c.name or "?"), head = true, icon = icon(c.class) }
    for i = #c.snaps, 1, -1 do
      local s = c.snaps[i]
      out[#out + 1] = { a = ago(s.t), b = (s.money and ("carried " .. coins(s.money, true)) or "") .. (s.total and ("   acquired " .. coins(s.total, true)) or "") }
    end
  end
  return out
end
function Lg.Status(t) Lg.status = t; if win and win:IsShown() and win.sub then win.sub:SetText(t or "") end end
function Lg.Paint()
  if not win then return end
  if not D then D = ns.LedgerData end
  local tab = win.tab or "sum"
  if tab == "sum" then
    if ov and ov.bt then for _, b in ipairs(ov.bt) do b:Hide() end end
    win.empty:SetText(""); win:Set({}); win.empty:SetText(""); Lg.PaintOverview()
  elseif tab == "details" or tab == "pvp" or tab == "skills" or tab == "dung" then
    win.empty:SetText(""); win:Set({}); win.empty:SetText(""); Lg.PaintGrid(tab)
  elseif tab == "cmp" then
    win.empty:SetText(""); win:Set({}); win.empty:SetText(""); Lg.PaintCmp()
  else
    if ov and ov.bt then for _, b in ipairs(ov.bt) do b:Hide() end end
    if ov then ov:Hide() end
    win.empty:SetText(EMPTY)
    win:Set(tab == "saved" and pageSaved() or tab == "opts" and pageOpts() or pageStats(tab))
  end
  if win.footBtns and win.footBtns[3] then win.footBtns[3]:SetLabel("Sort: " .. SORTS[db().sort or "peak"]) end
  if win.sub then win.sub:SetText(Lg.status or "") end
  -- the card tabs are as tall as their cards; the list tabs and Compare (it scrolls) keep the full height
  win.fullH0 = win.fullH0 or win.fullH
  local nh = win.fullH0
  if (tab == "sum" or tab == "details" or tab == "pvp" or tab == "skills" or tab == "dung") and ov and ov.maxY and ov.maxY > 40 then nh = math.min(win.fullH0, 60 + 30 + ov.maxY + 34) end
  if win.fullH ~= nh then win.fullH = nh; if win.Apply then pcall(win.Apply, win) end end
end
function Lg.Text()
  if win and win.tab == "cmp" and Lg.CmpText then local t = Lg.CmpText(); if t then return t end end
  local g, c = viewed(); if not c then return "Gold ledger: nothing saved yet." end
  local L = { ("Gold ledger: %s%s"):format(c.name or "?", c.level and (" level " .. c.level) or "") }
  local last = c.snaps[#c.snaps]
  if last and last.money then L[#L + 1] = "Carried: " .. coins(last.money, true) end
  for _, tab in ipairs({ "wealth", "combat", "adv", "pvp", "skills" }) do
    for _, sec in ipairs(PAGES[tab]) do
      local rows = {}
      for _, key in ipairs(sec[2]) do local v = c.vals and c.vals[key]; local f = D.byKey[key]; if v ~= nil and f then rows[#rows + 1] = "  " .. f.label .. ": " .. ((type(v) == "number" and f.kind == "money") and coins(v, true) or type(v) == "number" and group(v) or tostring(v)) end end
      if #rows > 0 then L[#L + 1] = ""; L[#L + 1] = sec[1]; for _, r in ipairs(rows) do L[#L + 1] = r end end
    end
  end
  L[#L + 1] = ""; L[#L + 1] = "Gold acquired is gross recorded income, not profit or current wealth."
  return table.concat(L, "\n")
end
function Lg.Open()
  if not ns.Modules.IsOn("ledger") then return end
  if not D then D = ns.LedgerData end
  if not win then
    win = ns.LineWin.New({ key = "ledger", title = "Gold ledger", w = 810, rows = 16, aw = 300, resize = true, tabs = TABS,
      onTab = function() Lg.Paint() end, empty = "Nothing saved yet. Open this window on each character, or target another player and press Target.",
      foot = { { "Copy", function() ns.TestWin.Copy(Lg.Text()) end }, { "Target", function() Lg.AskTarget() end }, { "Sort", function() local d = db(); local cur = d.sort or "peak"; for i, k in ipairs(SORTORDER) do if k == cur then d.sort = SORTORDER[i % #SORTORDER + 1]; break end end Lg.Paint() end } } })
    win.fitW = function(self) return 770 end      -- the cards are 748 wide: no empty strip beside them
    win.sub = win.body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); win.sub:SetPoint("BOTTOMRIGHT", -4, 6); win.sub:SetJustifyH("RIGHT")
    win:HookScript("OnShow", function() Lg.Paint() end)
    if win.footBtns then
      ns.Window.Tip(win.footBtns[1], "Copy", "Copies these numbers as text.")
      ns.Window.Tip(win.footBtns[2], "Target", "Asks the player you are targeting for their statistics. They must be near you; the answer takes a few seconds. Also: /am5 gold target.")
      ns.Window.Tip(win.footBtns[3], "Sort", "Changes how the Saved list is ordered: peak, total, level, name or last seen.")
    end
  end
  Lg.view = nil; Lg.status = nil
  if not win.tab then win.tab = "sum" end
  win:Show(); win:Raise(); Lg.Paint()
end
function Lg.Command(arg)
  arg = tostring(arg or ""):lower()
  local a = arg:match("^auto%s*(%a*)")
  if a then db().auto = (a == "on"); say("open window on Inspect: " .. (db().auto and "on" or "off")); return end
  if arg == "target" then Lg.Open(); Lg.AskTarget() elseif arg == "me" or arg == "" then Lg.Open() else Lg.Open() end
end
function Lg.Report()
  local d = db(); local n = 0; for _ in pairs(d.chars) do n = n + 1 end
  local g, c = viewed(); local nv = 0; for _ in pairs(c and c.vals or {}) do nv = nv + 1 end
  local fields = D and #D.fields or 0
  return ("Gold ledger | module %s | GetStatistic %s | GetComparisonStatistic %s | ids checked on build %s (this client %s) | saved characters %d | this one: %d of %d values | open beside Inspect %s | request %s"):format(
    ns.Modules.StatusText("ledger"), type(_G.GetStatistic), type(_G.GetComparisonStatistic), D and D.DATA_BUILD or "?", tostring((_G.GetBuildInfo and select(2, _G.GetBuildInfo())) or "?"), n, nv, fields, db().auto and "on" or "off", pending and "in flight" or "none")
end
function Lg.Preview()
  ns.Preview.Show("ledger", "Gold ledger preview", function(p)
    p:Box(0, 0, 300, 90, .09, .09, .12, .96); p:Text(8, 6, "Gold ledger", 1, .82, .3)
    p:Text(8, 26, "Carried now        412g 8s 3c", .9, .9, .9); p:Text(8, 44, "Gold acquired    5,830g  +120g", .9, .9, .9); p:Text(8, 62, "Most gold owned   903g", .9, .9, .9)
  end)
end

-- ---------- beside the Inspect window: a small Stats button (and the window opening by itself when you switch that on: /am5 gold auto on) ----------
local btn, hookMenu
local function hookInspect()
  local f = _G.InspectFrame
  if not f or btn or not ns.Modules.IsOn("ledger") then return end
  btn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate"); btn:SetSize(100, 22); btn:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", -18, 0); btn:SetText("Player stats")      -- 5.0.290: was "Stats", which read like gear stats
  btn:SetScript("OnClick", function() if f.unit then Lg.Open(); Lg.AskTarget(f.unit) end end)
  btn:SetScript("OnEnter", function(self) if _G.GameTooltip then GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine("Player stats", 1, 1, 1); GameTooltip:AddLine("Opens this player's Mentor ledger: gold earned, kills, PvP, dungeons, crafts and more, read from the player when they are in range.", .8, .8, .8, true); GameTooltip:Show() end end)
  btn:SetScript("OnLeave", function() if _G.GameTooltip then GameTooltip:Hide() end end)
  f:HookScript("OnShow", function(s)
    local d = db()
    if s.unit and (d.auto or d.sum) then
      if d.auto then Lg.Open() end
      Lg.AskTarget(s.unit)
      if Lg.UpdateSummary then pcall(Lg.UpdateSummary) end
    end
  end)
  f:HookScript("OnHide", function() if Lg.sumf then Lg.sumf:Hide() end end)
end
ns.Ev.On("ADDON_LOADED", "ledger", function(_, name) if name == "Blizzard_InspectUI" then pcall(hookInspect) end end)
ns.Ev.Login("ledger", function()
  if not ns.Modules.IsOn("ledger") then return end
  D = ns.LedgerData
  pcall(hookInspect); pcall(hookMenu); pcall(Lg.HookTip)
  ns.Sched.After(6, function() if not (A.InCombat and A.InCombat()) and not (type(_G.IsInInstance) == "function" and _G.IsInInstance()) then pcall(Lg.SnapSelf, true) end end)   -- one saved look at login
end)
-- ---------- right-click menu on a player: "Gold ledger" (sits with Whisper / Inspect) ----------
local menuDone
hookMenu = function()
  if menuDone or not ns.Modules.IsOn("ledger") then return end
  local M = _G.Menu
  if type(M) ~= "table" or type(M.ModifyMenu) ~= "function" then return end
  menuDone = true
  local tags = { "MENU_UNIT_PLAYER", "MENU_UNIT_ENEMY_PLAYER", "MENU_UNIT_PARTY", "MENU_UNIT_RAID_PLAYER", "MENU_UNIT_FRIEND", "MENU_UNIT_TARGET", "MENU_UNIT_FOCUS" }
  for _, tag in ipairs(tags) do
    pcall(M.ModifyMenu, tag, function(owner, root, ctx)
      if not ns.Modules.IsOn("ledger") then return end
      local unit = type(ctx) == "table" and ctx.unit or nil
      if type(unit) ~= "string" or secret(unit) or not A.Safe(_G.UnitIsPlayer, unit) then return end
      if A.Safe(_G.UnitIsUnit, unit, "player") then return end
      local ok = pcall(function()
        root:CreateButton("Gold ledger", function() Lg.Open(); Lg.AskTarget(unit) end)
      end)
    end)
  end
end

-- ---------- small summary card beside the Inspect window ----------
function Lg.UpdateSummary()
  local f = _G.InspectFrame
  local d = db()
  if not d.sum or not ns.Modules.IsOn("ledger") or not f or not f:IsShown() then if Lg.sumf then Lg.sumf:Hide() end return end
  if not D then D = ns.LedgerData end
  local sf = Lg.sumf
  if not sf then
    sf = CreateFrame("Button", nil, UIParent); sf:SetFrameStrata("HIGH"); sf:SetWidth(200)
    sf.bg = sf:CreateTexture(nil, "BACKGROUND"); sf.bg:SetAllPoints(); sf.bg:SetColorTexture(.09, .09, .12, .95)
    sf.bar = sf:CreateTexture(nil, "BORDER"); sf.bar:SetPoint("TOPLEFT"); sf.bar:SetPoint("TOPRIGHT"); sf.bar:SetHeight(2); sf.bar:SetColorTexture(.6, .6, 1, .9)
    sf.t = sf:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); sf.t:SetPoint("TOPLEFT", 8, -7); sf.t:SetText("Gold ledger")
    sf.rows = {}
    sf:SetScript("OnClick", function() local g = sf.guid; Lg.Open(); if g then Lg.view = g end; if win then win.tab = "sum"; Lg.Paint() end end)
    ns.Window.Tip(sf, "Gold ledger", "Your chosen numbers for the player you are inspecting. Click to open the full window. Choose what shows: Options tab.")
    Lg.sumf = sf
  end
  sf:ClearAllPoints(); sf:SetPoint("TOPLEFT", f, "TOPRIGHT", 4, -30)
  local g = A.Str(A.Safe(_G.UnitGUID, f.unit or "")); sf.guid = g
  local c = g and d.chars[g]
  local list = {}
  if c and c.vals then for _, fld in ipairs(pickedFields()) do local v = c.vals[fld.key]; if v ~= nil then list[#list + 1] = { fld.label, shown(fld.key, v) } end end end
  if #list == 0 then list[1] = { pending and "Asking..." or "No numbers yet", "" } end
  for i, e in ipairs(list) do
    local r = sf.rows[i]
    if not r then
      r = { a = sf:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"), b = sf:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall") }
      r.a:SetPoint("TOPLEFT", 8, -8 - i * 14); r.b:SetPoint("TOPRIGHT", -8, -8 - i * 14); r.a:SetJustifyH("LEFT"); r.b:SetJustifyH("RIGHT"); r.a:SetWordWrap(false)
      sf.rows[i] = r
    end
    r.a:SetText(e[1]); r.b:SetText(e[2]); r.a:Show(); r.b:Show()
    r.a:SetWidth(112)
  end
  for i = #list + 1, #sf.rows do sf.rows[i].a:Hide(); sf.rows[i].b:Hide() end
  sf:SetHeight(18 + #list * 14 + 8); sf:Show()
end

-- ---------- chosen numbers in a player's tooltip (once you have looked at them) ----------
local tipDone
function Lg.HookTip()
  if tipDone or not ns.Modules.IsOn("ledger") then return end
  local P, E = _G.TooltipDataProcessor, _G.Enum
  if type(P) ~= "table" or type(P.AddTooltipPostCall) ~= "function" or not (E and E.TooltipDataType and E.TooltipDataType.Unit) then return end
  tipDone = true
  P.AddTooltipPostCall(E.TooltipDataType.Unit, function(tt)
    pcall(function()
      local d = db()
      if not d.tip or tt ~= _G.GameTooltip or not ns.Modules.IsOn("ledger") then return end
      if A.InCombat and A.InCombat() then return end
      local _, unit = tt:GetUnit()
      if type(unit) ~= "string" or secret(unit) or not A.Safe(_G.UnitIsPlayer, unit) then return end
      local g = A.Str(A.Safe(_G.UnitGUID, unit)); local c = g and d.chars[g]
      if not (c and c.vals) then return end
      if not D then D = ns.LedgerData end
      local first = true
      for _, f in ipairs(pickedFields()) do
        local v = c.vals[f.key]
        if v ~= nil then
          if first then tt:AddLine("Gold ledger", .6, .6, 1); first = false end
          tt:AddDoubleLine(f.label, shown(f.key, v), .8, .8, .85, 1, 1, 1)
        end
      end
    end)
  end)
end

ns.Mark("Extras/Ledger")

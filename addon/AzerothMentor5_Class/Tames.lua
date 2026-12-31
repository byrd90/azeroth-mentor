-- Tames (ported from the 4.6 HunterPets): a Hunter's beast notebook.
--  * every beast you target or mouse over is written down (name, family, level, zone, roughly where) while the notebook setting is on
--  * "Your target": can you tame it? (level, the bundled Forever list, a note)
--  * a line on beast tooltips saying the same
--  * the bundled Forever list of source-reported tames (never proof), browsable by zone and family
--  * confirmed tames: when a Tame Beast cast ends with a pet appearing, that beast is recorded as proven
-- Nothing runs between events. The events are only listened to while the module is on and the character is a Hunter.
local ns = AzerothMentor5NS
local function P46() local p, o = AzerothMentor5DB.parked46 or {}, _G.MentorNextDB; return setmetatable({}, { __index = function(_, k) if p[k] ~= nil then return p[k] end if type(o) == "table" then return o[k] end end }) end   -- 4.6 data: the parked copy, else the 4.6 file itself (the park has a size cap)
local T = {}
ns.Tames = T
local S, A = ns.Settings, ns.Api

local function db()
  AzerothMentor5DB.m = AzerothMentor5DB.m or {}
  local d = AzerothMentor5DB.m.tames or {}; AzerothMentor5DB.m.tames = d
  d.seen = d.seen or {}; d.verified = d.verified or {}
  if not d.imported then
    d.imported = true
    local p = P46()            -- one-time import of the 4.6 notebook (ns.db.tames / ns.db.verified)
    if type(p) == "table" then
      local a = p.tames; if type(a) == "table" and next(d.seen) == nil then d.seen = a end
      local v = p.verified; if type(v) == "table" and next(d.verified) == nil then d.verified = v end
    end
  end
  return d
end
local function hunter() local _, c = A.Safe(_G.UnitClass, "player"); return c == "HUNTER" end
local function plevel() return A.Num(A.Safe(_G.UnitLevel, "player")) or 1 end
local function str(x) return type(x) == "string" and x ~= "" and not A.IsSecret(x) end
local function zoneName()
  local z = _G.GetRealZoneText and A.Safe(_G.GetRealZoneText)
  if not str(z) then z = _G.GetZoneText and A.Safe(_G.GetZoneText) end
  return str(z) and z or nil
end
local function D() ns.Load("cdata"); return ns.TameData end

-- what a unit is, if it looks like a tameable beast
function T.Read(unit)
  if not A.Yes(_G.UnitExists, unit) or A.Yes(_G.UnitIsPlayer, unit) or A.Yes(_G.UnitPlayerControlled, unit) then return nil end
  local ctype, fam, name, lv = A.Safe(_G.UnitCreatureType, unit), A.Safe(_G.UnitCreatureFamily, unit), A.Safe(_G.UnitName, unit), A.Safe(_G.UnitLevel, unit)
  if A.IsSecret(ctype) or A.IsSecret(fam) or A.IsSecret(name) or A.IsSecret(lv) then return nil end
  if not str(name) or not str(fam) then return nil end
  if type(ctype) == "string" and ctype ~= "Beast" then return nil end
  return { name = name, family = fam, level = (type(lv) == "number" and lv > 0) and lv or nil }
end

-- ---------- the bundled list ----------
local byName
local function index()
  if byName then return byName end
  byName = {}
  local t = D(); if not t then return byName end
  for id, r in pairs(t.beasts) do byName[r[1]] = byName[r[1]] or {}; table.insert(byName[r[1]], r) end
  return byName
end
-- "yes" (a source reports it tameable), "no" (sources say it can't be), "maybe" (community report only), nil (not in the list)
function T.Verdict(name)
  local list = index()[name]; if not list then return nil end
  local yes, no, maybe
  for _, r in ipairs(list) do
    local st = r[6]
    if st == 1 or st == 2 then yes = true elseif st == 3 or st == 4 then no = true else maybe = true end
  end
  return yes and "yes" or no and "no" or maybe and "maybe" or nil
end
function T.Note(name) local l = index()[name]; if l then for _, r in ipairs(l) do if r[7] then return r[7] end end end end
function T.Verified(name) return db().verified[name] end
function T.VerifiedCount() local n = 0; for _ in pairs(db().verified) do n = n + 1 end; return n end
function T.FamilySeen(name) for _, list in pairs(db().seen) do if type(list) == "table" then for _, e in pairs(list) do if type(e) == "table" and e.fam == name then return true end end end end return false end
function T.SeenNames() local s = {}; for _, list in pairs(db().seen) do if type(list) == "table" then for nm in pairs(list) do s[nm] = true end end end; return s end

-- can the current target be tamed? returns { title, tag, lines } or nil
function T.Target()
  local r = T.Read("target"); if not r then return nil end
  local v, note, lv = T.Verdict(r.name), T.Note(r.name), plevel()
  local lines = { "Family: " .. r.family }
  if note then lines[#lines + 1] = note end
  if v == "no" then lines[#lines + 1] = "Sources say this one can't be tamed."; return { title = r.name, tag = "Not tameable", lines = lines, bad = true } end
  if r.level and r.level > lv then lines[#lines + 1] = "Level " .. r.level .. ". Tame Beast needs a beast no higher than your level (" .. lv .. ")."; return { title = r.name, tag = "Too high", lines = lines, bad = true } end
  lines[#lines + 1] = (r.level and ("Level " .. r.level .. ". ") or "") .. (v == "yes" and "A source reports this one as tameable (unverified). " or "Mentor has no report on this one. ") .. "Try Tame Beast and keep it in sight while it channels."
  return { title = r.name, tag = v == "yes" and "Possible tame" or "Try it", lines = lines }
end

-- ---------- writing beasts down ----------
local function note(unit)
  if S.Get("tames", "notebook") == false then return end
  local r = T.Read(unit); if not r then return end
  local z = zoneName(); if not z then return end
  local seen = db().seen
  seen[z] = seen[z] or {}
  local e = seen[z][r.name]
  if not e then e = { fam = r.family, n = 0 }; seen[z][r.name] = e end
  e.fam = r.family; e.n = (e.n or 0) + 1
  local P = ns.Places
  if P and P.Here then
    local m, x, y = P.Here()
    if m and x and y then e.map, e.x, e.y = m, math.floor(x * 10 + .5) / 10, math.floor(y * 10 + .5) / 10 end
  end
  if r.level then e.lo = math.min(e.lo or r.level, r.level); e.hi = math.max(e.hi or r.level, r.level) end
end

-- beasts you have spotted, the current zone first
function T.Spotted()
  local here, zones = zoneName(), {}
  for z, list in pairs(db().seen) do
    local rows = {}
    for nm, e in pairs(list) do rows[#rows + 1] = { name = nm, fam = e.fam, lo = e.lo, hi = e.hi, n = e.n, map = e.map, x = e.x, y = e.y } end
    table.sort(rows, function(a, b) if (a.lo or 0) ~= (b.lo or 0) then return (a.lo or 0) < (b.lo or 0) end return a.name < b.name end)
    zones[#zones + 1] = { zone = z, rows = rows, here = (z == here) }
  end
  table.sort(zones, function(a, b) if a.here ~= b.here then return a.here end return a.zone < b.zone end)
  return zones
end
function T.Clear() db().seen = {} end

-- rows of the bundled list. view: "yes" (possible), "other" (blocked or unsure), "seen" (ones you spotted). Rows at or under your level first.
function T.Browse(famID, zoneText, view)
  local t = D(); local out = {}; if not t then return out end
  local seen = view == "seen" and T.SeenNames() or nil
  for id, r in pairs(t.beasts) do
    local isYes = (r[6] == 1 or r[6] == 2)
    local ok; if seen then ok = seen[r[1]] else ok = ((view == "yes") == isYes) end
    if ok and (not famID or r[2] == famID) and (not zoneText or (r[5] ~= "" and r[5]:find(zoneText, 1, true))) then
      out[#out + 1] = { id = id, name = r[1], fam = r[2], lo = r[3], hi = r[4], zone = r[5], st = r[6], req = r[7] }
    end
  end
  local lv = plevel()
  table.sort(out, function(a, b)
    local ua, ub = (a.lo or 0) <= lv, (b.lo or 0) <= lv
    if ua ~= ub then return ua end
    if (a.lo or 0) ~= (b.lo or 0) then return (a.lo or 0) < (b.lo or 0) end
    if a.name ~= b.name then return a.name < b.name end
    return a.id < b.id
  end)
  return out
end
function T.FamilyCounts()
  local t = D(); local counts, names = {}, {}; if not t then return counts, names end
  for _, r in pairs(t.beasts) do if (r[6] == 1 or r[6] == 2) and r[2] then counts[r[2]] = (counts[r[2]] or 0) + 1 end end
  for id, nm in pairs(t.families) do names[id] = nm end
  return counts, names
end

-- ---------- confirmed tames ----------
local pending
local function onTame(e, unit, _, spellID)
  if unit ~= "player" then return end
  local now = _G.GetTime and _G.GetTime() or 0
  if e == "UNIT_PET" then
    if pending and now - pending.t < 40 and A.Yes(_G.UnitExists, "pet") then
      local fam = A.Safe(_G.UnitCreatureFamily, "pet")
      local lv = A.Num(A.Safe(_G.UnitLevel, "pet"))
      local v = db().verified; local nm = pending.name
      v[nm] = { fam = str(fam) and fam or pending.fam, lvl = lv or pending.lvl, zone = zoneName() or "?", n = ((v[nm] or {}).n or 0) + 1 }
      pending = nil
      ns.Say("Mentor: noted that you tamed a " .. nm .. ". It now shows as confirmed in the beast list.")
    end
    return
  end
  if A.IsSecret(spellID) then return end
  if spellID == 1515 then local r = T.Read("target"); if r then pending = { name = r.name, fam = r.family, lvl = r.level, t = now } end end
end

-- plain text to send back so the list can be corrected
function T.NotesText()
  local d = db()
  local lines = { "Azeroth Mentor beast notes (build " .. tostring(ns.version or "?") .. ")" }
  for nm, e in pairs(d.verified) do lines[#lines + 1] = ("TAMED | %s | %s | level %s | %s"):format(nm, tostring(e.fam), tostring(e.lvl or "?"), tostring(e.zone)) end
  table.sort(lines)
  local seen = {}
  for zone, list in pairs(d.seen) do for nm, e in pairs(list) do seen[#seen + 1] = ("SEEN | %s | %s | %s | levels %s-%s"):format(nm, tostring(e.fam), zone, tostring(e.lo or "?"), tostring(e.hi or "?")) end end
  table.sort(seen)
  for _, l in ipairs(seen) do lines[#lines + 1] = l end
  return table.concat(lines, "\n")
end

-- ---------- tooltip ----------
ns.Tips.Add("unit", "tames", function(tt, _, out)
  if not hunter() or S.Get("tames", "tip") == false then return end
  local r = T.Read("mouseover"); if not r then return end
  if A.Yes(_G.UnitIsUnit, "mouseover", "pet") then return end
  local mine = A.Safe(_G.UnitCreatureFamily, "pet")
  if str(mine) and mine == r.family then ns.Tips.Line(out, "Mentor: " .. r.family .. " - same family as your pet", nil, .7, .7, .75); return end
  local v, lv = T.Verdict(r.name), plevel()
  if v == "no" then ns.Tips.Line(out, "Mentor: " .. r.family .. " - sources say this one can't be tamed", nil, 1, .45, .4)
  elseif r.level and r.level > lv then ns.Tips.Line(out, "Mentor: " .. r.family .. " (too high to tame yet, level " .. r.level .. ")", nil, 1, .6, .4)
  elseif v == "yes" then ns.Tips.Line(out, "Mentor: " .. r.family .. " - possible tame (source-reported)", nil, .4, 1, .5)
  elseif v == "maybe" then ns.Tips.Line(out, "Mentor: " .. r.family .. " - unconfirmed, try Tame Beast", nil, .9, .8, .4)
  else ns.Tips.Line(out, "Mentor: " .. r.family .. " - try Tame Beast", nil, .75, .75, .75) end
end)

-- ---------- window ----------
local win, view, famSel, zoneAll = nil, "target", nil, false
local STNAME = { [1] = "A game-cache flag says tameable.", [2] = "A Forever guide says tameable.", [3] = "Flag says tameable, but a restriction blocks it.", [4] = "A guide says it can't be tamed." }
local function lvlText(lo, hi) return lo and (hi and hi ~= lo and ("L" .. lo .. "-" .. hi) or ("L" .. lo)) or "L?" end
local function rows()
  local L = {}
  local lv = plevel()
  if view == "target" then
    local c = T.Target()
    if not c then L[#L + 1] = { head = "Your target" }; L[#L + 1] = { a = "Target a beast and this says whether you can tame it." }
    else
      L[#L + 1] = { head = c.title }; L[#L + 1] = { a = c.tag, b = c.bad and "|cffff7a6aNo|r" or "|cff6aff8aOK|r" }
      for _, l in ipairs(c.lines) do L[#L + 1] = { a = l } end
    end
    if lv < 10 then L[#L + 1] = { head = "Tame Beast comes later" }; L[#L + 1] = { a = "Hunters usually learn to tame at level 10, after a class quest. Until then, scout: beasts you spot are saved." } end
  elseif view == "spot" then
    local zones = T.Spotted()
    if #zones == 0 then L[#L + 1] = { a = "Nothing spotted yet. Target some beasts and they appear here." } end
    for _, z in ipairs(zones) do
      L[#L + 1] = { head = z.zone .. (z.here and "  (here)" or "") }
      for _, r in ipairs(z.rows) do
        local rr = r
        L[#L + 1] = { a = r.name, b = lvlText(r.lo, r.hi) .. "  " .. r.fam, tip = rr.map and "Click to be led to where you saw it." or nil,
          link = rr.map and function()
            local m = ns.Places and ns.Places.Here and ns.Places.Here()
            if m ~= rr.map then ns.Say("That one is in another zone. Go there first, then click it again."); return end
            ns.Places.Lead({ label = rr.name, map = rr.map, get = function() return rr.x, rr.y end })
          end or nil }
        if #L > 400 then break end
      end
    end
  else
    local counts, names = T.FamilyCounts()
    local list = T.Browse(famSel, (not zoneAll) and zoneName() or nil, view == "other" and "other" or "yes")
    if #list == 0 then L[#L + 1] = { a = (not zoneAll and zoneName()) and ("No beasts listed for " .. zoneName() .. " with these filters. Try All zones.") or "Nothing matches these filters." } end
    local mySeen = T.SeenNames()
    for i, r in ipairs(list) do
      if i > 150 then L[#L + 1] = { a = "... and " .. (#list - 150) .. " more. Narrow it with the filters below." }; break end
      local tip = (names[r.fam] or "Beast") .. (r.zone ~= "" and ("  -  " .. r.zone) or "") .. "\n" .. (STNAME[r.st] or "Community report only.") .. (r.req and ("\n" .. r.req) or "")
      local mark = T.Verified(r.name) and "  |cff6aff8aTamed|r" or (mySeen[r.name] and "  |cff9fd8ffSeen|r" or "")
      L[#L + 1] = { a = r.name .. mark, b = (r.lo and r.lo > lv and "|cffff7a6a" or "") .. lvlText(r.lo, r.hi) .. (r.lo and r.lo > lv and "|r" or "") .. "  " .. (names[r.fam] or ""), tip = tip }
    end
  end
  return L
end
function T.Paint()
  if not (win and win:IsShown()) then return end
  for _, b in ipairs(win.tabs) do b:SetSelected(b.key == view) end
  local counts, names = T.FamilyCounts()
  win.footBtns[1]:SetLabel(zoneAll and "All zones" or "This zone")
  win.footBtns[2]:SetLabel(famSel and (names[famSel] or "Family") or "All families")
  win.footBtns[1]:SetShown(view == "yes" or view == "other"); win.footBtns[2]:SetShown(view == "yes" or view == "other")
  local ok, L = pcall(rows)
  if not ok then ns.Err("tames rows", L); L = { { a = "Mentor could not build this page. The error was saved (Dev tools)." } } end
  win:Set(L, 0)
end
function T.Open(tab)
  if tab then view = tab end
  if not win then
    win = ns.LineWin.New({ key = "tames", title = "Beast notebook", banner = { icon = "Interface\\Icons\\Ability_Hunter_BeastTaming", noun = "beast", b = "Pets and what they teach", tint = { .67, .83, .45 } }, w = 520, rows = 14, aw = 250, empty = "Nothing to show.",
      tabs = { { "target", "Target" }, { "yes", "Possible" }, { "spot", "Spotted" }, { "other", "Not tameable" } },
      onTab = function(k) view = k; T.Paint() end,
      foot = { { "This zone", function() zoneAll = not zoneAll; T.Paint() end },
               { "All families", function()
                   local counts, names = T.FamilyCounts(); local ids = {}
                   for id in pairs(counts) do ids[#ids + 1] = id end
                   table.sort(ids, function(a, b) return (names[a] or "") < (names[b] or "") end)
                   local nxt
                   if not famSel then nxt = ids[1] else for i, id in ipairs(ids) do if id == famSel then nxt = ids[i + 1] end end end
                   famSel = nxt; T.Paint() end },
               { "Send my notes", function() ns.TestWin.Copy(T.NotesText()) end } } })
  end
  win:Show(); win:Raise(); T.Paint()
end
function T.Report()
  local d = db(); local seenN, zn = 0, 0
  for _, list in pairs(d.seen) do zn = zn + 1; for _ in pairs(list) do seenN = seenN + 1 end end
  local beasts = 0; local t = D(); if t then for _ in pairs(t.beasts) do beasts = beasts + 1 end end
  local c = T.Target()
  return ("Beast notebook: hunter %s, level %d, notebook %s, tooltip %s\nSpotted %d beasts in %d zones, confirmed tames %d\nBundled list: %d beasts (%s)\nTarget: %s"):format(
    hunter() and "yes" or "NO", plevel(), S.Get("tames", "notebook") == false and "off" or "on", S.Get("tames", "tip") == false and "off" or "on", seenN, zn, T.VerifiedCount(), beasts, t and t.build or "not loaded",
    c and (c.title .. ": " .. c.tag) or "none")
end
function T.Preview()
  ns.Preview.Show("tames", "Beast tooltip preview", function(p)
    p:Box(0, 0, 250, 66, .09, .09, .12, .96); p:Text(8, 6, "Rabid Forest Wolf", 1, 1, 1, 236); p:Text(8, 26, "Level 11 Beast", .8, .8, .8, 236); p:Text(8, 46, "Mentor: Wolf - possible tame (source-reported)", .4, 1, .5, 236)
  end)
end

-- ---------- listening ----------
local active, lastMouse = false, 0
function T.Apply()
  local on = ns.Modules.IsOn("tames") and hunter()
  if on and not active then
    active = true
    ns.Ev.On("PLAYER_TARGET_CHANGED", "tames", function() pcall(note, "target") end)
    ns.Ev.On("UPDATE_MOUSEOVER_UNIT", "tames", function()
      local now = _G.GetTime and _G.GetTime() or 0
      if now - lastMouse < 1 then return end; lastMouse = now
      pcall(note, "mouseover")
    end)
    for _, e in ipairs({ "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_START", "UNIT_PET" }) do ns.Ev.On(e, "tames", function(ev, unit, a, spellID) pcall(onTame, e, unit, a, spellID) end) end
  elseif not on and active then
    active = false
    for _, e in ipairs({ "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_START", "UNIT_PET" }) do ns.Ev.Off(e, "tames") end
  end
end
function T.OnLogin() T.Apply() end
function T.Status() return ("tames: hunter %s, listening %s, spotted zones %d, confirmed %d"):format(hunter() and "yes" or "no", active and "yes" or "no", (function() local n = 0; for _ in pairs(db().seen) do n = n + 1 end; return n end)(), T.VerifiedCount()) end

S.Define("tames", {
  { key = "notebook", default = true, kind = "check", class = "HUNTER", label = "Notebook", tip = "Write down beasts I see. Every beast you target or mouse over is saved with its family, level and zone, so the Spotted tab can list what you can tame and lead you back." },
  { key = "tip", default = true, kind = "check", class = "HUNTER", label = "Tame line", tip = "Tame line on beast tooltips. A \"Mentor:\" line on a beast's tooltip saying whether you can tame it." },
})
ns.Mark("Class/Tames")

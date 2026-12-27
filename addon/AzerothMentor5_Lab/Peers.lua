-- 5.0.681, the class book: every player in the group teaches it, whatever their class. ns.db.book[CLASS] = what players of that class did their damage with, at their level.
-- It is shared by all your characters, so a new character of any class starts with it; with the shipped ClassSeed it is the starting point until your own fights take over.
-- Lab Peers (5.0.679): learning from others of your class. After every fight the game's damage meter also tells what the rest of the group did, spell by spell.
-- For each group member of YOUR class within 4 levels of you, the lab adds up their damage and yours over the same fights. A spell they do a lot with and you hardly
-- use is a hint: the lab tries or tests it first. It never changes your rotation from this alone (they may have other gear or talents): your own fights decide.
local ns = AzerothMentor5NS.L4
local P = {}
ns.LabPeers = P
local function L() return ns.db and ns.db.dmgLab end
local function cln(v) return ns.SafeValue(v) end
local base
local function short(n) return n:match("^([^-]+)") or n end
-- running totals of everyone of your class: { me = { done, sp }, [name] = { done, sp } }
local function read()
  local M, E = _G.C_DamageMeter, _G.Enum
  local ST, T = E and E.DamageMeterSessionType, E and E.DamageMeterType
  if not (M and M.GetCombatSessionFromType and M.GetCombatSessionSourceFromType and ST and ST.Overall ~= nil and T and T.DamageDone ~= nil) then return nil end
  if _G.InCombatLockdown and _G.InCombatLockdown() then return nil end
  local _, cls = _G.UnitClass("player")
  local ok, s = pcall(M.GetCombatSessionFromType, ST.Overall, T.DamageDone)
  if not ok or type(s) ~= "table" or type(s.combatSources) ~= "table" then return nil end
  local out = {}
  for i = 1, math.min(#s.combatSources, 40) do
    local e = s.combatSources[i]
    local nm, g, amt = cln(e.name), cln(e.sourceGUID), ns.Number(e.totalAmount)
    local mine = cln(e.isLocalPlayer) == true
    local ec = cln(e.classFilename)
    if type(nm) == "string" and nm ~= "" and g and amt and (mine or (type(ec) == "string" and ec ~= "")) then
      local r = { done = amt, sp = {}, cls = mine and cls or ec }
      local okD, d = pcall(M.GetCombatSessionSourceFromType, ST.Overall, T.DamageDone, g)
      if okD and type(d) == "table" and type(d.combatSpells) == "table" then
        for k = 1, math.min(#d.combatSpells, 150) do
          local x = d.combatSpells[k]; local id, v, pet = ns.Number(x.spellID), ns.Number(x.totalAmount), cln(x.creatureName)
          local sn = id and _G.C_Spell and ns.Pcall(_G.C_Spell.GetSpellName, id)
          if type(sn) == "string" and v and v > 0 then if type(pet) == "string" and pet ~= "" then sn = "Pet" end r.sp[sn] = (r.sp[sn] or 0) + v end
        end
      end
      out[mine and "me" or short(nm)] = r
    end
  end
  return out.me and out or nil
end
local function diff(a, b)
  if not (a and b) or b.done <= a.done then return nil end
  local o = { done = b.done - a.done, sp = {} }
  for k, v in pairs(b.sp) do local d = v - (a.sp[k] or 0); if d > 0 then o.sp[k] = d end end
  return o
end
local function levelOf(name)
  for _, u in ipairs({ "party1", "party2", "party3", "party4" }) do
    local n = ns.Pcall(_G.UnitName, u); if type(cln(n)) == "string" and short(n) == name then return ns.Number(ns.Pcall(_G.UnitLevel, u)) end
  end
end
function P.Base() base = read() or base end
function P.After()
  local l = L(); local now = read(); if not (l and now) then return end
  local old = base; base = now
  if not old then return end
  local me = diff(old.me, now.me); if not me then return end
  local mylv = ns.Number(ns.Pcall(_G.UnitLevel, "player")) or 0
  l.peers = l.peers or {}
  P.Book(_G.UnitGUID and tostring(ns.Pcall(_G.UnitGUID, "player")), now.me.cls, mylv, me)
  for name, r in pairs(now) do if name ~= "me" and old[name] then local d = diff(old[name], r); local lv = d and levelOf(name); if lv and lv > 0 then P.Book(name, r.cls, lv, d) end end end
  for name, r in pairs(now) do if name == "me" or r.cls == now.me.cls then
    local d = name ~= "me" and old[name] and diff(old[name], r)
    local lv = d and levelOf(name)
    if d and lv and lv > 0 and math.abs(lv - mylv) <= 4 then
      local e = l.peers[name]
      if not e then
        local n, oldest = 0, nil; for k, v in pairs(l.peers) do n = n + 1; if not oldest or (v.t or 0) < (l.peers[oldest].t or 0) then oldest = k end end
        if n >= 6 then l.peers[oldest] = nil end
        e = { n = 0, done = 0, sp = {}, mdone = 0, msp = {} }; l.peers[name] = e
      end
      e.n, e.lv, e.mlv, e.t = e.n + 1, lv, mylv, _G.time and _G.time() or 0
      e.done, e.mdone = e.done + d.done, e.mdone + me.done
      for k, v in pairs(d.sp) do e.sp[k] = (e.sp[k] or 0) + v end
      for k, v in pairs(me.sp) do e.msp[k] = (e.msp[k] or 0) + v end
      if e.n >= 80 then      -- the newest fights count most: everything older is halved now and then
        e.n, e.done, e.mdone = 40, e.done / 2, e.mdone / 2
        for k, v in pairs(e.sp) do e.sp[k] = v / 2 end for k, v in pairs(e.msp) do e.msp[k] = v / 2 end
      end
    end
  end end
end
-- one player's fight goes into the book of their class: one page per player and ten levels, at most 24 pages a class (the least used goes first), 14 spells a page
function P.Book(who, cls, lv, d)
  if not (ns.db and who and cls and lv and lv > 0 and d) then return end
  local b = ns.db.book or {}; ns.db.book = b; local c = b[cls] or {}; b[cls] = c
  local k = who .. ":" .. math.floor(lv / 10)
  local e = c[k]
  if not e then
    local n, low = 0, nil; for x, v in pairs(c) do n = n + 1; if not low or (v.n or 0) < (c[low].n or 0) then low = x end end
    if n >= 24 then c[low] = nil end
    e = { n = 0, done = 0, sp = {} }; c[k] = e
  end
  e.n, e.lv, e.done = e.n + 1, lv, e.done + d.done
  for sp, v in pairs(d.sp) do e.sp[sp] = (e.sp[sp] or 0) + v end
  local n, low = 0, nil; for sp, v in pairs(e.sp) do n = n + 1; if not low or v < e.sp[low] then low = sp end end
  if n > 14 then e.sp[low] = nil end
  if e.n >= 200 then e.n, e.done = 100, e.done / 2; for sp, v in pairs(e.sp) do e.sp[sp] = v / 2 end end
end
-- the starting point for a class at a level: { { spell, share } ... } most damage first, and how many players and fights it rests on. Players within 10 levels, the nearest count most.
function P.Start(cls, lv)
  local sum, w0, players, nf = {}, 0, 0, 0
  local function add(e)
    local gap = math.abs((e.lv or 0) - lv)
    if gap <= 10 and (e.done or 0) > 0 and (e.n or 0) >= 3 then
      local w = math.min(e.n, 30) * (1 - gap / 12); w0 = w0 + w; players = players + 1; nf = nf + e.n
      for sp, v in pairs(e.sp) do if sp ~= "Pet" then sum[sp] = (sum[sp] or 0) + w * v / e.done end end
    end
  end
  for _, e in ipairs(ns.ClassSeed and ns.ClassSeed[cls] or {}) do add(e) end
  for _, e in pairs(ns.db and ns.db.book and ns.db.book[cls] or {}) do add(e) end
  local out = {}
  if w0 > 0 then for sp, v in pairs(sum) do out[#out + 1] = { sp, v / w0 } end end
  table.sort(out, function(x, y) if x[2] ~= y[2] then return x[2] > y[2] end return x[1] < y[1] end)
  return out, players, nf
end
local function mineNow() local _, c = _G.UnitClass("player"); return c, ns.Number(ns.Pcall(_G.UnitLevel, "player")) or 1 end
local function known(sp) local n = AzerothMentor5NS.NP; local A = n and n.API; if A and A.Known then return A.Known(sp) and true or false end return false end
-- spells others of your class do at least 8% of their damage with, and you less than a third of that share, over 5 or more shared fights; only ones you know
function P.Hints()
  local l, by, out = L(), {}, {}
  for name, e in pairs(l and l.peers or {}) do
    if (e.n or 0) >= 5 and e.done > 0 and e.mdone > 0 then
      for sp, v in pairs(e.sp) do
        local a, b = v / e.done, (e.msp[sp] or 0) / e.mdone
        if sp ~= "Pet" and sp ~= "Attack" and sp ~= "Shoot" and a >= .08 and b < a / 3 and known(sp) and (not by[sp] or a > by[sp].share) then by[sp] = { spell = sp, who = name, share = a, mine = b, n = e.n } end
      end
    end
  end
  -- the class book: a spell players of this class do a lot with, that you know and have hardly cast
  local cls, lv = mineNow()
  local ok, st, pl = pcall(P.Start, cls, lv)
  if ok then for _, x in ipairs(st) do
    local sp, t = x[1], l and l.tally and l.tally[x[1]]
    if x[2] >= .08 and not by[sp] and sp ~= "Attack" and sp ~= "Auto Shot" and sp ~= "Shoot" and known(sp) and (not t or (t.c or 0) < 10) then by[sp] = { spell = sp, who = pl == 1 and "a player" or (pl .. " players"), share = x[2], mine = 0, book = true } end
  end end
  for _, h in pairs(by) do out[#out + 1] = h end
  table.sort(out, function(x, y) if x.share ~= y.share then return x.share > y.share end return x.spell < y.spell end)
  return out
end
function P.Lines()
  local l, o = L(), {}
  local m = l and l.mt
  if m then o[#o + 1] = ("Damage meter: read for %d fights (%d from the totals before and after), no numbers for %d."):format(m.ok + m.ba, m.ba, m.no) end
  local names = {}; for k in pairs(l and l.peers or {}) do names[#names + 1] = k end; table.sort(names)
  for _, k in ipairs(names) do
    local e = l.peers[k]
    if e.mdone > 0 and e.done > 0 then
      local r = e.done / e.mdone
      o[#o + 1] = ("%s (level %d), %d fights together: %s."):format(k, e.lv or 0, e.n, math.abs(r - 1) < .05 and "about even with you" or r > 1 and ("%.0f%% more damage than you"):format((r - 1) * 100) or ("%.0f%% less damage than you"):format((1 - r) * 100))
    end
  end
  do local cls, lv = mineNow(); local ok, st, pl, nf = pcall(P.Start, cls, lv)
    if ok and #st > 0 then
      local t = {}; for i = 1, math.min(6, #st) do t[i] = ("%s %.0f%%"):format(st[i][1], st[i][2] * 100) end
      o[#o + 1] = ("Starting point for your class near level %d, from %d %s and %d fights: %s."):format(lv, pl, pl == 1 and "player" or "players", nf, table.concat(t, ", "))
    end
    local bk = {}; for c, b in pairs(ns.db and ns.db.book or {}) do local n = 0; for _ in pairs(b) do n = n + 1 end; bk[#bk + 1] = ((_G.LOCALIZED_CLASS_NAMES_MALE and _G.LOCALIZED_CLASS_NAMES_MALE[c]) or c) .. " " .. n end
    table.sort(bk); if #bk > 0 then o[#o + 1] = "Class book, learned from everyone you grouped with (players per class): " .. table.concat(bk, ", ") .. "." end
  end
  for _, h in ipairs(P.Hints()) do o[#o + 1] = ("Hint: %s is %.0f%% of the damage of %s and %.0f%% of yours. The lab tries or tests it first."):format(h.spell, h.share * 100, h.who, h.mine * 100) end
  if #names == 0 then o[#o + 1] = "Nobody of your class yet. Play in a group with one within 4 levels of you and the lab learns from them too." end
  return o
end
AzerothMentor5NS.Mark("Lab/Peers")

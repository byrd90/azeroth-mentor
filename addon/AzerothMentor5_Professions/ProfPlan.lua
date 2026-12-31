-- Profession planner: from your skill to the next trainer step, in one list. What to craft (how many, and what it costs), then the shopping list: what you still lack, what each costs
-- (vendor price, or your own Auction House scan), where to buy it (click for an arrow to the nearest vendor), and the total against your gold. Advice only: it never buys or crafts.
-- It follows the Forever leveling route of the Professions guide; prices it does not know are shown as unknown, never guessed. Events are listened to only while the window is open.
local ns = AzerothMentor5NS

-- ==================== the cheapest route ====================
do
-- The cheapest route (5.0.701, an idea from Tamsin): the leveling route of a profession, picked by what the materials cost today instead of the fixed guide.
-- Every recipe of both guides knows when it turns yellow, green and grey, so the number of crafts for one skill point is known at every skill: 1 while orange, then (grey - yellow) / (grey - skill).
-- For each skill point the cheapest recipe wins; switching recipes costs a little, so the route does not jump around. Prices: vendor, your own Auction House scan, or Auctionator / TSM.
-- The result takes the place of the guide's steps, so the Planner, the Professions page, the shopping list and the recipe tags all follow it. Nothing runs by itself: it is worked out when someone asks.
local R = {}
ns.ProfRoute = R
local S, A = ns.Settings, ns.Api
local CLOTH = { ["Linen Cloth"] = 2589, ["Wool Cloth"] = 2592, ["Silk Cloth"] = 4306, ["Mageweave Cloth"] = 4338, ["Runecloth"] = 14047 }
R.CLOTH = CLOTH
function R.Mode() return S.Get("profplan", "route") == "cheap" and "cheap" or "guide" end
local function addonPrice(id)
  local v
  if _G.Auctionator and _G.Auctionator.API and _G.Auctionator.API.v1 then local ok, r = pcall(_G.Auctionator.API.v1.GetAuctionPriceByItemID, "AzerothMentor5", id); if ok then v = tonumber(r) end end
  if not v and _G.TSM_API and _G.TSM_API.GetCustomPriceValue then local ok, r = pcall(_G.TSM_API.GetCustomPriceValue, "DBMarket", "i:" .. id); if ok then v = tonumber(r) end end
  return v and v > 0 and v or nil
end
-- 5.0.704 Legacy perks (asked for by Tam): Working Overtime (skill-up chance +4% a point) and Bartering (vendor prices -5% a point).
-- The points are read from the game's own Legacy tree; where that cannot be read, from the perk's own text, or from the number you set yourself (Planner settings > Legacy).
-- The chance is counted as a share of the normal chance (25% becomes 30% with five points). Orange is always one craft, one point.
local PL = { got = nil }
ns.ProfLegacy = PL
local WANT = { wo = { name = "Working Overtime", id = 1225451, max = 5 }, ba = { name = "Bartering", max = 2 }, ds = { name = "Dedicated Study", max = 1 } }
local function spellName(id) if not id then return nil end local C = _G.C_Spell; local v = C and C.GetSpellName and A.Safe(C.GetSpellName, id) or (ns.Api.Old.GetSpellInfo and A.Safe(ns.Api.Old.GetSpellInfo, id)); return type(v) == "string" and not A.IsSecret(v) and v or nil end
local function scan()
  local out, T = { how = "not found" }, _G.C_Traits
  if T and T.GetConfigInfo and T.GetTreeNodes and T.GetNodeInfo and T.GetEntryInfo and T.GetDefinitionInfo then
    local ids, seen = {}, {}
    local function cid(v) v = A.Num(v); if v and v > 0 and not seen[v] then seen[v] = true; ids[#ids + 1] = v end end
    local lf = _G.LegacySystemFrame
    if type(lf) == "table" then for _, o in ipairs({ lf, lf.TalentsFrame or false, lf.TalentFrame or false }) do if type(o) == "table" and type(o.GetConfigID) == "function" then cid((A.Safe(o.GetConfigID, o))) end end end
    if T.GetConfigIDBySystemID then for i = 1, 60 do cid((A.Safe(T.GetConfigIDBySystemID, i))) end end
    out.configs = #ids
    for _, c in ipairs(ids) do
      local info = A.Safe(T.GetConfigInfo, c)
      for _, tid in ipairs(type(info) == "table" and type(info.treeIDs) == "table" and info.treeIDs or {}) do
        for _, nid in ipairs(A.Safe(T.GetTreeNodes, tid) or {}) do
          local ni = A.Safe(T.GetNodeInfo, c, nid)
          local eid = type(ni) == "table" and ((ni.activeEntry and ni.activeEntry.entryID) or (type(ni.entryIDs) == "table" and ni.entryIDs[1]))
          local ei = eid and A.Safe(T.GetEntryInfo, c, eid); local de = type(ei) == "table" and ei.definitionID and A.Safe(T.GetDefinitionInfo, ei.definitionID)
          if type(de) == "table" then
            local nm = type(de.overrideName) == "string" and de.overrideName ~= "" and de.overrideName or spellName(de.spellID)
            for k, w in pairs(WANT) do if nm == w.name or (w.id and de.spellID == w.id) then out[k] = math.min(w.max, A.Num(ni.activeRank) or A.Num(ni.currentRank) or A.Num(ni.ranksPurchased) or 0); out.how = "Legacy tree" end end
          end
        end
      end
      if out.wo then break end
    end
  end
  if not out.wo then      -- the perk's own text names the percent of your points
    local has = _G.IsPlayerSpell and A.Safe(_G.IsPlayerSpell, WANT.wo.id); if has ~= nil and not A.IsSecret(has) and has == true then
      local d = _G.C_Spell and _G.C_Spell.GetSpellDescription and A.Safe(_G.C_Spell.GetSpellDescription, WANT.wo.id); local pc = type(d) == "string" and not A.IsSecret(d) and tonumber(d:match("(%d+)%%"))
      if pc then out.wo = math.max(0, math.min(5, math.floor(pc / 4 + .5))); out.how = "perk text" end
    end
  end
  return out
end
function PL.Rank(k)      -- points in a perk, or nil when nobody knows
  if k == "wo" then local v = S.Get("profplan", "legacy"); if v and v ~= "auto" then return tonumber(v) or 0 end end
  if not PL.got then
    PL.got = scan()
    if not PL.heard then PL.heard = true
      local function dirty() PL.got = nil; PL.adv = nil; R.Dirty(); if ns.ProfPlan and ns.ProfPlan.Refresh then ns.ProfPlan.Refresh() end end
      for _, e in ipairs({ "TRAIT_CONFIG_UPDATED", "TRAIT_NODE_CHANGED" }) do ns.Ev.On(e, "proflegacy", function() ns.Ev.Coalesce("proflegacy", 1, dirty) end) end
    end
  end
  return PL.got[k]
end
function PL.Mult() return PL.over or (1 + .04 * (PL.Rank("wo") or 0)) end
function PL.Vendor(c) return c * (1 - .05 * (PL.Rank("ba") or 0)) end
-- how many crafts a step takes with your points, against without (only the part that is not orange gets shorter)
function PL.Crafts(st, from)
  local n = st.n * (st.t - from) / math.max(1, st.t - st.f); local m = PL.Mult(); if st.leg or m <= 1 then return n end
  if st.y and st.gr then
    local a, b = 0, 0; for s = from, st.t - 1 do local t = R.Tries(st, s, 1) or 4; a = a + t; b = b + math.max(1, t / m) end
    return a > 0 and math.max(st.t - from, n * b / a) or n
  end
  return math.max(st.t - from, n / m)
end
local function crafts(steps, from, m) local old, n = PL.over, 0; PL.over = m; for _, st in ipairs(steps or {}) do if not st.train and st.n ~= 1 and st.t > from then n = n + math.ceil(PL.Crafts(st, math.max(from, st.f)) - 1e-6) end end PL.over = old; return n end
local function costAt(steps, from, m) local old = PL.over; PL.over = m; local c, none = R.Cost(steps, from, 300); PL.over = old; return c, none end
-- the guide with your points: a lower recipe stays worth making a few skill levels longer (until its chance is what the guide leaves it at), unless the next one is cheaper by then
function PL.Stretch(guide)
  local m = PL.Mult(); if m <= 1 then return guide end
  local out, any = {}, false; for i, st in ipairs(guide) do out[i] = st end
  local function plain(st) return st and st.r and st.n ~= 1 and st.y and st.gr and not ns.Professions.Bolt(st.r) end
  for i = 1, #out - 1 do local a, b = out[i], out[i + 1]
    if plain(a) and plain(b) and a.t > a.y and b.f == a.t then
      local to = math.min(math.floor(a.gr - (a.gr - a.t) / m), b.t - 1); local ca, cb = R.Craft(a), R.Craft(b)
      if to > a.t and not (ca and cb and ca * (R.Tries(a, a.t) or 9) >= cb * (R.Tries(b, a.t) or 9)) then
        local x, y = {}, {}; for k, v in pairs(a) do x[k] = v end; for k, v in pairs(b) do y[k] = v end
        local n = PL.Crafts(a, a.f); for q = a.t, to - 1 do n = n + (R.Tries(a, q) or 4) end
        x.n, x.t, x.was, x.nextR, x.leg = math.max(2, math.ceil(n)), to, a.t, b.r, true; y.n, y.f, y.leg = math.max(2, math.ceil(PL.Crafts(b, to))), to, true
        out[i], out[i + 1], any = x, y, true
      end
    end
  end
  return any and out or guide
end
-- what your points change from your skill on: { rank, saved (crafts), copper, act, tip }
function PL.Advice(key, skill)
  local g = ns.ProfData and ns.ProfData[key]; if not (g and g.guide and skill) then return nil end
  local rank = PL.Rank("wo"); local ps = AzerothMentor5DB.m and AzerothMentor5DB.m.ahScan and AzerothMentor5DB.m.ahScan.t or 0
  local id = table.concat({ key, skill, tostring(rank), R.Mode(), ps }, ":"); PL.adv = PL.adv or {}; if PL.adv.id == id then return PL.adv.v end
  local on = (rank or 0) > 0; local m = 1 + .04 * (on and rank or 5); local o = { rank = rank }
  local base, now = g.guide, on and g.steps or g.guide
  if on and g.cheap then PL.over = 1; local ok, b = pcall(R.Build, key); PL.over = nil; if ok and b then base = b end end      -- the cheapest route you would get without the points
  local function plainSteps(l) for _, st in ipairs(l) do if st.leg then return false end end return true end
  o.saved = crafts(base, skill, 1) - crafts(now, skill, m)
  if base == g.guide or not plainSteps(base) then local a, na = costAt(base, skill, 1); local b, nb = costAt(now, skill, m); if na == 0 and nb == 0 and a > b then o.copper = math.floor(a - b) end end
  if on and g.cheap then
    local function at(l, q) for _, st in ipairs(l) do if st.r and st.n ~= 1 and q >= st.f and q < st.t then return st end end end
    for q = skill, 299 do local a, b = at(now, q), at(base, q)
      if a and b and a.r ~= b.r then local e = q; while e < 300 do local x, y = at(now, e), at(base, e); if not (x and y and x.r == a.r and y.r ~= a.r) then break end e = e + 1 end
        o.act = ("make %s, %d to %d"):format(a.r, q, e); o.actB = "not " .. b.r; o.tip = ("Without your Legacy points the cheapest there would be %s."):format(b.r); break end
    end
  elseif on then
    for _, st in ipairs(now) do if st.was and st.t > skill then o.act = ("stay on %s to %d"):format(st.r, st.t); o.actB = "guide: " .. st.was
      o.tip = ("With %d/5 in Working Overtime it still gives points well until %d. Without it you would change to %s at %d. The steps and the shopping list follow this."):format(rank, st.t, st.nextR, st.was); break end end
  end
  PL.adv = { id = id, v = o }; return o
end
-- Dedicated Study: one free point in your lowest profession every 23 hours
function PL.Study()
  if (PL.Rank("ds") or 0) < 1 then return false end
  local C = _G.C_Spell; local cd = C and C.GetSpellCooldown and A.Safe(C.GetSpellCooldown, "Dedicated Study"); if type(cd) ~= "table" then return false end
  local d = A.Num(cd.duration); return d ~= nil and d < 2
end
-- the lines every page shows: { { a, b, tip } }
function PL.Lines(key, skill)
  local o = PL.Advice(key, skill); local L = {}; if not o then return L end
  local function money(c) return A.Money(c, "colour") end
  local sv = o.saved > 0 and ("%d fewer crafts"):format(o.saved) or o.copper and ("saves " .. money(o.copper)) or nil
  local tip = { "Legacy points", "Working Overtime: +4% skill-up chance a point, counted as a share of the normal chance. Orange recipes always give a point.", o.copper and ("Saves about " .. money(o.copper) .. " from here to 300.") or nil }
  tip[#tip + 1] = "Click to set your points by hand."
  if (o.rank or 0) > 0 then
    L[1] = { a = ("|cffffd24dLegacy|r  Working Overtime %d/5"):format(o.rank), b = sv and ("|cff60d060" .. sv .. "|r") or "|cffa0a0a0counted|r", tip = tip }
    if o.act then L[#L + 1] = { a = "|cff60d060Do:|r " .. o.act, b = "|cffa0a0a0" .. o.actB .. "|r", act = true, tip = { "Because of your Legacy points", o.tip } } end
  elseif o.rank == 0 and sv then
    L[1] = { a = "|cffffd24dLegacy|r  Working Overtime 0/5", b = "|cffffd24d5/5: " .. sv .. "|r", tip = tip }
    L[2] = { a = "|cff60d060Do:|r put Legacy points there first", act = true, tip = tip }
  elseif not o.rank then L[1] = { a = "|cffffd24dLegacy|r  your points are not known", b = "|cff66aaffset them|r", tip = tip } end
  if PL.Study() then L[#L + 1] = { a = "|cff60d060Do:|r cast Dedicated Study", b = "|cff60d060+1 skill|r", act = true, tip = { "Dedicated Study", "Ready. One free point in your lowest profession, every 23 hours." } } end
  return L
end
function PL.Report()
  PL.got = nil; PL.Rank("ds"); local g = PL.got or scan()
  local L = { ("Legacy check: Working Overtime %s, Bartering %s, Dedicated Study %s, read from %s, %s trees looked at, set by hand %s, chance x%.2f"):format(tostring(g.wo), tostring(g.ba), tostring(g.ds), g.how, tostring(g.configs), tostring(S.Get("profplan", "legacy")), PL.Mult()) }
  for _, h in ipairs(ns.Professions.Have()) do for _, x in ipairs(PL.Lines(h.key, h.rank)) do L[#L + 1] = "  " .. h.name .. ": " .. x.a .. "  " .. tostring(x.b or "") end end
  return table.concat(L, "\n")
end
-- one item: copper and where that price is from ("vendor" / "auction"), the lower of the two; nil when nobody knows
function R.Unit(id, name)
  id = id or CLOTH[name]; local v = ns.Professions.VendorCost(id, name); if v then v = PL.Vendor(v) end; local a
  if id then a = ns.Prices and ns.Prices.Own and tonumber((ns.Prices.Own(id))) or addonPrice(id) end
  if v and (not a or v <= a) then return v, "vendor" end
  if a then return a, "auction" end
end
function R.HasPrices() return (ns.Prices and ns.Prices.Count and ns.Prices.Count() > 0) or (ns.Prices and ns.Prices.HasOther and ns.Prices.HasOther()) or false end
-- materials of one craft: copper, or nil when one of them has no price. A bolt costs its cloth, or the bolt itself where that is cheaper.
function R.Craft(st, memo)
  if memo and memo[st] ~= nil then return memo[st] or nil end
  local c = 0
  for _, r in ipairs(st.re or {}) do
    local b = ns.Professions.Bolt(r[1]); local u = R.Unit(r[3], r[1])
    if b then local cu = R.Unit(nil, b[2]); if cu then cu = cu * b[3]; if not u or cu < u then u = cu end end end
    if not u then c = nil; break end
    c = c + u * r[2]
  end
  if memo then memo[st] = c or false end
  return c
end
-- crafts for the skill point after `s` (nil once it is grey)
function R.Tries(st, s, m) if not (st.y and st.gr) then return 1 end if s >= st.gr then return nil end return math.max(1, (st.gr - st.y) / math.max(1, st.gr - s) / (m or PL.Mult())) end
-- what a list of steps costs from one skill to another: copper, how many skill points have no price
function R.Cost(steps, from, to)
  local sum, none, memo = 0, 0, {}
  for _, st in ipairs(steps or {}) do if not st.train then
    local c = R.Craft(st, memo)
    if st.n == 1 then if st.t > from and st.f < to then if c then sum = sum + c end end
    else for s = math.max(from, st.f), math.min(to, st.t) - 1 do if c then sum = sum + c * (R.Tries(st, s) or 4) else none = none + 1 end end end
  end end
  return math.floor(sum + .5), none
end

local function known(prof)      -- the recipes this character has (read when a profession window was open)
  local d = AzerothMentor5DB and AzerothMentor5DB.m and AzerothMentor5DB.m.crafts; d = d and d[prof]; local out = {}
  if d and d.by and _G.UnitGUID then local me = A.Safe(_G.UnitGUID, "player"); if type(me) == "string" and not A.IsSecret(me) and me ~= d.by then return out end end
  for _, r in ipairs(d and d.list or {}) do if r.name then out[r.name] = true end end
  return out
end
function R.Build(key)      -- the cheapest steps, or nil (no prices: the guide stays)
  local g = ns.ProfData[key]; local guide = g and g.guide; if not (guide and g.routes and R.HasPrices()) then return nil end
  local have, pool, by, memo = known(g.name), {}, {}, {}
  local mine = {}; for _, st in ipairs(guide) do if st.r then mine[st.r] = true end end
  local lo, hi = 300, 0
  for _, route in pairs(g.routes) do for _, st in ipairs(route) do if st.r and st.n ~= 1 then
    if route == guide then lo, hi = math.min(lo, st.f), math.max(hi, st.t) end
    local e = by[st.r]
    if e then e.from = math.min(e.from, st.f)
    elseif not ns.Professions.Bolt(st.r) then
      -- a recipe that must be found or bought: only when you know it, or when your own guide uses it too
      if have[st.r] or st.learn ~= "pattern" or mine[st.r] then local c = R.Craft(st, memo); if c then e = { st = st, from = st.f, cost = c }; by[st.r] = e; pool[#pool + 1] = e end end
    end
  end end end
  if hi <= lo then return nil end
  for _, e in ipairs(pool) do if have[e.st.r] then e.from = 1 end end
  table.sort(pool, function(a, b) return a.st.r < b.st.r end)
  -- the guide's own step at a skill: bolts (needed for what follows) and one-time tools stay where the guide has them; it also fills in where nothing has a price
  local own, fix = {}, {}
  for _, st in ipairs(guide) do if st.r and st.n ~= 1 then for s = st.f, st.t - 1 do own[s] = st; if ns.Professions.Bolt(st.r) then fix[s] = true end end end end
  local best, pick = { [hi] = {} }, {}      -- from the top down: the cost from here to the end when recipe i makes this point
  local nextMin, nextI = 0, nil
  for s = hi - 1, lo, -1 do
    local row, pk, mn, mi = {}, {}, nil, nil
    if not fix[s] then for i, e in ipairs(pool) do
      local t = s >= e.from and R.Tries(e.st, s)
      if t and t <= 3.5 then
        local stay = best[s + 1][i]; local go = nextMin + e.cost
        if nextI == nil then go = nextMin end
        local c; if stay and stay <= go then c, pk[i] = stay, i else c, pk[i] = go, nextI end
        c = c + e.cost * t; row[i] = c; if not mn or c < mn then mn, mi = c, i end
      end
    end end
    best[s], pick[s] = row, pk; if mn then nextMin, nextI = mn, mi else nextI = nil; best[s] = {} end
    pick[s].first = mi
  end
  -- walk it: one segment per run of the same recipe, cut where a trainer has to be visited
  local cuts = {}; for _, st in ipairs(guide) do if st.train then cuts[st.at] = st end end
  local out, seg, cur = {}, nil, nil
  local tools = {}; for _, st in ipairs(guide) do if st.r and st.n == 1 then tools[#tools + 1] = st end end
  local function close(s) if seg then local n = 0; for q = seg.f, s - 1 do n = n + (R.Tries(seg.base, q) or 4) end; if s > seg.f then local st = {}; for k, v in pairs(seg.base) do st[k] = v end; st.f, st.t, st.n, st.leg = seg.f, s, math.max(2, math.ceil(n)), true; out[#out + 1] = st end seg = nil end end
  for s = lo, hi - 1 do
    if cuts[s] then close(s); out[#out + 1] = cuts[s]; cuts[s] = nil end
    for i = #tools, 1, -1 do if tools[i].f <= s then close(s); out[#out + 1] = tools[i]; table.remove(tools, i) end end
    local p = pick[s]; if not (cur and best[s][cur]) then cur = p.first end
    local st = cur and best[s][cur] and pool[cur].st or own[s]
    if st then if not seg or seg.base ~= st then close(s); seg = { base = st, f = s } end end
    cur = cur and p[cur] or nil
  end
  close(hi)
  for at, st in pairs(cuts) do if at >= hi then out[#out + 1] = st end end
  local a, na = R.Cost(guide, lo, hi); local b, nb = R.Cost(out, lo, hi); if nb > na or (nb == na and b > a) then return guide end      -- never dearer than the guide
  return out
end
-- put the right steps in place. Called whenever the profession data is asked for; it only works again when the choice, the prices or the known recipes changed
local sig
function R.Dirty() sig = nil end
function R.Check(D)
  if R.busy then return end
  local m = R.Mode(); local db = AzerothMentor5DB and AzerothMentor5DB.m or {}; local n = 0
  if m == "cheap" then for _, d in pairs(type(db.crafts) == "table" and db.crafts or {}) do if type(d) == "table" and type(d.list) == "table" then n = n + #d.list end end end
  local t = m == "cheap" and db.ahScan and db.ahScan.t or 0
  local w = PL.Mult()
  if sig and sig[1] == m and sig[2] == n and sig[3] == t and sig[4] == w then return end
  sig = { m, n, t, w }; R.busy = true
  for key, g in pairs(D) do if type(g) == "table" and g.routes and g.guide then
    local ok, st = true, nil; if m == "cheap" then ok, st = pcall(R.Build, key); if not ok then ns.Err("cheapest route " .. key, st); st = nil end end
    if not st and w > 1 then local ok2, v = pcall(PL.Stretch, g.guide); if ok2 then g.steps = v else ns.Err("legacy route " .. key, v); g.steps = g.guide end else g.steps = st or g.guide end; g.cheap = st ~= nil
  end end
  R.busy = nil
end
-- how much the cheapest route saves from your skill to the end: copper (nil when it cannot be compared)
function R.Saves(key, skill)
  local g = ns.ProfData[key]; if not (g and g.guide and R.HasPrices()) then return nil end
  local c = g.cheap and g.steps; if not c then local ok, st = pcall(R.Build, key); c = ok and st end; if not c then return nil end
  local a, na = R.Cost(g.guide, skill, 300); local b, nb = R.Cost(c, skill, 300)
  if na > 0 or nb > 0 then return nil, na, nb end
  return a - b
end
function R.Report()
  local L = { "Cheapest route check: " .. R.Mode() .. ", prices " .. tostring(ns.Prices and ns.Prices.Count and ns.Prices.Count()) .. ", price addon " .. tostring(ns.Prices and ns.Prices.HasOther and ns.Prices.HasOther()) }
  for _, h in ipairs(ns.Professions.Have()) do local g = ns.ProfData[h.key]; if g.guide then
    local ok, st = pcall(R.Build, h.key); local a, na = R.Cost(g.guide, h.rank, 300); L[#L + 1] = ("%s %d: guide %d copper (%d points without a price)"):format(h.name, h.rank, a, na)
    if ok and st then local b, nb = R.Cost(st, h.rank, 300); L[#L + 1] = ("  cheapest %d copper (%d without a price)"):format(b, nb); for _, x in ipairs(st) do L[#L + 1] = x.train and ("  train %s at %d"):format(x.train, x.at) or ("  %d-%d %s x%d, one craft %s"):format(x.f, x.t, x.r, x.n, tostring(R.Craft(x))) end else L[#L + 1] = "  no cheapest route: " .. tostring(st) end
  end end
  L[#L + 1] = PL.Report()
  return table.concat(L, "\n")
end
end

-- ==================== the planner ====================
local PP = {}
ns.ProfPlan = PP
local A, S = ns.Api, ns.Settings
local function PR() return ns.Professions end
local function cfg() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.profplan or {}; AzerothMentor5DB.m.profplan = d; return d end
local function get(k) return S.Get("profplan", k) end
local function money(c) return A.Money(c, "colour") end
local CRAFT = { TAILORING = 1, ENCHANTING = 1, ALCHEMY = 1, BLACKSMITHING = 1, ENGINEERING = 1, LEATHERWORKING = 1, COOKING = 1, FIRSTAID = 1 }

-- the professions of this character that have a craft route
function PP.Keys()
  local out = {}
  for _, h in ipairs(PR().Have()) do if CRAFT[h.key] then out[#out + 1] = h end end
  return out
end
local function unit(id, name) return ns.ProfRoute.Unit(id, name) end

-- the plan: { key, name, skill, max, target, trainer = step or nil, steps = { {r, from, to, crafts, cost, known} }, mats = { {name,id,need,have,lack,unit,src,cost} }, total, unknown }
function PP.Plan(key)
  local P = PR(); local skill, max = P.Skill(key); if not skill then return nil end
  local g = ns.ProfData[key]; local cur, idx = P.Current(key, skill, max)
  local plan = { key = key, name = g.name, skill = skill, max = max, steps = {}, mats = {}, total = 0, unknown = 0 }
  if not cur then return plan end
  if cur.train then plan.trainer = cur; idx = P.Next(key, idx) and select(2, P.Next(key, idx)) or nil; if not idx then return plan end end
  local by = {}
  local function add(name, id, n)
    local e = by[name]; if not e then e = { name = name, id = id, need = 0 }; by[name] = e; plan.mats[#plan.mats + 1] = e end
    e.need = e.need + n
  end
  for i = idx, #g.steps do
    local st = g.steps[i]; if st.train then plan.target = st.at; break end
    local crafts = (i == idx and not plan.trainer) and P.Remaining(st, skill) or P.Remaining(st, math.max(skill, st.f))
    local row = { r = st.r, from = math.max(skill, st.f), to = st.t, crafts = crafts, cost = 0, known = true }
    for _, r in ipairs(st.re or {}) do
      local n = r[2] * crafts
      local b = P.Bolt(r[1])
      local nm, id, cnt = r[1], r[3], n
      if b then nm, id, cnt = b[2], ns.ProfRoute.CLOTH[b[2]], n * b[3] end
      add(nm, id, cnt)
      local u = unit(id, nm); if u then row.cost = row.cost + u * cnt else row.known = false end
    end
    plan.steps[#plan.steps + 1] = row
    plan.target = plan.target or st.t
  end
  for _, e in ipairs(plan.mats) do
    e.have = P.HaveCount(e.id, e.name) or 0; e.lack = math.max(0, e.need - e.have)
    e.unit, e.src = unit(e.id, e.name)
    if e.unit then e.cost = e.unit * e.lack; plan.total = plan.total + e.cost else e.cost = nil; if e.lack > 0 then plan.unknown = plan.unknown + 1 end end
  end
  table.sort(plan.mats, function(a, b) if (a.lack > 0) ~= (b.lack > 0) then return a.lack > 0 end return (a.cost or 0) > (b.cost or 0) end)
  return plan
end

local function lead(e)
  if not (ns.Vendors and ns.Vendors.Available and ns.Vendors.Available()) then return false end
  local v = ns.Vendors.For(e.name, 1)[1]; if not (v and v.map and v.x) then return false end
  if ns.Load then ns.Load("world") end
  if ns.Places and ns.Places.Lead then ns.Places.Lead({ label = v.name .. " (" .. e.name .. ")", map = v.map, get = function() return v.x, v.y end }); return true end
  return false
end

local function legacy(key, skill, rows)      -- your Legacy points and what they change
  if get("legacyLine") == false then return end
  for _, l in ipairs(ns.ProfLegacy.Lines(key, skill)) do rows[#rows + 1] = { a = l.a, b = l.b or "", tip = l.tip, click = not l.act and function() ns.Shell.OpenSetting("profplan", "legacy") end or nil } end
end
local function note(key, skill, rows)      -- the route line: which one is on, and what the cheapest one would save
  local R = ns.ProfRoute; local cheap = R.Mode() == "cheap"; local ok = R.HasPrices(); local sv = ok and R.Saves(key, skill) or nil
  local age = ok and ns.Prices and ns.Prices.Count() > 0 and AzerothMentor5DB.m.ahScan and _G.time and ns.Prices.AgeText(_G.time() - (AzerothMentor5DB.m.ahScan.t or 0)) or nil
  local b = not ok and "|cffa0a0a0scan first|r" or (sv and sv > 0 and ((cheap and "|cff60d060saves " or "|cffffd24dsave ") .. "|r" .. money(sv >= 10000 and math.floor(sv / 100) * 100 or sv))) or (cheap and "|cffa0a0a0by price|r" or "|cffa0a0a0fixed|r")
  rows[#rows + 1] = { a = "Route: " .. (cheap and "Cheapest" or "Guide"), b = b, click = function() S.Set("profplan", "route", cheap and "guide" or "cheap"); PP.Refresh() end,
    tip = { cheap and "Cheapest route" or "Guide route", cheap and "At every skill level the recipe whose materials cost the least today. Only recipes you know, a trainer teaches, or the guide uses too." or "The fixed leveling guide.", not ok and "Scan the Auction House once (Mentor scan button), so there are prices to compare." or (age and ("Your prices are from " .. age .. ". A new scan works the route out again.") or nil), "Click to switch to the " .. (cheap and "guide." or "cheapest route.") } }
end
-- the whole way, 1 to 300: every step with its skill levels, how many crafts and what they cost; done steps are dim, yours is marked
function PP.All(key)
  local P, R, rows = PR(), ns.ProfRoute, {}; local skill, max = P.Skill(key); if not skill then return rows end
  local g = ns.ProfData[key]; local cur = P.Current(key, skill, max); local sum, none = 0, false
  rows[1] = { head = true, a = ("%s %d/%d  to 300"):format(g.name, skill, max) }; note(key, skill, rows); legacy(key, skill, rows)
  for _, st in ipairs(g.steps or {}) do
    if st.train then
      local done = max > st.at
      rows[#rows + 1] = { a = (done and "|cff808590" or "|cffffd24d") .. st.train .. "|r", b = done and "|cff808590done|r" or ("|cffffd24dat " .. st.at .. "|r"), right = true, accent = (not done) and { 1, .82, .3 } or nil, tip = { st.train, ("Skill %d, character level %d, %s"):format(st.need or st.at, st.lvl or 0, tostring(st.cost or "?")) } }
    else
      local done, now = st.t <= skill and st ~= cur, st == cur; local from = now and math.max(skill, st.f) or st.f; local n = done and st.n or P.Remaining(st, skill); local c = R.Craft(st); if not done then if c then sum = sum + c * n else none = true end end
      local tip = { st.r, ("Skill %d to %d: about %d crafts"):format(from, st.t, n), st.y and ("Orange to %d, yellow to %d, green to %d, then grey."):format(st.y, st.gn, st.gr) or nil }
      for _, r in ipairs(st.re or {}) do local u, src = unit(r[3], r[1]); tip[#tip + 1] = ("  %d x %s%s"):format(r[2], r[1], u and ("   " .. money(u) .. " each, " .. src) or "") end
      if st.learn == "pattern" and st.note ~= "" and not P.RecipeDone(st) then tip[#tip + 1] = st.note end
      local col = done and "|cff808590" or now and "|cff60d060" or "|cffffffff"
      rows[#rows + 1] = { a = ("%s%d-%d  %s x%d|r"):format(col, from, st.t, st.r, n), b = done and "|cff808590done|r" or c and money(math.floor(c * n)) or "|cffa0a0a0no price|r", icon = st.it and ns.ProfOverlays and ns.ProfOverlays.IconOf(st.it) or nil, tip = tip, right = true,
        -- 5.0.774: the route reads as a trail: done steps are a full dim bar, yours is lit green with a bar as long as the part you have done
        accent = (now or (not done and skill >= st.f and skill < st.t)) and { .38, .82, .38 } or nil, tint = (now or (not done and skill >= st.f and skill < st.t)) and { .38, .82, .38, .10 } or nil,
        meter = (done and { 1, { .45, .5, .58 } }) or ((now or (skill >= st.f and skill < st.t)) and { math.max(.03, (skill - st.f) / math.max(1, st.t - st.f)), { .38, .82, .38 } }) or nil }
    end
  end
  rows[#rows + 1] = { head = true, a = "To 300", b = money(math.floor(sum)) .. (none and "  + unpriced" or ""), tip = { "To 300", "What the materials of every step ahead of you cost, if you bought them all today." } }
  for _, e in ipairs(rows) do if not e.head then e.right = true end end      -- 5.0.766: prices sit on the right edge, in one column
  return rows
end
function PP.Rows(key)
  if get("whole") then return PP.All(key) end
  local rows = {}
  local plan = PP.Plan(key); if not plan then return rows, nil end
  local P = PR()
  rows[#rows + 1] = { head = true, a = ("%s %d/%d%s"):format(plan.name, plan.skill, plan.max, plan.target and ("  to " .. plan.target) or "") }
  note(key, plan.skill, rows); legacy(key, plan.skill, rows)
  if plan.trainer then
    rows[#rows + 1] = { a = "|cffffd24dTrain first:|r " .. tostring(plan.trainer.train), b = tostring(plan.trainer.cost or ""), tip = { tostring(plan.trainer.train), "Your skill is high enough for the next rank. Train it, then the crafts below." } }
  end
  if #plan.steps == 0 and not plan.trainer then rows[#rows + 1] = { head = true, a = "Nothing to plan: this rank is done." }; return rows, plan end
  -- 5.0.422: a recipe or pattern you still have to buy comes first: who sells it, where, and a click to be led there
  if not plan.trainer then
    local O = ns.ProfOverlays; local g = ns.ProfData[key]
    local skill, max = P.Skill(key); local cur = P.Current(key, skill, max)
    local ll, go; if O and O.LearnLine and cur and not cur.train then ll, go = O.LearnLine(key, cur, skill) end
    if ll then
      rows[#rows + 1] = { a = "|cffffd24dLearn first:|r " .. tostring(cur.r), b = "|cff66aaff" .. (ll:gsub("^buy the recipe from ", ""):gsub(",[^,]*$", "")) .. "|r", tip = { tostring(cur.r), "You do not know this recipe yet.", ll, go and "Click for an arrow to it." or nil }, click = go }
    end
  end
  if get("steps") then
    for _, st in ipairs(plan.steps) do
      rows[#rows + 1] = { a = ("%d x %s  (%d-%d)"):format(st.crafts, st.r, st.from, st.to), b = st.known and (st.cost > 0 and money(st.cost) or "|cffa0a0a0free|r") or "|cffa0a0a0price unknown|r",
        tip = { st.r, ("Skill %d to %d: about %d crafts"):format(st.from, st.to, st.crafts), st.known and st.cost > 0 and ("Materials cost about " .. money(st.cost) .. " (" .. money(math.floor(st.cost / math.max(1, st.to - st.from))) .. " per skill point)") or nil },
        accent = { .38, .82, .38 }, tint = { .38, .82, .38, .08 } }
    end
  end
  -- 5.0.424: every material with its icon; hover for who has it (bags, bank, mail) and how to get it
  do
    local O = ns.ProfOverlays
    if O and #plan.mats > 0 then
      rows[#rows + 1] = { head = true, a = "Materials" }
      for _, e in ipairs(plan.mats) do
        local tip = { e.name, ("Need %d, you have %d"):format(e.need, e.have) }
        if e.id then
          tip[#tip + 1] = "Where it is:"; for _, l in ipairs(O.OwnedLines(e.id)) do tip[#tip + 1] = "  " .. l end
          tip[#tip + 1] = "How to get it:"; for _, l in ipairs(O.GainLines(e.id)) do tip[#tip + 1] = "  " .. l end
        end
        local v = ns.Vendors and ns.Vendors.Available and ns.Vendors.Available() and e.lack > 0 and ns.Vendors.For(e.name, 1)[1]
        rows[#rows + 1] = { a = ("%s  %d/%d"):format(e.name, math.min(e.have, e.need), e.need), b = e.lack > 0 and ("|cffff7060missing " .. e.lack .. "|r") or "|cff60d060have|r",
          icon = e.id and O.IconOf(e.id) or nil, tip = tip, click = v and function() lead(e) end or nil,
          -- 5.0.785: a bar as long as the share you already hold: green when you have it all, red while some is missing
          meter = { math.max(.03, math.min(1, e.have / math.max(1, e.need))), e.lack > 0 and { 1, .42, .36 } or { .38, .82, .38 } }, accent = e.lack > 0 and { 1, .42, .36 } or nil }
      end
    end
  end
  if get("shop") then
    local any = false
    for _, e in ipairs(plan.mats) do
      if e.lack > 0 then
        if not any then rows[#rows + 1] = { head = true, a = "Shopping list" }; any = true end
        local v = ns.Vendors and ns.Vendors.Available and ns.Vendors.Available() and ns.Vendors.For(e.name, 1)[1]
        rows[#rows + 1] = { a = ("%s x%d"):format(e.name, e.lack), b = e.cost and money(e.cost) or "|cffa0a0a0unknown|r",
          tip = { e.name, ("Need %d, you have %d"):format(e.need, e.have), e.unit and (money(e.unit) .. " each (" .. (e.src == "vendor" and "vendor" or "your Auction House scan") .. ")") or "No price known. Scan the Auction House to price it, or farm it.",
            P.SrcText(e), v and ("Click for an arrow to " .. v.name .. ", " .. v.zone) or nil },
          click = v and function() lead(e) end or nil, accent = { 1, .82, .3 } }
      end
    end
    if not any and #plan.mats > 0 then rows[#rows + 1] = { a = "|cff60d060You have everything for this stretch.|r" } end
  end
  if get("total") and (plan.total > 0 or plan.unknown > 0) then
    local gold = A.Num(A.Safe(_G.GetMoney)) or 0
    local txt = money(plan.total) .. (plan.unknown > 0 and ("  +" .. plan.unknown .. " unpriced") or "")
    rows[#rows + 1] = { head = true, a = "To buy", b = (plan.total > gold and "|cffff6a5f" or "|cff60d060") .. txt .. "|r", tip = { "Total to buy", "About " .. money(plan.total) .. " for what you still lack, against " .. money(gold) .. " in your bags.", plan.unknown > 0 and (plan.unknown .. " materials have no known price and are not in the total.") or nil } }
  end
  for _, e in ipairs(rows) do if not e.head then e.right = true end end
  return rows, plan
end

local win
local function sel()
  local ks = PP.Keys(); if #ks == 0 then return nil end
  local want = cfg().sel
  for _, h in ipairs(ks) do if h.key == want then return h.key end end
  return ks[1].key
end
local function fill()
  if not (win and win:IsShown()) then return end
  local key = sel()
  if not key then if win.phero then win.phero:Hide() end win:Set({ { head = true, a = "No profession with a leveling route." } }, 0); return end
  local rows = PP.Rows(key)
  -- 5.0.772: a banner on top: the profession, your skill as a bar toward 300, and what the rest of the way costs
  if not ns.PageList and ns.Load then pcall(ns.Load, "ui") end      -- the banner painter lives with the pages
  local PLs = ns.PageList
  if PLs and PLs.Hero and win.body then
    local hh = win.phero; if not hh then hh = CreateFrame("Frame", nil, win.body); win.phero = hh end
    local w = math.max(300, (tonumber(win:GetWidth()) or 430) - 16)
    hh:ClearAllPoints(); hh:SetPoint("TOPLEFT", 4, -(win.headTop or 0) - 2); hh:SetSize(w, 94); hh:Show()
    local hv; for _, h in ipairs(ns.Professions.Have()) do if h.key == key then hv = h end end
    local total; for _, e in ipairs(rows) do if e.head and tostring(e.a) == "To 300" then total = e.b end end
    if rows[1] and rows[1].head then table.remove(rows, 1) end
    local rank, max = hv and tonumber(hv.rank) or 0, hv and tonumber(hv.max) or 0
    PLs.Hero(hh, { icon = ns.Professions.Icon and ns.Professions.Icon(key) or nil, a = hv and hv.name or "Profession", b = rank .. " / " .. max .. " skill",
      chips = total and { { "To 300", total, { 1, .82, .3 }, { "To 300", "What the materials of every step ahead of you cost, if you bought them all today." } } } or {},
      bar = math.min(1, rank / 300), barl = rank .. " of 300", barr = math.max(0, 300 - rank) .. " points to go" }, w)
  end
  win:Set(rows, 0)
end
function PP.Refresh() if ns.OnFeatureChange then pcall(ns.OnFeatureChange) end fill() end
function PP.Open()
  ns.ProfRoute.Dirty()
  if not win then
    win = ns.LineWin.New({ key = "profplan", compact = true, title = "Planner", w = 430, rows = 16, grow = 3, rh = 20, aw = 290, headH = 100, empty = "No profession with a leveling route.",
      foot = { { "Next", function()
        local ks = PP.Keys(); if #ks == 0 then return end
        local cur, nx = sel(), 1
        for i, h in ipairs(ks) do if h.key == cur then nx = i % #ks + 1 end end
        cfg().sel = ks[nx].key; fill()
      end }, { "Whole route", function() S.Set("profplan", "whole", not get("whole")); fill() end } } })
    win:HookScript("OnHide", function() ns.Ev.Off("BAG_UPDATE_DELAYED", "profplan"); ns.Ev.Off("SKILL_LINES_CHANGED", "profplan") end)
    win:HookScript("OnShow", function() ns.Ev.On("BAG_UPDATE_DELAYED", "profplan", fill); ns.Ev.On("SKILL_LINES_CHANGED", "profplan", fill) end)
  end
  win:Show(); win:Raise(); fill()
end
function PP.Toggle() if win and win:IsShown() then win:Hide() else PP.Open() end end
function PP.Report()
  local key = sel(); if not key then return "Planner: no profession with a leveling route" end
  local rows, plan = PP.Rows(key); local out = {}
  for _, r in ipairs(rows) do out[#out + 1] = tostring(r.a) .. (r.b and ("  " .. tostring(r.b)) or "") end
  return table.concat(out, "\n")
end
function PP.Preview()
  ns.Preview.Show("profplan", "Planner preview", function(p)
    p:Box(0, 0, 380, 122, .09, .09, .12, .96)
    local y = 6
    for _, t in ipairs({ "|cffffd24dTailoring 112/150  to 150|r", "40 x Bolt of Linen Cloth  (112-130)    2s 40c", "30 x Linen Bag  (130-150)    5s 10c", "|cffffd24dShopping list|r", "Linen Cloth x66    3s 30c", "Coarse Thread x30    1s 80c" }) do p:Text(8, y, t, .85, .9, 1, 360); y = y + 18 end
  end)
end
S.Define("profplan", {
  { key = "route", default = "guide", kind = "choice", label = "Route", choices = { { "guide", "Guide" }, { "cheap", "Cheapest" } }, tip = "Guide: the fixed leveling route. Cheapest: at every skill level the recipe whose materials cost the least today, from vendors and your Auction House scan. The Professions page and the shopping list follow it." },
  { key = "legacy", default = "auto", kind = "choice", label = "Legacy", choices = { { "auto", "Auto" }, { "0", "0" }, { "1", "1" }, { "2", "2" }, { "3", "3" }, { "4", "4" }, { "5", "5" } }, tip = "Your points in Working Overtime (skill-up chance +4% each). Auto reads them from the game. Pick a number to try it out, or when Auto cannot read them. Craft counts, costs and both routes follow it." },
  { key = "legacyLine", default = true, kind = "check", label = "Legacy line", tip = "Shows what your Legacy points save and what to do differently because of them." },
  { key = "whole", default = true, kind = "check", label = "Whole route", tip = "The Planner lists every step to 300 with its skill levels, not only the stretch to your next trainer." },
  { key = "steps", default = true, kind = "check", label = "Crafts", tip = "The list of crafts from your skill to the next trainer step, with how many and what the materials cost." },
  { key = "shop", default = true, kind = "check", label = "Shopping", tip = "The materials you still lack, with price and where to buy them. Click one for an arrow to the nearest vendor." },
  { key = "total", default = true, kind = "check", label = "Total", tip = "The total to buy against the gold you carry." },
})
S.OnChange("profplan", "profroute", function() ns.ProfLegacy.adv = nil; ns.ProfRoute.Dirty(); fill() end)
ns.Mark("Professions/ProfPlan")

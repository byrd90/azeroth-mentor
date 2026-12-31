-- Sell where: one tooltip line that says where an item is worth more: keep it for another character, disenchant it, the Auction House, or the vendor.
-- It only uses what Mentor already knows: the vendor price the game reports, an Auction House price (Auctionator, TSM or Mentor's own scan), the other characters' gear
-- (Alts), and the Disenchant advice. With no Auction House price it says so instead of guessing. Advice only: it never sells or lists anything.
local ns = AzerothMentor5NS
local SW = {}
ns.SellWhere = SW
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("sellwhere", k) end
local CUT = 0.9          -- what is left of an Auction House price after the cut and a deposit (a rough 10 percent)
local function money(c) return A.Money(c or 0, "icons") end

-- { kind = "keep" | "de" | "ah" | "vendor" | "none", text = "...", vendor, ah }
function SW.Verdict(link, ctx)
  if type(link) ~= "string" then return { kind = "none" } end
  local _, _, quality, _, _, _, _, _, _, _, sell, _, _, bind = A.Safe(ns.Api.Old.GetItemInfo, link)
  sell = tonumber(sell) or 0
  local tradable = bind ~= 1 and bind ~= 4        -- bind on pickup and quest items cannot be auctioned
  local rec = ns.Items and ns.Items.BagRec and ns.Items.BagRec(link)
  if rec and tradable then   -- in your bags: a bind-on-equip item that is already soulbound cannot be auctioned either
    local info = A.ItemInfo and A.ItemInfo(link); local vv = info and ns.Verdict and ns.Verdict.Classify(rec, info)
    if vv and vv.bound == true then tradable = false end
  end
  if ctx and ctx.altShown then return { kind = "keep", text = "keep it, another character of yours would use it (the line above says who)" } end
  local ups = ns.Alts and ns.Alts.Upgrades and ns.Alts.Upgrades(link)
  if ups and ups[1] then
    local who = ups[1]:match("^(.-):") or ups[1]
    return { kind = "keep", text = "keep it for " .. who .. (#ups > 1 and (" (+" .. (#ups - 1) .. " more)") or "") }
  end
  if sell <= 0 and not tradable then return { kind = "none" } end
  if ns.Modules.IsOn("disenchant") and ns.Disenchant and ns.Disenchant.IsEnchanter and ns.Disenchant.IsEnchanter() and ns.Disenchant.Verdict then
    local ok, vd, val = pcall(ns.Disenchant.Verdict, link)
    if ok and vd == "de" and tonumber(val) then return { kind = "de", text = "disenchant it, the materials are worth about " .. money(val) .. (sell > 0 and (" (vendor " .. money(sell) .. ")") or ""), vendor = sell } end
  end
  local ah = tradable and ns.Verdict and ns.Verdict.AH and ns.Verdict.AH(link) or nil
  if ah then
    local net = math.floor(ah * CUT)
    if net > sell * 1.25 and net - sell >= 50 then return { kind = "ah", text = "Auction House, about " .. money(ah) .. (sell > 0 and (" (vendor " .. money(sell) .. ")") or ""), vendor = sell, ah = ah } end
  end
  if sell > 0 then
    local more = ""
    if tradable and not ah and (tonumber(quality) or 0) >= 2 then more = " (no Auction House price known)" end
    return { kind = "vendor", text = "vendor, " .. money(sell) .. more, vendor = sell, ah = ah }
  end
  return { kind = "none" }
end

ns.Tips.Add("item", "sellwhere", function(tt, data, out)
  if not ns.Modules.IsOn("sellwhere") then return end
  local link = data and data.link; if type(link) ~= "string" then return end
  if ns.Api.Old.IsEquippedItem and A.Yes(ns.Api.Old.IsEquippedItem, link) then return end
  local v = SW.Verdict(link, out)
  if v.kind == "none" or get(v.kind) == false then return end
  local r, g, b = .85, .85, .55
  if v.kind == "keep" then r, g, b = .6, .85, 1 elseif v.kind == "ah" then r, g, b = 1, .82, .3 elseif v.kind == "de" then r, g, b = .8, .6, 1 end
  -- 5.0.632: say it once. When the tooltip already shows the vendor price (the game's Sell Price line or another add-on's Vendor line), this line
  -- names where to sell and leaves the vendor amount out.
  local text = v.text
  if S.Get("sellwhere", "norepeat") ~= false and ns.Tips.Shows and (ns.Tips.Shows("vendor", tt) or ns.Tips.Shows("sell price", tt)) then
    if v.kind == "vendor" then text = "vendor" .. (text:find("no Auction House price known", 1, true) and " (no Auction House price known)" or "")
    else text = text:gsub(" %(vendor [^)]*%)", "") end
  end
  ns.Tips.Line(out, "Sell where: " .. text .. ".", nil, r, g, b)
end, 24)

function SW.Report()
  local lines = { "Sell where: vendor price from the game, Auction House price from " .. ((ns.Verdict and ns.Verdict.HasPriceSource and ns.Verdict.HasPriceSource()) and "your price addon" or ((ns.Prices and ns.Prices.Count and ns.Prices.Count() or 0) .. " items in Mentor's own scan")) }
  for _, id in ipairs({ 2589, 2592, 4306, 6948 }) do local v = SW.Verdict("item:" .. id); lines[#lines + 1] = "item " .. id .. ": " .. v.kind .. (v.text and (" - " .. v.text) or "") end
  return table.concat(lines, "\n")
end
function SW.Preview()
  ns.Preview.Show("sellwhere", "Sell where preview", function(p)
    p:Box(0, 0, 360, 92, .09, .09, .12, .96)
    p:Text(8, 6, "Runecloth", 1, 1, 1, 340)
    p:Text(8, 26, "Mentor: sell where: Auction House, about 3g 20s (vendor 70s).", 1, .82, .3, 344)
    p:Text(8, 46, "Mentor: sell where: keep it for Demo Mage (+14%).", .6, .85, 1, 344)
    p:Text(8, 66, "Mentor: sell where: vendor, 12s.", .85, .85, .55, 344)
  end)
end

S.Define("sellwhere", {
  { key = "keep", default = true, kind = "check", label = "Keep", tip = "Say when another of your characters would use the item (gear that is better for them)." },
  { key = "de", default = true, kind = "check", label = "Disenchant", tip = "Say when the disenchanted materials are worth more than selling it. Only for an Enchanter." },
  { key = "ah", default = true, kind = "check", label = "Auction", tip = "Say when the Auction House pays clearly more than the vendor, after its cut. Needs a price: Auctionator, TSM or Mentor's own scan." },
  { key = "vendor", default = true, kind = "check", label = "Vendor", tip = "Say the vendor price when that is the best place to sell it." },
  { key = "norepeat", default = true, kind = "check", label = "Detect", tip = "Leave the vendor price out of this line when the tooltip already shows it (the game or another add-on)." },
})

-- ================= Gold (5.0.758): a gold guide for each of your characters =================
-- Reads what Mentor already keeps: every character's bags, bank and mail (Account items), their professions and recipes (Craftable now), your own loot (Worth), your catches and
-- nodes (collected data) and Auction House prices (Auctionator, TSM or Mentor's scan). From that it writes a plan toward a gold goal: what to sell and where, what to craft,
-- what to catch, what to farm, and what your other characters hold. Built only when the window opens. Advice only: it never sells, mails, buys or crafts.
do
  local G = {}; ns.Gold = G
  local win, who, session, pend, tries = nil, nil, nil, false, 0
  local AHCUT = 0.95                                  -- the Auction House keeps 5 percent
  local PRESETS = { 10, 20, 50, 90, 100, 200, 500, 1000 }
  local TABS = { { "plan", "Plan" }, { "sell", "Sell" }, { "craft", "Craft" }, { "gather", "Gather" }, { "farm", "Farm" }, { "ideas", "Ideas" }, { "alts", "Alts" } }
  local CLASSMOUNT = { WARLOCK = { "Felsteed", "Summon Felsteed" }, PALADIN = { "Warhorse", "The Tome of Nobility" } }
  local IC = "Interface\\Icons\\"
  -- Ideas: what guides for this game agree sells, with where to get it. web = the price across realms on a public price list (Dec 29 2026), in copper, for comparison with your own scan.
  -- { item id, how, profession, skill, from level, where, side, web }
  local IDEAS = {
    { 251524, "fish", "Fishing", 55, 15, "Redridge Mountains", "A", 1503 }, { 6358, "fish", "Fishing", 1, 10, "Darkshore, Stranglethorn Vale coast", nil, 779 },
    { 13760, "fish", "Fishing", 205, 40, "The Hinterlands", nil, 549 }, { 21153, "fish", "Fishing", 130, 30, "Stranglethorn Vale, inland water", nil, 397 },
    { 21071, "fish", "Fishing", 1, 18, "Ashenvale", nil, 257 }, { 8365, "fish", "Fishing", 130, 30, "Stranglethorn Vale", nil, 248 }, { 13422, "fish", "Fishing", 130, 30, "Stranglethorn Vale coast", nil, 197 },
    { 6359, "fish", "Fishing", 55, 30, "Stranglethorn Vale coast", nil, 168 }, { 6522, "fish", "Fishing", 1, 15, "The Barrens", "H", 964 },
    { 2592, "kill", nil, nil, 20, "humanoids in Wetlands and Duskwood" }, { 4306, "kill", nil, nil, 28, "humanoids in Stranglethorn Vale, Duskwood and Scarlet Monastery" },
    { 4338, "kill", nil, nil, 38, "humanoids in Tanaris and Feralas" }, { 4234, "skin", "Skinning", 150, 30, "beasts in Stranglethorn Vale" }, { 3858, "mine", "Mining", 175, 35, "Badlands" },
    { 249391, "mine", "Mining", 1, 10, "an extra find while mining" }, { 249399, "herb", "Herbalism", 1, 10, "an extra find while picking herbs" }, { 249427, "skin", "Skinning", 1, 10, "an extra find while skinning" },
    { 4245, "craft", "Tailoring", 150, 30, "Tailoring: bags sell to every new character" }, { 4240, "craft", "Tailoring", 80, 15, "Tailoring: bags sell to every new character" },
  }
  local HOW = { fish = "Fish", kill = "Loot", skin = "Skin", mine = "Mine", herb = "Pick", craft = "Make" }
  local RULES = {
    { "Vendor grey items. Check the Auction House before you vendor a material.", "Selling materials to a vendor is the mistake gold guides name most often." },
    { "The Auction House keeps 5%. Your deposit comes back when the item sells.", "It is lost when the listing runs out, so list what has buyers. Mentor's numbers are after the 5% cut." },
    { "If the raw material sells for more than what you make from it, sell it raw.", "The Craft tab works this out for each of your recipes." },
    { "List a few stacks, not everything. Unsold items are not gold yet.", "Prices move through the week. Compare a few days before you put much in." },
    { "Supply crates pay little coin. The materials they ask for sell better to players.", "Alliance: the Azeroth Commerce Authority at Three Corners, Redridge Mountains. Horde: Durotar Supply and Logistics, outside the Crossroads." },
  }
  local function gg(k) return S.Get("gold", k) end
  local function db() local d = AzerothMentor5DB; d.m = d.m or {}; d.m.gold = type(d.m.gold) == "table" and d.m.gold or {}; d.m.gold.goal = type(d.m.gold.goal) == "table" and d.m.gold.goal or {}; return d.m.gold end
  local function me() return A.Str(A.Safe(_G.UnitGUID, "player")) or "me" end
  local function inv() local t = AzerothMentor5DB and AzerothMentor5DB.inv; return type(t) == "table" and t or {} end
  local function alt(g) local t = AzerothMentor5DB and AzerothMentor5DB.altsv; return type(t) == "table" and type(t[g]) == "table" and t[g] or {} end
  -- short money: no zero parts, no copper from a gold up, no silver from a hundred gold up
  local function plain(c)
    c = math.floor(tonumber(c) or 0); local neg = c < 0; c = math.abs(c)
    local g, sv, cp = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
    local o = {}
    if g > 0 then o[#o + 1] = g .. "|cffffd24dg|r" end
    if sv > 0 and g < 100 then o[#o + 1] = sv .. "|cffc7c7cfs|r" end
    if cp > 0 and g == 0 then o[#o + 1] = cp .. "|cffeda55fc|r" end
    if #o == 0 then o[1] = "0|cffeda55fc|r" end
    return (neg and "-" or "") .. table.concat(o, " ")
  end
  local function money(c) return "|cffffffff" .. plain(c) .. "|r" end
  local function grey(t) return "|cff9a9a9a" .. t .. "|r" end
  local QC = { [0] = "9d9d9d", "ffffff", "1eff00", "3d9dff", "b860ff", "ff8000" }
  local function qn(it) return "|cff" .. (QC[it.q or 1] or "ffffff") .. it.name .. "|r" end
  local function now() return (_G.time and _G.time()) or 0 end
  function G.Money(g) if g == me() then return A.Num(A.Safe(_G.GetMoney)) or 0 end return tonumber(alt(g).money) or 0 end
  function G.Goal(g) return (tonumber(db().goal[g]) or tonumber(gg("goal")) or 100) * 10000 end
  -- your characters, this one first, then by level
  function G.Chars()
    local L, m = {}, me()
    for g, r in pairs(inv()) do if type(r) == "table" then L[#L + 1] = { g = g, name = r.name or "?", class = r.class, level = tonumber(r.level) or 0, faction = r.faction, me = g == m } end end
    table.sort(L, function(a, b) if a.me ~= b.me then return a.me end if a.level ~= b.level then return a.level > b.level end return a.g < b.g end)
    return L
  end
  local function char(g) for _, c in ipairs(G.Chars()) do if c.g == g then return c end end return { g = g, name = "?", level = 0 } end
  local function label(c) local cl = c.class and (c.class:sub(1, 1) .. c.class:sub(2):lower()) or ""; return A.ClassText((c.name or "?") .. "  " .. cl .. " " .. tostring(c.level or ""), c.class) end
  function G.Profs(g) local o = {}; for _, p in ipairs(type(alt(g).profs) == "table" and alt(g).profs or {}) do if type(p) == "table" and p.n then o[p.n] = tonumber(p.r) or 0 end end return o end
  -- one item: name, icon, vendor price, Auction House price, can it be traded
  local function item(id)
    local info = A.ItemInfo(id); if not (info and info.name) then pend = true; return nil end
    local bind = select(14, A.Safe(ns.Api.Old.GetItemInfo, id))
    local bop = bind == 1 or bind == 4 or info.classID == 12
    local ah = (not bop) and ns.Verdict and ns.Verdict.AH and ns.Verdict.AH("item:" .. id) or nil
    return { id = id, name = info.name, icon = info.icon, q = info.quality or 1, sell = info.sell or 0, ah = ah, bop = bop, gear = bind == 2 and (info.loc or "") ~= "", cls = info.classID }
  end
  -- what this character's recipes use: item id -> profession
  function G.Uses(g)
    local o, st = {}, AzerothMentor5DB and AzerothMentor5DB.m and AzerothMentor5DB.m.crafts
    for prof, d in pairs(type(st) == "table" and st or {}) do
      if type(d) == "table" and d.by == g and type(d.list) == "table" then for _, rc in ipairs(d.list) do for _, rg in ipairs(type(rc.reagents) == "table" and rc.reagents or {}) do if tonumber(rg[1]) then o[tonumber(rg[1])] = prof end end end end
    end
    return o
  end
  -- everything a character holds, best place to sell each. Returns rows, Auction House total, vendor total (kept materials are in neither total)
  function G.Sell(g)
    local r, out, ahT, venT = inv()[g], {}, 0, 0
    if type(r) ~= "table" then return out, 0, 0 end
    local n = {}
    for _, w in ipairs({ "bags", "bank", "mail" }) do
      for id, c in pairs(type(r[w]) == "table" and r[w] or {}) do id, c = tonumber(id), tonumber(c) or 0
        if id and c > 0 then local x = n[id] or { 0, {} }; n[id] = x; x[1] = x[1] + c; x[2][#x[2] + 1] = w .. " " .. c end
      end
    end
    local uses, keep = G.Uses(g), gg("keep") ~= false
    for id, x in pairs(n) do
      local it = item(id)
      if it then
        local net = it.ah and math.floor(it.ah * AHCUT) or 0
        local viaAH = net > it.sell * 1.2 and net - it.sell >= 20
        local each = viaAH and net or it.sell
        if each > 0 then
          local use = keep and uses[id] or nil
          if not use and keep and not viaAH and (it.cls == 0 or it.cls == 6) then use = "supplies" end      -- food, drink, potions and ammunition you carry to use
          local e = { id = id, it = it, n = x[1], where = table.concat(x[2], ", "), each = each, total = each * x[1], ah = viaAH, use = use }
          out[#out + 1] = e
          if not e.use then if viaAH then ahT = ahT + e.total else venT = venT + e.total end end
        end
      end
    end
    table.sort(out, function(a, b) if (a.use ~= nil) ~= (b.use ~= nil) then return a.use == nil end if a.total ~= b.total then return a.total > b.total end return a.id < b.id end)
    return out, ahT, venT
  end
  -- this character's recipes, by what one craft earns. profit = sale after the cut minus buying every material; add = sale minus what the materials would sell for raw
  function G.Craft(g)
    local out, st, r, done = {}, AzerothMentor5DB and AzerothMentor5DB.m and AzerothMentor5DB.m.crafts, inv()[g] or {}, {}
    local function have(id) return (type(r.bags) == "table" and tonumber(r.bags[id]) or 0) + (type(r.bank) == "table" and tonumber(r.bank[id]) or 0) end
    for prof, d in pairs(type(st) == "table" and st or {}) do
      if type(d) == "table" and d.by == g and type(d.list) == "table" then
        for _, rc in ipairs(d.list) do
          local p = rc.it and not done[rc.it] and type(rc.reagents) == "table" and #rc.reagents > 0 and item(rc.it)
          if p and p.ah then
            done[rc.it] = true
            local cost, raw, can, unknown, parts = 0, 0, math.huge, false, {}
            for _, rg in ipairs(rc.reagents) do
              local ri, q = item(tonumber(rg[1])), tonumber(rg[2]) or 1
              if not ri then unknown = true else
                local buy = ri.ah or (ri.sell > 0 and ri.sell * 4) or nil      -- no auction price: a vendor sells it for about four times what he pays
                if buy then cost = cost + buy * q else unknown = true end
                raw = raw + math.max(ri.ah and math.floor(ri.ah * AHCUT) or 0, ri.sell) * q
                can = math.min(can, math.floor(have(ri.id) / q))
                parts[#parts + 1] = ("%dx %s  %s%s"):format(q, ri.name, buy and plain(buy * q) or "?", ri.ah and "" or " (vendor, a guess)")
              end
            end
            if not unknown then
              local net = math.floor(p.ah * AHCUT)
              out[#out + 1] = { prof = prof, name = rc.name or p.name, p = p, net = net, cost = cost, profit = net - cost, add = net - raw, can = can == math.huge and 0 or can, parts = parts, skill = rc.skill }
            end
          end
        end
      end
    end
    table.sort(out, function(a, b) if a.profit ~= b.profit then return a.profit > b.profit end return a.name < b.name end)
    return out
  end
  -- what you have caught, mined and picked yourself, by Auction House price
  function G.Gather(g)
    local out, seen, D = {}, {}, rawget(_G, "AzerothMentor5Data") or {}
    local profs = G.Profs(g)
    local function zone(m) local i = _G.C_Map and _G.C_Map.GetMapInfo and A.Safe(_G.C_Map.GetMapInfo, tonumber(m)); return type(i) == "table" and A.Str(i.name) or nil end
    local function add(id, n, where, kind)
      id = tonumber(id); if not id then return end
      local e = seen[id]
      if not e then local it = item(id); if not (it and it.ah) then return end e = { id = id, it = it, n = 0, where = {}, kind = kind }; seen[id] = e; out[#out + 1] = e end
      e.n = e.n + (tonumber(n) or 0); if where and not e.where[where] then e.where[where] = true; e.where[#e.where + 1] = where end
    end
    local function fish(t) for m, c in pairs(type(t) == "table" and t or {}) do if type(c) == "table" then for id, n in pairs(c) do add(id, n, zone(m), "Fishing") end end end end
    if profs.Fishing then fish(D.fish); if ns.Seed and ns.Seed.Open then fish(ns.Seed.Open("fish")) end end
    local KIND = { mine = "Mining", herb = "Herbalism", skin = "Skinning" }
    local function nodes(t)
      for _, e in pairs(type(t) == "table" and t or {}) do
        local k = type(e) == "table" and KIND[e.kind]
        if k and profs[k] then local z; for m in pairs(type(e.z) == "table" and e.z or {}) do z = zone(m) or z end for id, n in pairs(type(e.i) == "table" and e.i or {}) do add(id, n, z, k) end end
      end
    end
    nodes(D.gather); if ns.Seed and ns.Seed.Open then nodes(ns.Seed.Open("gather")) end
    table.sort(out, function(a, b) if a.it.ah ~= b.it.ah then return a.it.ah > b.it.ah end return a.id < b.id end)
    return out
  end
  function G.Age() local s = AzerothMentor5DB and AzerothMentor5DB.m and AzerothMentor5DB.m.ahScan; local t = type(s) == "table" and tonumber(s.t) or 0; if t <= 0 then return nil end return now() - t end
  -- gold made since login, and per hour
  function G.Pace()
    if not session then return nil end
    local sec = (A.Now and A.Now() or 0) - session.t; local gain = (A.Num(A.Safe(_G.GetMoney)) or 0) - session.m
    if sec < 300 then return gain, nil end
    return gain, gain / sec * 3600
  end
  local function go(tab, g) return function() if g then who = g end if win then win.tab = tab; if win.SetTab then pcall(win.SetTab, win, tab) end G.Paint() end end end
  local function search(name) return function() if not (name and ns.Auction and ns.Auction.Search and ns.Auction.Search(name)) then if ns.Say then ns.Say("Open the Auction House first, then click again.") end end end end
  local function sellRow(e, c, top)
    return { a = (e.use and grey(e.it.name) or qn(e.it)) .. (e.n > 1 and grey("  x" .. e.n) or ""), b = e.use and grey(plain(e.total)) or money(e.total), right = true,
      chip = { e.use and "Keep" or e.ah and "Auction" or "Vendor", e.use and { .5, .5, .5 } or e.ah and { 1, .78, .25 } or { .62, .58, .45 } },
      meter = (not e.use) and top and top > 0 and { e.total / top, e.ah and { 1, .78, .25 } or { .7, .66, .5 } } or nil, icon = e.it.icon, link = "item:" .. e.id, short = true,
      tip = { e.it.name, ("%s holds %d (%s)."):format(c.name or "?", e.n, e.where), e.ah and ("Auction House: about %s each after the 5%% cut. A vendor pays %s."):format(plain(e.each), plain(e.it.sell)) or ("A vendor pays %s each."):format(plain(e.each)) .. (e.it.bop and " It cannot be auctioned." or (e.it.ah and "" or " No Auction House price is known.")),
        e.use and (e.use == "supplies" and "Supplies you carry to use, left out of the totals (Keep setting)." or ("Your " .. e.use .. " recipes use it, so it is left out of the totals (Keep setting).")) or nil, e.it.gear and "Gear you have worn is soulbound and cannot be auctioned." or nil, e.ah and "Click: search the Auction House for it." or nil },
      click = e.ah and search(e.it.name) or nil }
  end
  local rows = {}
  function rows.sell(g, c)
    local L, list, ahT, venT = {}, G.Sell(g)
    L[#L + 1] = { a = ("Auction House %s   Vendor %s"):format(money(ahT), money(venT)), head = true }
    local top = 0; for _, e in ipairs(list) do if not e.use and e.total > top then top = e.total end end
    for i, e in ipairs(list) do if i > 60 then break end L[#L + 1] = sellRow(e, c, top) end
    if #list == 0 then L[#L + 1] = { a = "Nothing known yet. Log in on this character and open its bank and mail once." } end
    return L
  end
  function rows.craft(g)
    local L, list = {}, G.Craft(g)
    local any, top = false, 1; for _, e in ipairs(list) do if e.profit > top then top = e.profit end end
    for _, e in ipairs(list) do
      if e.profit > 0 or e.add > 0 then
        if not any then any = true; L[#L + 1] = { a = "Per craft, after the Auction House cut", head = true } end
        local tip = { e.name, ("Sells for about %s. Materials cost about %s."):format(plain(e.net), plain(e.cost)) }
        for _, p in ipairs(e.parts) do tip[#tip + 1] = p end
        tip[#tip + 1] = e.add > 0 and ("From materials you own it adds %s over selling them raw."):format(plain(e.add)) or "Your materials sell for more raw than crafted."
        tip[#tip + 1] = "Prices move: check the Auction House before you make many. Click: search for it."
        L[#L + 1] = { a = "|cff" .. (QC[e.p.q or 1] or "ffffff") .. e.name .. "|r  " .. grey(e.prof) .. "", b = (e.profit > 0 and "|cff60d060+" or "|cffff7766") .. plain(e.profit) .. "|r", right = true, chip = e.can > 0 and { "Make " .. e.can, { .38, .85, .42 } } or nil, meter = e.profit > 0 and { e.profit / top, { .38, .85, .42 } } or nil, icon = e.p.icon, link = "item:" .. e.p.id, short = true, tip = tip, click = search(e.p.name) }
      end
    end
    if not any then L[#L + 1] = { a = #list == 0 and "No recipes read yet. Open each profession window once on this character, then come back." or "None of your recipes earn more than their materials at your prices." } end
    if next(G.Profs(g)) and G.Profs(g).Enchanting then L[#L + 1] = { a = "Enchanting: Mentor says on each item's tooltip when disenchanting beats selling.", head = true } end
    return L
  end
  function rows.gather(g)
    local L, list = {}, G.Gather(g)
    if #list > 0 then L[#L + 1] = { a = "What you have gathered yourself, by price each", head = true } end
    for i, e in ipairs(list) do if i > 40 then break end
      L[#L + 1] = { a = qn(e.it) .. "  " .. grey(e.kind .. (e.where[1] and (", " .. table.concat(e.where, ", ", 1, math.min(2, #e.where))) or "")), b = money(e.it.ah), right = true, meter = { e.it.ah / math.max(1, list[1].it.ah), { .45, .72, 1 } }, icon = e.it.icon, link = "item:" .. e.id, short = true,
        tip = { e.it.name, ("About %s each on the Auction House. You have gathered %d."):format(plain(e.it.ah), e.n), e.where[1] and ("Where: " .. table.concat(e.where, ", ")) or nil, "Click: search the Auction House for it." }, click = search(e.it.name) }
    end
    if #list == 0 then L[#L + 1] = { a = next(G.Profs(g)) and "Nothing gathered with an Auction House price yet. Fish, mine or pick herbs and it fills in." or "This character has no gathering profession Mentor knows of." } end
    return L
  end
  function rows.farm(g)
    local L = {}
    if g ~= me() then return { { a = "Farm shows the loot of the character you are playing. Log in on this one to see its list." } } end
    local list = ns.Worth and ns.Worth.TabRows and ns.Worth.TabRows("mob") or {}
    if #list > 0 then L[#L + 1] = { a = "Creatures you killed, worth per kill (kills)", head = true } end
    for i, e in ipairs(list) do if i > 30 then break end e.icon = e.icon or (IC .. "INV_Misc_Bone_HumanSkull_01"); e.right = true; L[#L + 1] = e end
    if #list == 0 then L[#L + 1] = { a = "No loot written down yet. Kill and loot a few creatures and this fills in." } end
    return L
  end
  -- ideas that fit this character: level, side and professions; your own price first, the public one beside it
  function G.Ideas(g)
    local c, profs, out = char(g), G.Profs(g), {}
    for _, d in ipairs(IDEAS) do
      local side = not d[7] or not c.faction or c.faction:sub(1, 1) == d[7]
      if side and (c.level or 0) >= d[5] - 2 and (not d[3] or profs[d[3]]) then
        local it = item(d[1])
        if it then out[#out + 1] = { d = d, it = it, short = d[3] and d[4] and profs[d[3]] < d[4] and d[4] or nil, price = it.ah or 0 } end
      end
    end
    table.sort(out, function(a, b) if (a.short ~= nil) ~= (b.short ~= nil) then return a.short == nil end if a.price ~= b.price then return a.price > b.price end return a.d[1] < b.d[1] end)
    return out
  end
  function rows.ideas(g)
    local L, list = {}, G.Ideas(g)
    if #list > 0 then L[#L + 1] = { a = "What sells, for your level and professions", head = true } end
    for _, e in ipairs(list) do
      local d = e.d
      L[#L + 1] = { a = qn(e.it) .. "  " .. grey(HOW[d[2]] .. (d[3] and d[2] ~= "craft" and (", " .. d[3] .. " " .. d[4]) or "")) .. (e.short and ("  |cffff7766needs " .. d[3] .. " " .. e.short .. "|r") or ""),
        b = (d[8] and grey("realms ") .. plain(d[8]) .. "    " or "") .. (e.it.ah and money(e.it.ah) or grey("no price yet")), right = true, meter = e.it.ah and not e.short and { e.it.ah / math.max(1, (list[1].it.ah or 1)), { 1, .78, .25 } } or nil, icon = e.it.icon, link = "item:" .. d[1], short = true,
        tip = { e.it.name, HOW[d[2]] .. ": " .. d[6] .. ".", e.it.ah and ("Your scan: about " .. plain(e.it.ah) .. " each.") or "Not in your last scan.", d[8] and ("Across realms it was about " .. plain(d[8]) .. " on Dec 29 2026 (a public price list). Your own server can differ.") or nil, "Click: search the Auction House for it." }, click = search(e.it.name) }
    end
    L[#L + 1] = { a = "Rules the guides agree on", head = true }
    for _, ru in ipairs(RULES) do L[#L + 1] = { a = ru[1], icon = IC .. "INV_Misc_Book_09", tip = { "Rule", ru[2] } } end
    return L
  end
  function rows.alts(g)
    local L, mine, top = {}, char(g), 1
    for _, c in ipairs(G.Chars()) do local _, a1, v1 = G.Sell(c.g); if a1 + v1 > top then top = a1 + v1 end end
    for _, c in ipairs(G.Chars()) do
      local _, ahT, venT = G.Sell(c.g)
      local same = not (c.faction and mine.faction) or c.faction == mine.faction
      L[#L + 1] = { a = label(c) .. (c.me and grey("  (playing)") or ""), b = money(G.Money(c.g)) .. grey("  + items ") .. "|cff73b8ff" .. plain(ahT + venT) .. "|r", right = true, meter = { (ahT + venT) / top, { .45, .72, 1 } }, icon = c.class and ("Interface\\Icons\\ClassIcon_" .. c.class:sub(1, 1) .. c.class:sub(2):lower()) or nil, tip = { c.name or "?", ("Carries %s. Holds items worth about %s on the Auction House and %s at a vendor."):format(plain(G.Money(c.g)), plain(ahT), plain(venT)), same and "Click: this character's Sell list." or "The other faction: it cannot mail to this character." }, click = go("sell", c.g) }
    end
    if #L == 0 then L[#L + 1] = { a = "No characters known yet." } end
    return L
  end
  function rows.plan(g, c)
    local L, have, goal = {}, G.Money(g), G.Goal(g)
    local list, ahT, venT = G.Sell(g)
    local step = 0
    local function add(text, b, tip, click, icon, amt) step = step + 1; L[#L + 1] = { a = ("|cffffd24d%d|r  %s"):format(step, text), b = b, tip = tip, click = click, icon = icon, k = "step", n = step, title = text, amt = amt } end
    L[#L + 1] = { k = "goal", a = ("Goal %s"):format(money(goal)) .. grey("   click to change"), icon = IC .. "INV_Misc_Coin_17",
      tip = { "Goal", "Click: change the goal for this character (" .. table.concat(PRESETS, ", ") .. " gold). The Goal setting is the start value for every character." },
      click = function() local cur, nx = goal / 10000, PRESETS[1]; for _, p in ipairs(PRESETS) do if p > cur then nx = p; break end end db().goal[g] = nx; G.Paint() end }
    if gg("mount") ~= false and (c.level or 0) <= 40 then
      local cm = CLASSMOUNT[c.class or ""]
      if cm then L[#L + 1] = { k = "mount", free = true, a = ("|cff7dff8aMount: free.|r  Class quest %s at level 40."):format(cm[2]), icon = IC .. "Spell_Nature_Swiftness",
        tip = { "Mount", "Guides for this game say Warlocks and Paladins get their level 40 mount from a class quest and skip the 100 gold other classes pay. See your class trainer at level 40 to be sure.", "So this goal is yours to set: click the Goal line." } }
      else L[#L + 1] = { k = "mount", a = "Mount: Apprentice Riding is 100g at level 40 and brings your first mount.", icon = IC .. "Ability_Mount_RidingHorse", tip = { "Mount", "It is 90 gold when you are Honored with your own race's faction. Extra colours cost more." } } end
    end
    local age = G.Age()
    if not (ns.Prices and ns.Prices.HasOther and ns.Prices.HasOther()) and (not age or age > 3 * 86400) then
      add("Scan the Auction House: your prices are " .. (age and ns.Prices and ns.Prices.AgeText and ns.Prices.AgeText(age):gsub(" ago", " old") or "missing"), "|cffff7766first|r", { "Prices", "Every number below comes from your last scan. Open the Auction House and press Scan, then open this again." }, nil, IC .. "INV_Misc_Spyglass_03")
    end
    if ahT > 0 then
      local top = {}; for _, e in ipairs(list) do if e.ah and not e.use and #top < 3 then top[#top + 1] = e.it.name end end
      add("Auction what you hold: " .. table.concat(top, ", ") .. (#top > 0 and " ..." or ""), "|cff60d060+" .. plain(ahT) .. "|r", { "Sell", "Items in your bags, bank and mail that sell for more on the Auction House than at a vendor, after the 5% cut. Click: the list." }, go("sell", g), IC .. "INV_Misc_Coin_02", ahT)
    end
    if venT > 0 then add("Vendor the rest", "|cff60d060+" .. plain(venT) .. "|r", { "Vendor", "Items that no auction beats. Your profession materials are left out (Keep setting). Click: the list." }, go("sell", g), IC .. "INV_Misc_Bag_10", venT) end
    local crafts, cT, cN = G.Craft(g), 0, nil
    for _, e in ipairs(crafts) do if e.can > 0 and e.add > 0 then cT = cT + e.add * e.can; cN = cN or e.name end end
    if cT > 0 then add("Craft before you sell: " .. cN, "|cff60d060+" .. plain(cT) .. "|r", { "Craft", "Made from materials you already own, these sell for more than the materials do raw. Click: the list." }, go("craft", g), IC .. "Trade_Tailoring", cT)
    elseif crafts[1] and crafts[1].profit > 0 then add("Buy and craft: " .. crafts[1].name, "|cff60d060+" .. plain(crafts[1].profit) .. "|r each", { "Craft", "Buying the materials and selling the result leaves this much per craft at your prices. Click: the list." }, go("craft", g), IC .. "Trade_Tailoring") end
    local altT, altN = 0, 0
    if gg("alts") ~= false then for _, o in ipairs(G.Chars()) do if o.g ~= g and (not (o.faction and c.faction) or o.faction == c.faction) then local _, a2, v2 = G.Sell(o.g); if a2 + v2 > 0 then altT = altT + a2 + v2; altN = altN + 1 end end end end
    if altT > 0 then add(("Your %d other character%s hold items to sell"):format(altN, altN == 1 and "" or "s"), "|cff60d060+" .. plain(altT) .. "|r", { "Alts", "Log in on each, sell there or mail the items here. Click: the list by character." }, go("alts", g), IC .. "INV_Letter_15", altT) end
    local ga = G.Gather(g)
    if ga[1] then add("Gather: " .. ga[1].it.name .. (ga[1].where[1] and (" in " .. ga[1].where[1]) or ""), money(ga[1].it.ah) .. grey(" each"), { "Gather", "The best seller among what you have gathered yourself. Click: the list." }, go("gather", g), ga[1].it.icon) end
    if g == me() then
      local f = ns.Worth and ns.Worth.TabRows and ns.Worth.TabRows("mob") or {}
      if f[1] then add("Farm: " .. tostring(f[1].a), f[1].b, { "Farm", "Your best creature so far, from your own loot. Click: the list." }, go("farm", g), IC .. "Ability_DualWield") end
      local id = G.Ideas(g)[1]; if id and not id.short and id.price > 0 then add("Idea: " .. id.it.name .. grey("  " .. id.d[6]), money(id.price) .. grey(" each"), { "Ideas", "What gold guides for this game say sells, for your level and professions, at your own prices. Click: the list." }, go("ideas", g), id.it.icon) end
    end
    local sum = ahT + venT + cT + altT
    L[#L + 1] = { k = "sum", total = have + sum, goal = goal, a = ("After these: about %s of %s"):format(money(have + sum), money(goal)) .. (have + sum < goal and grey("   left ") .. money(goal - have - sum) or "  |cff60d060goal reached|r"), head = true }
    if g == me() then
      local gain, hour = G.Pace()
      if gain then L[#L + 1] = { k = "pace", a = ("This session %s%s"):format((gain >= 0 and "+" or "-") .. plain(math.abs(gain)), hour and hour > 0 and (grey("   per hour ") .. money(hour) .. (have < goal and grey(("   goal in about %.1f hours of this"):format((goal - have) / hour)) or "")) or "") } end
    end
    return L
  end
  function G.Rows(tab)
    pend = false
    local g = who or me(); local c = char(g)
    local L = {}
    for _, r in ipairs((rows[tab] or rows.plan)(g, c)) do L[#L + 1] = r end
    if pend and tries < 3 then tries = tries + 1; ns.Sched.After(1.5, function() if win and win:IsShown() then G.Paint() end end)
      L[#L + 1] = { a = grey("The game is still loading some items...") } end
    return L
  end
  -- ---------- 5.0.760: the look. A header of its own (coin, your gold in big figures, three chips, a bar toward the goal) and the plan as step cards ----------
  local GOLD, GREEN, BLUE, RED = { 1, .82, .3 }, { .38, .85, .42 }, { .45, .72, 1 }, { 1, .47, .4 }
  local function fs(parent, font, size) local t = parent:CreateFontString(nil, "OVERLAY", font); if size and t.GetFont and t.SetFont then local f, _, fl = t:GetFont(); if f then pcall(t.SetFont, t, f, size, fl or "") end end if t.SetWordWrap then t:SetWordWrap(false) end return t end
  -- 5.0.761: the star picture did not draw in the game, so the glow is the game's own button glow (which does), breathing slowly, with a few twinkles round the coin
  local function glow(tex, c, a) tex:SetTexture("Interface\\Buttons\\UI-ActionButton-Border"); if tex.SetBlendMode then tex:SetBlendMode("ADD") end if tex.SetVertexColor then tex:SetVertexColor(c[1], c[2], c[3], a or .5) end end
  local function round(tex) return (pcall(function() local m = tex:GetParent():CreateMaskTexture(); m:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE"); m:SetAllPoints(tex); tex:AddMaskTexture(m) end)) end
  local function pulse(tex, lo, hi, secs, wait) if not tex.CreateAnimationGroup then return end pcall(function() local ag = tex:CreateAnimationGroup(); local an = ag:CreateAnimation("Alpha"); an:SetFromAlpha(hi); an:SetToAlpha(lo); an:SetDuration(secs); if wait and an.SetStartDelay then an:SetStartDelay(wait) end ag:SetLooping("BOUNCE"); ag:Play() end) end
  local function tipOn(f, fn)      -- a tooltip whose words are read when you point
    f:SetScript("OnEnter", function(sf) local t = fn(sf); if not (t and GameTooltip) then return end GameTooltip:SetOwner(sf, "ANCHOR_RIGHT"); GameTooltip:SetText(tostring(t[1] or ""), 1, .82, .3); for i = 2, #t do if t[i] then GameTooltip:AddLine(tostring(t[i]), .85, .85, .85, true) end end GameTooltip:Show() end)
    f:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  end
  local function width() return math.max(520, (tonumber(win:GetWidth()) or 600) - 16) end
  local HEROH = 140
  local function hero()
    if not (win and win.body) then return end
    local h = win.gold
    if not h then
      h = CreateFrame("Frame", nil, win.body); win.gold = h; h:SetHeight(HEROH - 6); h:SetPoint("TOPLEFT", 4, -(win.headTop or 0) - 2)
      h.bg = ns.Window.fill(h, "BACKGROUND", "btn", 1, "panel"); h.bg:SetAllPoints()
      h.wash = h:CreateTexture(nil, "BORDER"); h.wash:SetPoint("TOPLEFT", 2, -2); h.wash:SetPoint("BOTTOMLEFT", 2, 2); h.wash:SetWidth(300); ns.Window.Grad(h.wash, "H", 1, .72, .2, .16, 1, .72, .2, 0)
      h.top = h:CreateTexture(nil, "ARTWORK"); h.top:SetPoint("TOPLEFT", 8, -1); h.top:SetPoint("TOPRIGHT", -8, -1); h.top:SetHeight(2); ns.Window.Grad(h.top, "H", 1, .82, .3, .9, 1, .82, .3, 0)
      -- the coin, with two slow stars turning behind it
      -- 5.0.762: a round, soft glow: three gold discs (cut round with the game's portrait mask), each breathing at its own pace, all inside the header. No mask in this game = no glow.
      h.star = CreateFrame("Frame", nil, h); h.star:SetSize(10, 10); h.star:SetPoint("CENTER", h, "LEFT", 50, 14)
      h.discs = {}
      for i, o in ipairs({ { 112, .09, 2.4 }, { 90, .13, 1.9 }, { 70, .20, 1.5 } }) do
        local t = h:CreateTexture(nil, "ARTWORK", nil, i); t:SetSize(o[1], o[1]); t:SetPoint("CENTER", h.star, "CENTER"); t:SetColorTexture(1, .78, .22, o[2]); if t.SetBlendMode then t:SetBlendMode("ADD") end
        if round(t) then pulse(t, .45, 1, o[3]) else t:Hide() end
        h.discs[i] = t
      end
      h.tw = {}
      for i, o in ipairs({ { -30, 26, 1.1, 0 }, { 30, 20, 1.5, .5 }, { 24, -26, 1.3, .9 }, { -26, -18, 1.7, .3 }, { 2, 36, 2.1, 1.2 } }) do
        local t = h:CreateTexture(nil, "OVERLAY", nil, 4); t:SetTexture("Interface\\CastingBar\\UI-CastingBar-Spark"); if t.SetBlendMode then t:SetBlendMode("ADD") end t:SetSize(14, 26); t:SetPoint("CENTER", h.star, "CENTER", o[1], o[2]); pulse(t, 0, 1, o[3], o[4]); h.tw[i] = t
      end
      h.coin = h:CreateTexture(nil, "OVERLAY"); h.coin:SetSize(54, 54); h.coin:SetPoint("CENTER", h.star, "CENTER"); h.coin:SetTexture(IC .. "INV_Misc_Coin_17")
      h.ring = h:CreateTexture(nil, "OVERLAY", nil, 2); h.ring:SetTexture("Interface\\Buttons\\UI-ActionButton-Border"); if h.ring.SetBlendMode then h.ring:SetBlendMode("ADD") end h.ring:SetSize(96, 96); h.ring:SetPoint("CENTER", h.coin, "CENTER"); if h.ring.SetVertexColor then h.ring:SetVertexColor(1, .82, .3, .6) end
      if round(h.coin) then h.ring:Hide() else h.coin:SetTexCoord(.08, .92, .08, .92) end      -- a round coin needs no square frame
      h.who = fs(h, "GameFontHighlightSmall"); h.who:SetPoint("TOPLEFT", 104, -10)
      h.big = fs(h, "GameFontNormalHuge", 28); h.big:SetPoint("TOPLEFT", 102, -24)
      h.goal = CreateFrame("Button", nil, h); h.goal:SetSize(190, 18); h.goal:SetPoint("TOPLEFT", 102, -58)
      h.goal.t = fs(h.goal, "GameFontDisable"); h.goal.t:SetPoint("LEFT", 2, 0)
      h.goal.hl = h.goal:CreateTexture(nil, "HIGHLIGHT"); h.goal.hl:SetAllPoints(); h.goal.hl:SetColorTexture(1, .82, .3, .12)
      h.goal:SetScript("OnClick", function() local g = who or me(); local cur, nx = G.Goal(g) / 10000, PRESETS[1]; for _, p in ipairs(PRESETS) do if p > cur then nx = p; break end end db().goal[g] = nx; G.Paint() end)
      tipOn(h.goal, function() return { "Goal", "Click: change this character's goal (" .. table.concat(PRESETS, ", ") .. " gold).", "The Goal setting is where every character starts." } end)
      h.chips = {}
      for i, c in ipairs({ { "HOLD", "What this character's bags, bank and mail would sell for: Auction House after the cut, the rest at a vendor. Kept materials are left out." }, { "ALTS", "What your other characters on this side hold, sold the same way." }, { "LEFT", "The goal minus what you have, hold and your alts hold. Green when they cover it." } }) do
        local f = CreateFrame("Frame", nil, h); h.chips[i] = f; f:SetSize(96, 46)
        f.bg = ns.Window.fill(f, "BACKGROUND", "inset", 1, "panel"); f.bg:SetAllPoints()
        f.edge = f:CreateTexture(nil, "ARTWORK"); f.edge:SetPoint("TOPLEFT", 6, -1); f.edge:SetPoint("TOPRIGHT", -6, -1); f.edge:SetHeight(2)
        f.l = fs(f, "GameFontDisableSmall"); f.l:SetPoint("TOP", 0, -8); f.l:SetText(c[1])
        f.v = fs(f, "GameFontHighlight"); f.v:SetPoint("BOTTOM", 0, 8)
        f:EnableMouse(true); ns.Window.Tip(f, c[1]:sub(1, 1) .. c[1]:sub(2):lower(), c[2], "ANCHOR_TOP")
      end
      -- the bar: a dark track, a faint green reach (after selling), the gold you have, a spark at its end, quarter marks
      h.track = ns.Window.fill(h, "BACKGROUND", "inset", 2, "panel"); h.track:SetHeight(18)
      h.more = h:CreateTexture(nil, "BORDER", nil, 1); h.more:SetHeight(14)
      h.fill = h:CreateTexture(nil, "ARTWORK"); h.fill:SetHeight(14)
      h.gloss = h:CreateTexture(nil, "ARTWORK", nil, 2); h.gloss:SetHeight(6); h.gloss:SetColorTexture(1, 1, 1, .16)
      h.spark = h:CreateTexture(nil, "OVERLAY"); h.spark:SetTexture("Interface\\CastingBar\\UI-CastingBar-Spark"); if h.spark.SetBlendMode then h.spark:SetBlendMode("ADD") end h.spark:SetSize(28, 40)
      h.ticks = {}; for i = 1, 3 do local t = h:CreateTexture(nil, "OVERLAY"); t:SetSize(1, 14); t:SetColorTexture(0, 0, 0, .45); h.ticks[i] = t end
      h.l1 = fs(h, "GameFontHighlightSmall"); h.l2 = fs(h, "GameFontHighlightSmall"); h.l3 = fs(h, "GameFontDisableSmall")
    end
    local g = who or me(); local c = char(g); local w = width(); h:SetWidth(w)
    local have, goal = G.Money(g), G.Goal(g)
    local _, ahT, venT = G.Sell(g); local hold, alts = ahT + venT, 0
    for _, o in ipairs(G.Chars()) do if o.g ~= g and (not (o.faction and c.faction) or o.faction == c.faction) then local _, a2, v2 = G.Sell(o.g); alts = alts + a2 + v2 end end
    local left = goal - have - hold - alts
    h.who:SetText(label(c) .. grey(c.g == me() and "" or "   as last seen")); h.big:SetText(money(have)); h.goal.t:SetText("of " .. plain(goal) .. " goal   |cff6f6f6fchange|r")
    local vals = { "|cff60d96a+" .. plain(hold) .. "|r", "|cff73b8ff+" .. plain(alts) .. "|r", left > 0 and money(left) or "|cff60d96acovered|r" }
    local cols = { GREEN, BLUE, left > 0 and RED or GREEN }
    for i, f in ipairs(h.chips) do f:ClearAllPoints(); f:SetPoint("TOPRIGHT", -10 - (3 - i) * 102, -12); f.v:SetText(vals[i]); f.edge:SetColorTexture(cols[i][1], cols[i][2], cols[i][3], .95) end
    local bw = w - 24; local p1, p2 = math.min(1, have / math.max(1, goal)), math.min(1, (have + hold + alts) / math.max(1, goal))
    h.track:ClearAllPoints(); h.track:SetPoint("BOTTOMLEFT", 12, 24); h.track:SetWidth(bw)
    h.more:ClearAllPoints(); h.more:SetPoint("LEFT", h.track, "LEFT", 2, 0); h.more:SetWidth(math.max(1, (bw - 4) * p2)); ns.Window.Grad(h.more, "H", .2, .55, .28, .55, .38, .85, .42, .75)
    h.fill:ClearAllPoints(); h.fill:SetPoint("LEFT", h.track, "LEFT", 2, 0); h.fill:SetWidth(math.max(2, (bw - 4) * p1)); ns.Window.Grad(h.fill, "H", 1, .55, .1, 1, 1, .88, .35, 1)
    h.gloss:ClearAllPoints(); h.gloss:SetPoint("TOPLEFT", h.fill, "TOPLEFT", 0, 0); h.gloss:SetWidth(math.max(2, (bw - 4) * p1))
    h.spark:ClearAllPoints(); h.spark:SetPoint("CENTER", h.fill, "RIGHT", 0, 0)
    for i, t in ipairs(h.ticks) do t:ClearAllPoints(); t:SetPoint("LEFT", h.track, "LEFT", 2 + (bw - 4) * i / 4, 0) end
    h.l1:ClearAllPoints(); h.l1:SetPoint("BOTTOMLEFT", 14, 7); h.l1:SetText(("|cffffd24d%d%%|r now"):format(math.floor(p1 * 100)))
    h.l2:ClearAllPoints(); h.l2:SetPoint("BOTTOMLEFT", 14 + math.min(bw - 210, math.max(70, (bw - 4) * p2 - 120)), 7); h.l2:SetText(p2 > p1 and ("|cff60d96a%d%% after selling|r"):format(math.floor(p2 * 100)) or "")
    h.l3:ClearAllPoints(); h.l3:SetPoint("BOTTOMRIGHT", -14, 7); h.l3:SetText("goal " .. plain(goal))
  end
  G.Panel = hero
  -- the plan as cards: a number, a picture, what to do, why, and the gold it brings in one right-hand column with its share of the goal
  local CH, GAP = 46, 4
  local function card(i)
    local host = win.cardHost
    if not host then host = CreateFrame("Frame", nil, win.body); win.cardHost = host; host.pool = {}; if host.SetFrameLevel and win.body.GetFrameLevel then host:SetFrameLevel((win.body:GetFrameLevel() or 1) + 8) end end
    local c = host.pool[i]; if c then return c end
    c = CreateFrame("Button", nil, host); host.pool[i] = c
    c.bg = ns.Window.fill(c, "BACKGROUND", "btn", 1, "panel"); c.bg:SetAllPoints()
    c.tint = c:CreateTexture(nil, "BORDER"); c.tint:SetPoint("TOPLEFT", 2, -2); c.tint:SetPoint("BOTTOMLEFT", 2, 2); c.tint:SetWidth(260)
    c.edge = c:CreateTexture(nil, "ARTWORK"); c.edge:SetPoint("TOPLEFT", 0, -4); c.edge:SetPoint("BOTTOMLEFT", 0, 4); c.edge:SetWidth(4)
    c.num = fs(c, "GameFontNormalHuge", 22); c.num:SetPoint("CENTER", c, "LEFT", 24, 0)
    c.ring = c:CreateTexture(nil, "ARTWORK", nil, 1); c.ring:SetSize(58, 58); c.ring:SetPoint("CENTER", c, "LEFT", 62, 0); glow(c.ring, GOLD, .7)
    c.ic = c:CreateTexture(nil, "OVERLAY"); c.ic:SetSize(30, 30); c.ic:SetPoint("CENTER", c.ring, "CENTER"); c.ic:SetTexCoord(.08, .92, .08, .92)
    c.t = fs(c, "GameFontNormal"); c.t:SetPoint("TOPLEFT", 88, -8); c.t:SetJustifyH("LEFT")
    c.s = fs(c, "GameFontDisableSmall"); c.s:SetPoint("BOTTOMLEFT", 88, 9); c.s:SetJustifyH("LEFT")
    c.v = fs(c, "GameFontNormalLarge"); c.v:SetJustifyH("RIGHT")
    c.barBg = c:CreateTexture(nil, "BORDER", nil, 1); c.barBg:SetPoint("BOTTOMRIGHT", -14, 9); c.barBg:SetSize(120, 4); c.barBg:SetColorTexture(1, 1, 1, .09)
    c.bar = c:CreateTexture(nil, "ARTWORK"); c.bar:SetPoint("BOTTOMLEFT", c.barBg, "BOTTOMLEFT"); c.bar:SetHeight(4)
    c.hl = c:CreateTexture(nil, "HIGHLIGHT"); c.hl:SetAllPoints(); c.hl:SetColorTexture(1, 1, 1, .07)
    c:SetScript("OnClick", function(sf) if sf.fn then sf.fn() end end); tipOn(c, function(sf) return sf.tipT end)
    return c
  end
  local function strip(t) return (tostring(t or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
  local function cards(L)
    local w, y, n = width(), 0, 0
    local goal = 1; for _, e in ipairs(L) do if e.k == "sum" then goal = math.max(1, e.goal or 1) end end
    local pace
    for _, e in ipairs(L) do if e.k == "pace" then pace = e.a end end
    for _, e in ipairs(L) do
      if e.k == "mount" or e.k == "step" or e.k == "sum" then
        n = n + 1; local c = card(n); local hgt = e.k == "mount" and 38 or CH
        c:ClearAllPoints(); c:SetPoint("TOPLEFT", 0, -y); c:SetSize(w, hgt); y = y + hgt + GAP
        local col = e.k == "mount" and (e.free and GREEN or BLUE) or e.k == "sum" and GOLD or (e.amt and e.amt > 0) and GREEN or (e.b and strip(e.b) == "first") and RED or BLUE
        ns.Window.Grad(c.tint, "H", col[1], col[2], col[3], e.k == "sum" and .22 or .13, col[1], col[2], col[3], 0); c.edge:SetColorTexture(col[1], col[2], col[3], .95)
        c.fn, c.tipT = e.click, e.tip
        local sub = e.tip and e.tip[2] and strip(e.tip[2]):gsub("%s*Click:.*$", "") or ""
        if e.k == "step" then
          c.num:SetText(tostring(e.n)); c.num:Show(); c.ring:Show(); c.ic:Show(); c.ic:SetTexture(e.icon or (IC .. "INV_Misc_Coin_02"))
          c.t:ClearAllPoints(); c.t:SetPoint("TOPLEFT", 88, -8); c.t:SetText(e.title or ""); c.s:ClearAllPoints(); c.s:SetPoint("BOTTOMLEFT", 88, 9); c.s:SetText(sub); c.s:Show()      -- 5.0.782: a card that was the summary line before kept its small text at the left edge, under the step number
          c.v:ClearAllPoints(); c.v:SetPoint("RIGHT", -14, (e.amt and e.amt > 0) and 6 or 0); c.v:SetText(e.b or "")
          local share = e.amt and e.amt > 0 and math.min(1, e.amt / goal) or 0
          c.barBg:SetShown(share > 0); c.bar:SetShown(share > 0); if share > 0 then c.bar:SetWidth(math.max(2, 120 * share)); ns.Window.Grad(c.bar, "H", .2, .6, .3, 1, .45, .95, .5, 1) end
        else
          c.num:Hide(); c.ring:SetShown(e.k == "mount"); c.ic:SetShown(e.k == "mount"); if e.k == "mount" then c.ic:SetTexture(e.icon or (IC .. "Ability_Mount_RidingHorse")) end
          c.t:ClearAllPoints(); c.t:SetPoint("LEFT", e.k == "mount" and 88 or 16, e.k == "sum" and pace and 7 or 0)
          c.t:SetText(e.k == "sum" and ("|cffffd24dAfter these|r  " .. money(e.total or 0) .. grey("  of ") .. plain(e.goal or 0)) or e.a)
          c.s:SetShown(e.k == "sum" and pace ~= nil); if e.k == "sum" and pace then c.s:ClearAllPoints(); c.s:SetPoint("BOTTOMLEFT", 16, 7); c.s:SetText(strip(pace)) end
          local lf = e.k == "sum" and (e.goal or 0) - (e.total or 0) or nil
          c.v:ClearAllPoints(); c.v:SetPoint("RIGHT", -14, 0); c.v:SetText(lf and (lf > 0 and (money(lf) .. grey(" to go")) or "|cff60d96agoal reached|r") or "")
          c.barBg:Hide(); c.bar:Hide()
        end
        c.t:SetWidth(e.k == "mount" and (w - 100) or (w - 88 - 160)); c.s:SetWidth(w - 88 - 150)
        c:Show()
      end
    end
    local host = win.cardHost
    if host then for i = n + 1, #host.pool do host.pool[i]:Hide() end host:ClearAllPoints(); host:SetPoint("TOPLEFT", 4, -(win.headTop or 0) - HEROH - 2); host:SetSize(w, math.max(1, y)) end
    return y
  end
  function G.Paint()
    if not win then return end
    local tab = win.tab or "plan"
    if tab == "plan" and gg("cards") ~= false then
      pend = false
      local g = who or me(); local y = cards(rows.plan(g, char(g)))
      local blank = {}; for i = 1, math.max(6, math.ceil((y + 4) / 24)) do blank[i] = { a = " " } end
      win:Set(blank, 0); if win.cardHost then win.cardHost:Show() end
      if pend and tries < 3 then tries = tries + 1; ns.Sched.After(1.5, function() if win and win:IsShown() then G.Paint() end end) end
    else
      if win.cardHost then win.cardHost:Hide() end
      win:Set(G.Rows(tab), 0)
    end
    hero()
  end
  -- the numbers of the header, for other pages (the Home strip): worked out at most every 15 seconds
  local sumAt, sumVal
  function G.Summary()
    local t = A.Now and A.Now() or 0
    local g = me()
    if not (sumVal and sumVal.g == g and t - (sumAt or 0) < 15) then
      local c = char(g); local _, a1, v1 = G.Sell(g); local hold, alts = a1 + v1, 0
      for _, o in ipairs(G.Chars()) do if o.g ~= g and (not (o.faction and c.faction) or o.faction == c.faction) then local _, a2, v2 = G.Sell(o.g); alts = alts + a2 + v2 end end
      sumAt, sumVal = t, { g = g, hold = hold, alts = alts, holdText = plain(hold), altsText = plain(alts) }
    end
    local v = sumVal; v.have, v.goal = G.Money(g), G.Goal(g); v.left = v.goal - v.have - v.hold - v.alts
    v.haveText, v.goalText, v.leftText = "|cffffffff" .. plain(v.have) .. "|r", plain(v.goal), plain(math.max(0, v.left))
    return v
  end
  function G.Open(tab)
    if not ns.Modules.IsOn("gold") then return end
    if not win then
      win = ns.LineWin.New({ key = "gold", title = "Gold", w = 600, rows = 22, grow = 6, minW = 560, over = 40, rh = 24, aw = 400, empty = "Nothing to show.", headH = HEROH, tabs = TABS, onTab = function(k) win.tab = k; tries = 0; G.Paint() end,
        foot = { { "Who", function() local L = G.Chars(); local cur = who or me(); for i, c in ipairs(L) do if c.g == cur then who = L[i % #L + 1].g; break end end tries = 0; G.Paint() end },
          { "Refresh", function() tries = 0; G.Paint() end }, { "Scan", function() if ns.Auction and ns.Auction.ScanAH then ns.Auction.ScanAH() end end } } })
    end
    who = who or me(); win.tab = tab or win.tab or "plan"; tries = 0
    win:Show(); G.Paint()
  end
  function G.OnLogin() if not session then session = { t = A.Now and A.Now() or 0, m = A.Num(A.Safe(_G.GetMoney)) or 0 } end end
  function G.Report()
    local L = { "Gold check" }
    local age = G.Age(); L[#L + 1] = ("prices: %s, other price addon %s"):format(age and (math.floor(age / 86400) .. " days old") or "no Mentor scan", tostring(ns.Prices and ns.Prices.HasOther and ns.Prices.HasOther() or false))
    for _, c in ipairs(G.Chars()) do
      local list, ahT, venT = G.Sell(c.g); local cr = G.Craft(c.g); local pr = {}; for n, r in pairs(G.Profs(c.g)) do pr[#pr + 1] = n .. " " .. r end table.sort(pr)
      L[#L + 1] = ("%s %s %d: money %d, goal %d, items %d, auction %d, vendor %d, recipes priced %d, gather %d | %s"):format(c.me and "*" or " ", tostring(c.class), c.level, G.Money(c.g), G.Goal(c.g), #list, ahT, venT, #cr, #G.Gather(c.g), table.concat(pr, ", "))
      for i = 1, math.min(5, #list) do local e = list[i]; L[#L + 1] = ("    %s x%d %s %d%s"):format(e.it.name, e.n, e.ah and "auction" or "vendor", e.total, e.use and (" keep " .. e.use) or "") end
    end
    L[#L + 1] = "items still loading: " .. tostring(pend)
    return table.concat(L, "\n")
  end
  function G.Preview() ns.Preview.Show("gold", "Gold preview", function(p) p:Text(0, 0, "Goal 100g   Have 6g 51s   6%", 1, .82, .3, 260); p:Text(0, 18, "1  Auction what you hold", .9, .9, .9, 190); p:Text(200, 18, "+4g 20s", .38, .82, .38, 70); p:Text(0, 36, "2  Vendor the rest", .9, .9, .9, 190); p:Text(200, 36, "+1g 5s", .38, .82, .38, 70)
    if gg("alts") ~= false then p:Text(0, 54, "3  Your 3 other characters hold items", .9, .9, .9, 190); p:Text(200, 54, "+2g", .38, .82, .38, 70) end end) end
  S.Define("gold", {
    { key = "goal", default = 100, kind = "slider", min = 10, max = 1000, step = 10, label = "Goal", tip = "The gold goal every character starts with. Click the Goal line in the window to change one character's.", preview = true },
    { key = "cards", default = true, kind = "check", label = "Cards", tip = "Show the plan as step cards. Off: a plain list.", preview = true },
    { key = "keep", default = true, kind = "check", label = "Keep", tip = "Leave materials your own recipes use out of the totals. They are still listed, in grey." },
    { key = "alts", default = true, kind = "check", label = "Alts", tip = "Count what your other characters hold as a step of the plan.", preview = true },
    { key = "mount", default = true, kind = "check", label = "Mount", tip = "Remind Warlocks and Paladins to ask their trainer about the class mount before saving for one." },
  })
end
ns.Mark("Extras/SellWhere")

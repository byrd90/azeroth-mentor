-- FishLog: what you caught this session, what it is worth to a vendor, and what bites where. It reads the game's own loot window when a catch is made; nothing runs between catches.
-- The fishing button (equip pole, lure, cast and reel with one key) is FishButton.lua; the fishing extras are coming soon.
local ns = AzerothMentor5NS
local F = {}
ns.FishLog = F
local S, A = ns.Settings, ns.Api
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.fishData or {}; AzerothMentor5DB.m.fishData = d; d.zones = d.zones or {}; d.seen = d.seen or {}; d.life = d.life or { n = 0, worth = 0 }; return d end
-- 5.0.718: the session and the totals belong to one character (they were shared, so a new fisher started inside another character's session). What bites where stays shared.
local function mine()
  local d = db(); local g = A.Safe(_G.UnitGUID, "player"); g = type(g) == "string" and not A.IsSecret(g) and g or "?"
  d.chars = d.chars or {}; local c = d.chars[g]; if not c then c = { life = { n = 0, worth = 0 } }; d.chars[g] = c end
  return c
end
local function clockNow() return (_G.time and _G.time()) or 0 end
local IDLE = 3600      -- no catch for an hour: the next one starts a new session, so the value per hour means something
local session = { items = {}, order = {}, count = 0 }
local function fresh() session = { items = {}, order = {}, count = 0 }; mine().sess = session end
local function stale() local l = tonumber(session.last or session.t0); return l ~= nil and clockNow() - l > IDLE end
local function sellOf(link) local i = link and A.ItemInfo(link); return i and i.sell or 0 end
-- Auction House price of one, from Auctionator or TSM when either is loaded; nil when nothing knows it
local function ahOf(link)
  local id = tonumber(tostring(link or ""):match("item:(%d+)")); if not id then return nil end
  local v
  if _G.Auctionator and _G.Auctionator.API and _G.Auctionator.API.v1 then local ok, r = pcall(_G.Auctionator.API.v1.GetAuctionPriceByItemID, "AzerothMentor5", id); if ok then v = tonumber(r) end end
  if not v and _G.TSM_API and _G.TSM_API.GetCustomPriceValue then local ok, r = pcall(_G.TSM_API.GetCustomPriceValue, "DBMarket", "i:" .. id); if ok then v = tonumber(r) end end
  return v and v > 0 and math.floor(v) or nil
end
F.AH = ahOf
function F.Zone() local z = A.Str(A.Safe(_G.GetZoneText)); return (z and z ~= "") and z or nil end
function F.Caught() return _G.IsFishingLoot and A.Yes(_G.IsFishingLoot) end
-- the character has Fishing (any rank of the spell)
function F.Knows() for _, id in ipairs({ 7620, 7731, 7732, 18248, 33095, 51294 }) do if A.SpellKnown(id) then return true end end return false end
function F.Record(link, name, icon, qty)
  if type(name) ~= "string" or name == "" then return end
  qty = math.max(1, tonumber(qty) or 1)
  if stale() then fresh() end
  session.last = clockNow()
  local id = tonumber(tostring(link or ""):match("item:(%d+)")) or name
  local e = session.items[id]
  if not e then e = { name = name, icon = icon, link = link, n = 0 }; session.items[id] = e; session.order[#session.order + 1] = id end
  e.n = e.n + qty; session.count = session.count + qty; session.t0 = session.t0 or ((_G.time and _G.time()) or 0)
  local d = db(); local first = not d.seen[name]; d.seen[name] = true
  local z = F.Zone()
  if z then local zz = d.zones[z]; if not zz then zz = { n = 0, items = {} }; d.zones[z] = zz end zz.n = zz.n + qty; zz.items[name] = (zz.items[name] or 0) + qty end
  d.val = d.val or {}; d.val[name] = { sell = sellOf(link), ah = ahOf(link) or 0 }      -- what one is worth, for the pool tooltip
  local lp = F.lastPool      -- the pool you last pointed at (within a minute and a half) gets credit for this catch
  if lp and lp.name and ((A.Num(A.Safe(_G.GetTime)) or 0) - (lp.t or 0)) < 90 and lp.zone == z then
    d.pools = d.pools or {}; local pp = d.pools[lp.name]; if not pp then pp = { n = 0, items = {} }; d.pools[lp.name] = pp end
    pp.n = pp.n + qty; pp.items[name] = (pp.items[name] or 0) + qty
  end
  local me = mine().life; me.n = me.n + qty; d.life.n = d.life.n + qty; local ahp = ahOf(link) or 0; me.worth = me.worth + ((ahp > 0) and ahp or sellOf(link)) * qty; d.life.worth = d.life.worth + ((ahp > 0) and ahp or sellOf(link)) * qty   -- the same value the session shows: Auction House price when known, else vendor
  session.just = { zone = z, sub = A.Str(A.Safe(_G.GetSubZoneText)), name = name, qty = qty, first = first, icon = icon, link = link, sell = sellOf(link) * qty, ah = (ahOf(link) or 0) * qty }
  if not session.skill0 and ns.FishButton then session.skill0 = tonumber(ns.FishButton.Skill()) end
end
function F.Totals()
  local total, rows = 0, {}
  for _, id in ipairs(session.order) do
    local e = session.items[id]
    if e then local one, ah = sellOf(e.link), ahOf(e.link) or 0; local w = ((ah > 0) and ah or one) * e.n; total = total + w; rows[#rows + 1] = { e = e, worth = w, one = one, ah = ah } end
  end
  table.sort(rows, function(a, b) if a.worth ~= b.worth then return a.worth > b.worth end return a.e.n > b.e.n end)
  local el = session.t0 and math.max(0, ((_G.time and _G.time()) or 0) - session.t0) or 0
  return total, rows, el, (el >= 60) and math.floor(total / el * 3600) or nil, session.count
end
-- "Here: Raw Longjaw Mud Snapper 60%" from your own catches in this zone; says so while it is still learning
function F.Here()
  local z = F.Zone(); if not z then return "Here: unknown zone" end
  local zz = db().zones[z]
  if not zz or zz.n < 3 then return ("Here: still learning (%d catches so far)"):format(zz and zz.n or 0) end
  local best, bn; for n, k in pairs(zz.items) do if not bn or k > bn then best, bn = n, k end end
  return ("Here: %s %d%%"):format(best, math.floor(bn / zz.n * 100 + .5))
end
-- the fishing pool tooltip: what this kind of pool has given you, and what a catch from it is worth (Auction House price when known, otherwise vendor)
local POOLWORDS = { " School$", "Wreckage", "Debris", "Flotsam", "Oil Spill", "^Patch of ", "Swarm" }
local function isPool(nm) for _, w in ipairs(POOLWORDS) do if nm:find(w) then return true end end return false end
local function worthOf(d, name) local v = d.val and d.val[name]; if not v then return 0 end return (v.ah or 0) > 0 and v.ah or (v.sell or 0) end
function F.PoolInfo(nm)
  local d = db(); local pp = d.pools and d.pools[nm]
  local items, n = {}, 0
  if pp and pp.n >= 1 then for k, c in pairs(pp.items) do items[k] = c; n = n + c end
  else      -- nothing learned yet: fish whose name carries the pool's word ("Sagefish School" -> Raw Sagefish) that you have caught
    local key = nm:gsub(" School$", ""):gsub("^Patch of ", ""):lower()
    for k in pairs(d.val or {}) do if key ~= "" and k:lower():find(key, 1, true) then items[k] = 1; n = n + 1 end end
  end
  local list, ev = {}, 0
  for k, c in pairs(items) do list[#list + 1] = { name = k, share = c / math.max(1, n), worth = worthOf(d, k) }; ev = ev + (c / math.max(1, n)) * worthOf(d, k) end
  table.sort(list, function(a, b) if a.share ~= b.share then return a.share > b.share end return a.name < b.name end)
  return list, math.floor(ev + .5), pp and pp.n or 0
end
ns.Tips.Add("object", "fishPool", function(tt, data, out)
  if S.Get("fishing", "pooltip") == false or not F.Knows() then return end
  local fs = _G.GameTooltipTextLeft1; local nm = fs and A.Str(A.Safe(fs.GetText, fs)); if not nm or not isPool(nm) then return end
  F.lastPool = { name = nm, t = A.Num(A.Safe(_G.GetTime)) or 0, zone = F.Zone() }
  local list, ev, seen = F.PoolInfo(nm)
  if #list == 0 then ns.Tips.Line(out, "Pool worth: cast here to learn", nil, .7, .7, .75); return end
  ns.Tips.Line(out, "Worth per catch", ev > 0 and A.Money(ev, "colour") or "nothing to a vendor", .3, .85, .45)
  for i = 1, math.min(3, #list) do
    local e = list[i]; ns.Tips.Line(out, ("%s %d%%"):format(e.name, math.floor(e.share * 100 + .5)), e.worth > 0 and A.Money(e.worth, "colour") or "-", .85, .85, .9)
  end
  ns.Tips.Line(out, seen > 0 and ("From %d of your catches here"):format(seen) or "Guessed from your catches: cast here to learn", nil, .55, .55, .6)
end)
function F.Session() return session end
function F.ZoneCaught() local z = F.Zone(); local zz = z and db().zones[z]; return zz and zz.items or {}, zz and zz.n or 0 end
function F.Life() return mine().life, db().life end      -- this character, every character
function F.Card(force)   -- force: the Show the log button (shows it even when the feature is off or not for this character)
  if not force and (not ns.Modules.IsOn("fishing") or not S.Get("fishing", "log")) then return end
  if S.Get("fishing", "panel") ~= false and ns.FishPanel then ns.FishPanel.Paint(force and true or nil); return end
  local total, list = F.Totals()
  local rows = { { type = "count", text = ("Caught this session: %d"):format(session.count) }, { type = "worth", text = "Worth to a vendor: " .. A.Money(total, "colour") } }
  for i = 1, math.min(3, #list) do local r = list[i]; rows[#rows + 1] = { type = "item", text = ("%s x%d"):format(r.e.link or r.e.name, r.e.n) } end
  rows[#rows + 1] = { type = "here", text = F.Here() }
  local l = mine().life; rows[#rows + 1] = { type = "life", text = ("All time: %d catches, %s"):format(l.n, A.Money(l.worth, "colour")) }
  ns.Dock.Show("fishlog", { title = "Fishing", icon = "Interface\\Icons\\Trade_Fishing", w = 320, rows = rows, buttons = { { "Reset session", F.Reset } },
    tip = "What you caught this session and what it is worth. Right-click to snooze.",
    lineTypes = { { key = "count", label = "Catches" }, { key = "worth", label = "Worth" }, { key = "item", label = "Best catches" }, { key = "here", label = "What bites here" }, { key = "life", label = "All time" } } })
end
function F.Reset() fresh(); F.Card() end
function F.OnEvent(ev)
  if ev ~= "LOOT_OPENED" or not F.Caught() then return end
  local n = A.Num(A.Safe(_G.GetNumLootItems)) or 0
  for i = 1, math.min(n, 20) do
    local st = _G.GetLootSlotType and A.Safe(_G.GetLootSlotType, i)
    if st == nil or st == 1 then
      local icon, name, qty = A.Safe(_G.GetLootSlotInfo, i); local link = _G.GetLootSlotLink and A.Safe(_G.GetLootSlotLink, i)
      F.Record(type(link) == "string" and link or nil, A.Str(name), icon, qty)
    end
  end
  if ns.FishExtras then ns.FishExtras.OnCatch() end
  F.Card()
end
function F.OnLogin()
  db().sess = nil      -- the old shared one: nobody can say whose it was
  local d = mine(); if type(d.sess) == "table" and type(d.sess.items) == "table" and type(d.sess.order) == "table" then session = d.sess else fresh() end
  if stale() then fresh() end   -- the session is saved, so a /reload in the middle of fishing does not lose it
  if ns.FishExtras then ns.FishExtras.OnLogin() end if ns.FishButton then ns.FishButton.OnLogin() end end
function F.Gate() return F.Caught() end
function F.Preview()
  ns.Preview.Show("fishing", "Fishing log preview", function(p)
    p:Box(0, 0, 320, 86, .09, .09, .12, .96); p:Icon(6, 6, 24, "Interface\\Icons\\Trade_Fishing"); p:Text(36, 6, "Fishing", 1, 1, 1)
    p:Text(36, 24, "Caught this session: 14", .8, .8, .85, 270); p:Text(36, 40, "Worth to a vendor: 52s", .8, .8, .85, 270); p:Text(36, 56, "Here: Raw Longjaw Mud Snapper 60%", .7, .7, .75, 270)
  end)
end
S.Define("fishing", {
  { key = "panel", default = true, kind = "check", label = "Session panel", tip = "Fishing session panel. The one window with your skill, what you just caught, the lure, catches, value and gold per hour, and buttons to cast, lure and put your weapons back. Off: the small log card instead.", tab = "Log" },
  { key = "pooltip", default = true, kind = "check", label = "Pool tooltip", tip = "Point at a fishing pool (a School, wreckage, an oil spill) and the tooltip says what a catch from it is worth, and what it gave you before. It learns from your own catches: it credits the pool you pointed at in the last minute and a half.", tab = "Log" },
  { key = "zoneFish", default = true, kind = "check", label = "Zone fish", tip = "The fishing window shows everything that can be caught in the zone you are in, per kind of water (coast, inland), with the chance. The water you stand at is lit. Point at a fish for its tooltip.", tab = "Log" },
  { key = "log", default = true, kind = "check", label = "Fishing log card", tip = "A card with what you caught this session, what it is worth and what bites here. Right-click to snooze.", tab = "Log" },
  { key = "button", default = false, kind = "check", label = "Button", tip = "Fishing button and key. A Fish button (and the Interact key, or a spare key) that equips your pole, puts on the best lure and casts; the same key reels in. Out of combat only. Mentor never changes your saved bindings.", tab = "Button" },
  { key = "window", default = true, kind = "check", label = "Fishing bar", tip = "Show the fishing bar. The small movable bar: while a pole is in your bags it is just an icon (click to equip it); with the pole on it shows the next step, your skill and the lure. Drag to move it.", tab = "Button" },
  { key = "sndcatch", default = false, kind = "check", label = "Sound: a catch", tip = "Plays one of the game's own alert sounds when you land something. Off until you switch it on.", tab = "Alerts" },
  { key = "sndescape", default = false, kind = "check", label = "Escape sound", tip = "Sound: a fish got away. Plays an alert when the line ends and nothing was caught.", tab = "Alerts" },
  { key = "sndremind", default = false, kind = "check", label = "Recast sound", tip = "Sound: time to cast again. Plays an alert 20 seconds after a catch if you have not cast again.", tab = "Alerts" },
  { key = "splash", default = false, kind = "check", label = "Loud splash", tip = "Louder splash while you fish. While a line is out: effects at full, music and ambience a quarter of what they were. Your own volumes come back 30 seconds after your last cast.", tab = "Alerts" },
  { key = "mark", default = true, kind = "check", label = "Bobber icon", tip = "Fishing icon above your bobber. Replaces the game's cogwheel with a bobbing fishing icon above your own bobber. Needs the game's Interact key switched on.", tab = "Alerts" },
  { key = "autoloot", default = false, kind = "check", label = "Auto-loot", tip = "Auto-loot while a pole is equipped. Turns the game's auto-loot on while you hold a fishing pole and puts it back after.", tab = "Button" },
  { key = "restore", default = true, kind = "check", label = "Weapons back", tip = "Window: weapons-back button. Shows the small button that puts your earlier weapons back on.", tab = "Button" },
  { key = "lure", default = true, kind = "check", label = "Best lure", tip = "Put on the best lure. Before casting, puts on the best lure you have that your Fishing skill allows.", tab = "Button" },
  { key = "key", default = "", kind = "input", label = "Fishing key", tip = "Fishing key (blank: Interact key). Your own key for Cast / Reel in, for example SHIFT-= or CTRL-F5 or BUTTON4. Blank uses the game's Interact key. Easier: Fishing page, Set fishing key, then press the key you want.", tab = "Button" },
  { key = "interact", default = true, kind = "check", label = "Interact key", tip = "Use the Interact key. Fishes and reels in with the game's own Interact key while a pole is equipped. Off: Mentor picks a spare unused key instead.", tab = "Button" },
})
ns.Mark("Helpers/FishLog")

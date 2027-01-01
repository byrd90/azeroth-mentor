-- Disenchant advice for Enchanters (ported from the 4.6 Disenchant). Mentor LEARNS what disenchanting gives (it watches your own disenchants: which dust / essence / shard,
-- how many, for which quality and item level) and compares the mats' price with what the item sells for. A starting table ships (DeSeed.lua, Classic-era item levels 5-65),
-- so advice works from the first item; every disenchant you do takes over from it, bit by bit. Prices come from Auctionator / TSM or Mentor's own Auction House scan.
local ns = AzerothMentor5NS
local DE = {}
ns.Disenchant = DE
local S, A = ns.Settings, ns.Api
local SPELL_ID = 13262
local function get(k) return S.Get("disenchant", k) end
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.de or { s = {}, n = 0 }; AzerothMentor5DB.m.de = d; d.s = d.s or {}; return d end
local function gold(c) c = tonumber(c) or 0; if c >= 10000 then return ("%.1fg"):format(c / 10000) elseif c >= 100 then return ("%ds"):format(math.floor(c / 100)) end return c .. "c" end
local function coins(c) return ns.Api.Money(tonumber(c) or 0, "icons") end      -- 5.0.322: tooltip lines show the game's coin pictures
local function skill(name) local p = ns.State.Professions()[name]; return p and p.rank or 0 end
function DE.IsEnchanter() return skill("Enchanting") > 0 or ns.Api.SpellKnown(13262) == true end      -- knowing the Disenchant spell is enough
function DE.IsTailor() return skill("Tailoring") > 0 end
local function on() return ns.Modules.IsOn("disenchant") end

-- what can be disenchanted: green or better armor and weapons (not shirts, tabards or bags)
local NOSLOT = { INVTYPE_FINGER = true, INVTYPE_NECK = true, INVTYPE_TRINKET = true, INVTYPE_RELIC = true, INVTYPE_AMMO = true, INVTYPE_QUIVER = true, INVTYPE_THROWN = true }
local NODE = { [5387] = true }   -- Enchanted Moonstalker Cloak: looks disenchantable but is not
-- 5.0.622: what the GAME says about an item, read from its own tooltip ("Disenchantable" / "Cannot be disenchanted"). On Forever rings, necklaces and
-- trinkets CAN be disenchanted (the tooltip says so), so the old fixed "never" list for those slots was wrong here. true / false / nil (the tooltip does not say).
local tipC = {}
local function tipSays(link, id)
  if id and tipC[id] ~= nil then return tipC[id] or nil, tipC[id] == false end
  local T = _G.C_TooltipInfo
  if not (T and T.GetHyperlink) then return nil end
  local ok, d = pcall(T.GetHyperlink, link:match("(item:[%-%d:]+)") or link)
  if not (ok and type(d) == "table" and type(d.lines) == "table") then return nil end
  local yes, no = _G.ITEM_DISENCHANT_ANY_SKILL or "Disenchantable", _G.ITEM_DISENCHANT_NOT_DISENCHANTABLE or "Cannot be disenchanted"
  local minPat = type(_G.ITEM_DISENCHANT_MIN_SKILL) == "string" and _G.ITEM_DISENCHANT_MIN_SKILL:gsub("%%s", ".+"):gsub("%%d", "%%d+") or nil
  local ans
  for _, l in ipairs(d.lines) do
    local t = l and l.leftText
    if type(t) == "string" and not A.IsSecret(t) then
      t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
      if t == no then ans = false; break end
      if t == yes or (minPat and t:find(minPat)) then ans = true end
    end
  end
  if id and ans ~= nil then tipC[id] = ans end
  return ans or nil, ans == false
end
local function info(link)
  if type(link) ~= "string" then return nil end
  local id = tonumber(link:match("item:(%d+)")); if id and (NODE[id] or (db().never and db().never[id]) or (db().ignore and db().ignore[id])) then return nil end
  local it = A.ItemInfo(link:match("(item:[%-%d:]+)") or link); if not it then return nil end
  local q = it.quality or 0
  if q < 2 or q > 4 then return nil end
  if it.classID ~= 2 and it.classID ~= 4 then return nil end
  if not it.loc or it.loc == "" or it.loc == "INVTYPE_BAG" or it.loc == "INVTYPE_BODY" or it.loc == "INVTYPE_TABARD" then return nil end
  local says, saysNo = tipSays(link, id)
  if saysNo then return nil end                              -- the game's own tooltip: "Cannot be disenchanted"
  if NOSLOT[it.loc] and not says then return nil end         -- rings, necklaces, trinkets, relics: only when the game's tooltip says "Disenchantable"
  return { name = it.name, q = q, ilvl = it.ilvl or 0, kind = it.classID == 2 and "W" or "A", sell = it.sell or 0 }
end
-- the ignore list: items you never want offered (not in the window, the vendor card or the tooltip advice)
function DE.Ignore(link, on)
  local id = type(link) == "string" and tonumber(link:match("item:(%d+)")) or tonumber(link); if not id then return end
  local d = db(); d.ignore = d.ignore or {}
  if on then d.ignore[id] = (type(link) == "string" and link:match("%[(.-)%]")) or tostring(id) else d.ignore[id] = nil end
  cand = nil
end
function DE.IsIgnored(link) local id = type(link) == "string" and tonumber(link:match("item:(%d+)")); return id and db().ignore and db().ignore[id] and true or false end
function DE.IgnoreList() local o = {}; for id, n in pairs(db().ignore or {}) do o[#o + 1] = { id = id, name = tostring(n) } end table.sort(o, function(a, b) return a.name < b.name end) return o end
function DE.Can(link) return info(link) ~= nil end
-- keep: gear you should not destroy. An upgrade, or it fills an empty slot (no weapon equipped), or you can wear it soon.
-- Returns a short reason, or nil when it is fine to disenchant.
local KEEPWHY = { upgrade = "it is an upgrade for you", empty = "you have nothing equipped in that slot", pending = "you will be able to use it soon", later = "you will be able to use it soon" }
function DE.Keep(link)
  if type(link) ~= "string" or not info(link) then return nil end
  if ns.Items and ns.Items.Locked and ns.Items.Locked(tonumber(link:match("item:(%d+)"))) then return "you locked it" end
  if not (ns.Gear and ns.Gear.Compare) then if ns.Load then pcall(ns.Load, "items") end end
  if not (ns.Gear and ns.Gear.Compare) then return nil end
  local ok, c = pcall(ns.Gear.Compare, link)
  if ok and type(c) == "table" then return KEEPWHY[c.kind] end
  return nil
end
local function keyOf(q, ilvl, kind) return q .. ":" .. (math.floor((tonumber(ilvl) or 0) / 5) * 5) .. ":" .. kind end

-- ---------- learning ----------
local pending
function DE.Record(f, got)   -- f = info(); got = { [itemID] = count }
  if not (f and type(got) == "table") then return end
  local d = db(); local k = keyOf(f.q, f.ilvl, f.kind)
  local s = d.s[k] or { n = 0, m = {} }; d.s[k] = s
  s.n = s.n + 1; d.n = (d.n or 0) + 1
  for id, c in pairs(got) do id = tonumber(id); if id and tonumber(c) then s.m[id] = (s.m[id] or 0) + c end end
end
local function readLoot()
  local got = {}
  local n = A.Num(A.Safe(_G.GetNumLootItems)) or 0
  for i = 1, math.min(n, 8) do
    local link = A.Safe(_G.GetLootSlotLink, i)
    local _, _, qty = A.Safe(_G.GetLootSlotInfo, i)
    local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
    if id then got[id] = (got[id] or 0) + (tonumber(qty) or 1) end
  end
  return got
end

-- ---------- value ----------
local function priceOf(id)
  local v = ns.Verdict and ns.Verdict.AH and ns.Verdict.AH("item:" .. id); if v then return v end
  if ns.Prices and ns.Prices.Own then local p = ns.Prices.Own(id); if tonumber(p) then return p end end
end
local SEEDW = 6   -- the starting table counts like this many disenchants, so your own data takes over after a handful
local function mix(f)
  local d = db(); if not f then return nil end
  local own = d.s[keyOf(f.q, f.ilvl, f.kind)]
  if not own then   -- the nearest item-level step of the same quality and kind
    local best
    for k, v in pairs(d.s) do
      local q, b, kind = k:match("^(%d+):(%d+):(%a)$")
      if tonumber(q) == f.q and kind == f.kind then local gap = math.abs(tonumber(b) - f.ilvl); if gap <= 10 and (not best or gap < best[1]) then best = { gap, v } end end
    end
    own = best and best[2]
  end
  local DS = ns.DeSeed
  local row = DS and DS.Row(f.q, f.kind, f.ilvl)
  local n = own and own.n or 0
  if not row and n < 2 then return nil, n end
  local exp, w = {}, n
  if row then local se = DS.Expected(row); w = n + SEEDW; for id, e in pairs(se) do exp[id] = e * SEEDW end end
  for id, c in pairs(own and own.m or {}) do exp[id] = (exp[id] or 0) + c end
  for id in pairs(exp) do exp[id] = exp[id] / w end
  return exp, n, row ~= nil, row
end
function DE.Value(f)
  local exp, ownN, seeded = mix(f)
  if not exp then return nil, ownN or 0 end
  local total, priced = 0, true
  for id, c in pairs(exp) do local p = priceOf(id); if p then total = total + c * p elseif c >= .06 then priced = false end end   -- a mat you almost never get does not stop the verdict
  return total, ownN, priced, seeded
end
function DE.Gives(f) local DS = ns.DeSeed; local row = DS and f and DS.Row(f.q, f.kind, f.ilvl); return row and DS.Text(row) or nil end
-- "de", "sell", or nil (not enough to say)
function DE.Verdict(link)
  local f = info(link); if not f then return nil end
  if DE.Keep(link) then return nil end
  local v, n, priced = DE.Value(f)
  if not v then return nil, nil, n, f end
  local sell = f.sell
  local ah = ns.Verdict and ns.Verdict.AH and ns.Verdict.AH(link); if ah and ah > sell then sell = ah end
  if priced and v > sell * 1.15 then return "de", v, n, f, sell end
  if priced then return "sell", v, n, f, sell end
  return nil, v, n, f, sell
end
-- "profit": enough disenchants seen to know the mats are worth more than the sale. "mats": no price data, the piece is not for you and sells for little.
function DE.Reason(link)
  if not (on() and DE.IsEnchanter()) then return nil end
  local f = info(link); if not f then return nil end
  if DE.Keep(link) then return nil end
  local vd = DE.Verdict(link)
  if vd == "de" then return "profit" end
  if vd == "sell" then return nil end
  if ns.Gear and ns.Gear.Compare then
    local ok, c = pcall(ns.Gear.Compare, link)
    if ok and type(c) == "table" and (c.kind == "upgrade" or c.kind == "empty" or c.kind == "pending" or c.kind == "later") then return nil end
  end
  if f.sell > 50000 then return nil end   -- worth more sold or auctioned
  if skill("Enchanting") >= 300 then return nil end
  return "mats"
end
local cand, candT
function DE.Candidates(force)
  if cand and not force and (A.Now() - (candT or 0)) < 4 then return cand end
  local out = {}
  if on() and DE.IsEnchanter() then
    A.EachBagSlot(function(b, sl, info2)
      if #out < 60 and info2.link then
        local ok, why = pcall(DE.Reason, info2.link)
        if ok and why then local _, v, n2, f, sell = DE.Verdict(info2.link); out[#out + 1] = { link = info2.link, bag = b, slot = sl, why = why, value = v, sell = sell or (f and f.sell) or 0, seen = n2 } end
      end
    end)
    table.sort(out, function(x, y) if x.why ~= y.why then return x.why == "profit" end return ((x.value or 0) - (x.sell or 0)) > ((y.value or 0) - (y.sell or 0)) end)
  end
  cand, candT = out, A.Now()
  return out
end
function DE.Count() return #DE.Candidates() end

-- ---------- at a vendor: one card ----------
function DE.VendorAdvice()
  if not (on() and DE.IsEnchanter() and get("vendorCard") ~= false) then return end
  local rows, links = {}, {}
  A.EachBagSlot(function(_, _, i2) if i2.link then links[#links + 1] = i2.link end end)
  for _, link in ipairs(links) do
    local vd, v, _, f, sell = DE.Verdict(link)
    if vd == "de" then rows[#rows + 1] = { link = link, v = v, sell = sell, gain = v - sell } end
  end
  table.sort(rows, function(a, b) return a.gain > b.gain end)
  if #rows == 0 then ns.Dock.Hide("deadvice"); return end
  local body = {}
  for i = 1, math.min(#rows, 6) do local r = rows[i]; body[#body + 1] = { type = "item", text = ("%s: disenchant ~%s, sells ~%s"):format(r.link, gold(r.v), gold(r.sell)) } end
  if #rows > 6 then body[#body + 1] = { type = "item", text = ("...and %d more"):format(#rows - 6) } end
  if DE.IsTailor() then body[#body + 1] = { type = "tailor", text = "As a Tailor: green cloth gear you craft yourself can be disenchanted for Enchanting mats too." } end
  ns.Dock.Show("deadvice", { icon = "Interface\\Icons\\Spell_Holy_RemoveCurse", title = "Disenchant", rows = body, w = 360,
    tip = "These items are worth more as Enchanting mats than at the vendor. Right-click to snooze.", lineTypes = { { key = "item", label = "Items" }, { key = "tailor", label = "Tailor note" } } })
end

-- ---------- tooltip ----------
-- the game prints "Cannot be disenchanted" on such an item: learn it from the tooltip, so no list is needed
local function tipSaysNo(tt, link)
  if not tt then return false end      -- a live preview has no tooltip
  local want = _G.ITEM_DISENCHANT_NOT_DISENCHANTABLE or "Cannot be disenchanted"
  local name = tt.GetName and tt:GetName(); if not name then return false end
  local n = tt.NumLines and tt:NumLines() or 0
  for i = 1, math.min(n, 40) do
    local fs = _G[name .. "TextLeft" .. i]
    local t = fs and fs.GetText and fs:GetText()
    if type(t) == "string" and not A.IsSecret(t) and t == want then
      local id = tonumber(tostring(link):match("item:(%d+)"))
      if id then local d = db(); d.never = d.never or {}; d.never[id] = true end
      return true
    end
  end
  return false
end
ns.Tips.Add("item", "disenchant", function(tt, data, out)
  if not (on() and DE.IsEnchanter()) or get("tip") == false then return end
  local link = data and data.link or (data and data.hyperlink); if not link then return end
  if tipSaysNo(tt, link) then return end
  local kw = DE.Keep(link)
  if kw then ns.Tips.Line(out, "Mentor: do not disenchant, " .. kw .. ".", nil, 1, .35, .3); return end
  local vd, v, n, f, sell = DE.Verdict(link)
  if not f then return end
  -- 5.0.631: say it once. A tooltip that already lists what the item disenchants into (the game or another add-on) does not get Mentor's line as well,
  -- and "sell it ~X" is left out when the Sell where line already gives the price.
  local hasGives = ns.Tips.Shows and ns.Tips.Shows("disenchants into", tt)
  local hasSell = false
  for _, l in ipairs(out) do if type(l) == "table" and type(l.left) == "string" and l.left:find("^Sell where") then hasSell = true end end
  if get("gives") ~= false and not hasGives then local g = DE.Gives(f); if g then ns.Tips.Line(out, "Mentor: disenchants into " .. g, nil, .7, .85, 1) end end
  if vd == "de" then ns.Tips.Line(out, ("Mentor: disenchant ~%s beats selling ~%s (%s)"):format(coins(v), coins(sell), n > 0 and (n .. " disenchants seen") or "starting estimate"), nil, .4, 1, .5)
  elseif vd == "sell" then if not hasSell then ns.Tips.Line(out, ("Mentor: sell it ~%s (disenchant ~%s)"):format(coins(sell), coins(v)), nil, .75, .9, .6) end
  elseif DE.Reason(link) == "mats" then ns.Tips.Line(out, "Mentor: not for you and cheap to sell. Disenchant it for mats to level Enchanting and make enchants.", nil, .4, 1, .5)
  else ns.Tips.Line(out, "Mentor: disenchant a few like this and it will tell you whether to sell or disenchant.", nil, .6, .6, .65) end
end)

function DE.Summary()
  local d = db(); local L = { ("Disenchant advice | module %s | enchanter: %s | disenchants watched: %d | starting table: %s"):format(ns.Modules.StatusText("disenchant"), tostring(DE.IsEnchanter()), d.n or 0, ns.DeSeed and "loaded" or "missing") }
  for k, s in pairs(d.s) do L[#L + 1] = ("  %s: %d disenchants"):format(k, s.n) end
  L[#L + 1] = "bag candidates: " .. DE.Count()
  return table.concat(L, "\n")
end
function DE.Preview()
  ns.Preview.Show("disenchant", "Disenchant advice preview", function(p) p:Box(0, 0, 320, 44, .09, .09, .12, .96); p:Text(8, 6, "Mentor: disenchants into 2-3x Strange Dust (75%)", .7, .85, 1, 300); p:Text(8, 24, "Mentor: disenchant ~42s beats selling ~18s", .4, 1, .5, 300) end)
end

-- the "are you sure" popup: the cast is stopped first; Yes lets that item through for 30 seconds and tries to disenchant it right away
local allow = {}
local function slotOf(id)
  local bag, slot
  A.EachBagSlot(function(b, sl, i2) if not bag and i2.link and tostring(i2.link:match("item:(%d+)")) == id then bag, slot = b, sl end end)
  return bag, slot
end
local function ask(it, why)
  local id = it.link:match("item:(%d+)"); if not id then return end
  local P = _G.StaticPopupDialogs; if not (P and _G.StaticPopup_Show) then return end
  P["AM5_DE_SURE"] = P["AM5_DE_SURE"] or {
    text = "%s", button1 = "Disenchant anyway", button2 = "Keep it", timeout = 0, whileDead = false, hideOnEscape = true, preferredIndex = 3,
    OnAccept = function(self, d)
      if type(d) ~= "table" then return end
      allow[d.id] = A.Now() + 30      -- the item is let through; click it again (the game does not let an add-on start the cast for you)
      if ns.Items and ns.Items.PaintBags then pcall(ns.Items.PaintBags) end
    end,
  }
  local nm = (it.link:match("%[(.-)%]")) or it.name or "That item"
  local sp = (_G.C_Spell and _G.C_Spell.GetSpellName and A.Safe(_G.C_Spell.GetSpellName, SPELL_ID)) or (ns.Api.Old.GetSpellInfo and A.Safe(ns.Api.Old.GetSpellInfo, SPELL_ID)) or "Disenchant"
  _G.StaticPopup_Show("AM5_DE_SURE", ("Mentor: are you sure you want to disenchant %s?\n\nMentor says keep it: %s.\n\nNothing was disenchanted. Choose Disenchant anyway, then click the item again."):format(nm, why), nil, { id = id, spell = type(sp) == "string" and sp or "Disenchant" })
end

-- called by the bag overlay just before a bag item is clicked while Disenchant waits for an item: true = blocked (the popup is up)
function DE.Allowed(link) local id = type(link) == "string" and link:match("item:(%d+)"); return id and allow[id] and allow[id] > A.Now() and true or false end
function DE.Guard(link)
  if not (on() and get("guard") ~= false and type(link) == "string") then return false end
  local id = link:match("item:(%d+)"); if id and allow[id] and allow[id] > A.Now() then return false end
  local kw = DE.Keep(link); if not kw then return false end
  ask({ link = link, name = link:match("%[(.-)%]") }, kw)
  return true
end

local listening
local function listen()   -- events only for characters that can disenchant (Enchanting or Tailoring)
  if listening then return end listening = true
  -- a Disenchant cast: by id, or by the spell's name (the id can differ on a client)
  local function isDE(id)
    if tonumber(id) == SPELL_ID then return true end
    local nm = id and ((_G.C_Spell and _G.C_Spell.GetSpellName and A.Safe(_G.C_Spell.GetSpellName, id)) or (ns.Api.Old.GetSpellInfo and A.Safe(ns.Api.Old.GetSpellInfo, id)))
    local mine = (_G.C_Spell and _G.C_Spell.GetSpellName and A.Safe(_G.C_Spell.GetSpellName, SPELL_ID)) or (ns.Api.Old.GetSpellInfo and A.Safe(ns.Api.Old.GetSpellInfo, SPELL_ID))
    return type(nm) == "string" and nm ~= "" and nm == mine
  end
  local function allowed(link) local id = link and link:match("item:(%d+)"); return id and allow[id] and allow[id] > A.Now() end
  -- the item being disenchanted is locked while the spell works on it: find it there when the event does not name it
  ns.Ev.On("UNIT_SPELLCAST_SENT", "disenchant", function(_, unit, a2, _, a4)
    if not on() or unit ~= "player" or not isDE(a4) then return end
    local it
    if type(a2) == "string" and a2 ~= "" then
      it = A.ItemInfo(a2)
      if not (it and it.link) then
        it = nil; A.EachBagSlot(function(_, _, i2) if not it and i2.link and i2.link:match("%[(.-)%]") == a2 then it = { link = i2.link, name = a2 } end end)
      end
    end
    local f = it and it.link and info(it.link)
    pending = f and { f = f, t = A.Now() } or nil
  end)
  ns.Ev.On("LOOT_OPENED", "disenchant", function()
    if not on() or not pending then return end
    if A.Now() - pending.t < 12 then local f = pending.f; pending = nil; pcall(DE.Record, f, readLoot()) end
  end)
  ns.Ev.On("CURRENT_SPELL_CAST_CHANGED", "disenchant", function() if ns.DEWin then ns.DEWin.OnSpell() end end)      -- pressing Disenchant opens the window
  ns.Ev.On("MERCHANT_SHOW", "disenchant", function() if on() then ns.Sched.After(1, function() pcall(DE.VendorAdvice) end) end end)
end
ns.Ev.Login("disenchant", function() if DE.IsEnchanter() or DE.IsTailor() then listen() end end)
S.Define("disenchant", {
  { key = "tip", default = true, kind = "check", label = "Advice line", tip = "Advice on item tooltips. On armor and weapons: what disenchanting gives and whether to disenchant or sell.", tab = "Advice", preview = true },
  { key = "gives", default = true, kind = "check", label = "Gives", tip = "Line: what it disenchants into. The mats an item gives, from the starting table.", tab = "Advice", preview = true },
  { key = "window", default = true, kind = "check", label = "Window", tip = "Pressing the Disenchant spell opens a window with every item in your bags that can be disenchanted. Left-click an item to disenchant it, right-click to use it. It stays open until you close it.", tab = "Advice" },
  { key = "guard", default = true, kind = "check", label = "Protect upgrades", tip = "Stops the Disenchant spell and asks if you are sure when the item is an upgrade, fills an empty slot (for example no weapon equipped) or will be usable soon, and marks it KP while the spell waits for an item. Choose Disenchant anyway in the popup if you really mean it.", tab = "Advice" },
  { key = "vendorCard", default = true, kind = "check", label = "Card at a vendor", tip = "When you open a vendor: the items in your bags worth more as Enchanting mats than sold.", tab = "Advice" },
})
ns.Mark("Extras/Disenchant")

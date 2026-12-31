-- Mana coach: when your mana is low and you are out of combat, a card says so and offers the best drink from your bags (a Use button, one press = one use by you).
-- It also warns when you have no drink left or only a few, and in a fight when mana is nearly gone and you carry a potion. Works for every class that has a mana bar.
-- Runs only on events (mana changes, leaving or entering combat, bag changes), each coalesced; nothing runs while the card is not needed.
local ns = AzerothMentor5NS
local C = {}
ns.ManaCoach = C
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("manacoach", k) end
local LT = { { key = "mana", label = "Mana" }, { key = "drink", label = "Drink" }, { key = "stock", label = "Stock" }, { key = "potion", label = "Potion" } }
local function mana()
  local mx = A.Num(A.Safe(_G.UnitPowerMax, "player", 0)) or 0
  if mx <= 0 then return nil end
  local cur = A.Num(A.Safe(_G.UnitPower, "player", 0)); if not cur then return nil end      -- 5.0.716: hidden or not known is not "empty"
  return cur, mx, math.floor(cur / mx * 100 + .5)
end
local function hasBar() return (A.Num(A.Safe(_G.UnitPowerMax, "player", 0)) or 0) > 0 end
local function drinkCount(d, all)
  local n = 0; for _, it in ipairs(all or {}) do if it.kind == "drink" then n = n + (it.count or 0) end end
  return n
end
local function tex(it) return it and ns.Api.Old.GetItemIcon and A.Safe(ns.Api.Old.GetItemIcon, it.id) or "Interface\\Icons\\INV_Drink_04" end
function C.Build(force)
  local cur, mx, pct = mana()
  if not cur then return nil end
  if A.Yes(_G.UnitIsDeadOrGhost, "player") then return nil end
  if not force and not A.InCombat() then
    if A.Yes(_G.UnitOnTaxi, "player") then return nil end      -- nothing to drink on a flight
    if cur <= 0 then      -- the game says 0 for a moment after a loading screen or a take-off: ask again instead of showing it (real mana climbs above 0 within a tick)
      if (C.zero or 0) < 5 then C.zero = (C.zero or 0) + 1; ns.Sched.After(2, function() C.Update(false) end) end
      return nil
    end
    C.zero = 0
  end
  if not force and ns.EatBar and ns.EatBar.Drinking and ns.EatBar.Drinking() then return nil end   -- 5.0.546: while you are drinking the Eat bar card shows it, no second card telling you to drink
  local MD = ns.ManaDrink; if not (MD and MD.Pick) then return nil end
  local d, p, all = MD.Pick()
  local rows, title = {}, ("Mana " .. pct .. "%")
  local low = tonumber(get("below")) or 40
  local combat = A.InCombat()
  if combat then
    if get("potion") ~= false and pct <= (tonumber(get("potionBelow")) or 20) then
      if p then rows[#rows + 1] = { type = "potion", icon = tex(p), text = ("|cffffd060Mana low:|r %s x%d"):format(p.name, p.count or 1), tip = { "Mana potion", "You are in a fight and nearly out of mana. Use " .. p.name .. " (your Mentor Mana key or macro presses it for you)." } }
      else rows[#rows + 1] = { type = "potion", text = "|cffff7766Mana low and no potion in your bags|r" } end
    end
  elseif pct < low or force then
    if get("drink") ~= false then
      if d then rows[#rows + 1] = { type = "drink", icon = tex(d), use = d.id, text = ("|cff7fd0ffDrink now:|r %s x%d"):format(d.name, d.count or 1), tip = { "Drink", "Mana is under " .. low .. "%. The Use button drinks " .. d.name .. " (one use, by you). Stand still until it ends." } }
      else rows[#rows + 1] = { type = "drink", text = "|cffff7766No drink in your bags|r", tip = { "No drink", "Buy water or conjure some before the next pull." } } end
    end
  end
  if get("stock") ~= false and (not combat) and pct < 95 or force then
    local n = drinkCount(d, all)
    local warn = tonumber(get("stockBelow")) or 10
    if n > 0 and n < warn then rows[#rows + 1] = { type = "stock", icon = tex(d), text = ("|cffffa040Only %d drink%s left|r"):format(n, n == 1 and "" or "s"), tip = { "Stock", "You carry " .. n .. " drinks. Restock soon." } } end
  end
  if #rows == 0 then return nil end
  return { title = title, rows = rows, pct = pct }
end
function C.Update(force)
  if not ns.Modules.IsOn("manacoach") or get("card") == false then ns.Dock.Hide("manacoach"); return end
  local b = C.Build(force)
  if not b then ns.Dock.Hide("manacoach"); return end
  ns.Dock.Show("manacoach", { title = b.title, icon = "Interface\\Icons\\INV_Drink_18", w = 250, fit = true, rows = b.rows, lineTypes = LT, force = force,
    tip = "Your mana is low: the best drink from your bags with a Use button, a warning when you are out of drinks or running low, and in a fight a mana potion when mana is nearly gone. Right-click to snooze." })
end
function C.Apply()
  if ns.Modules.IsOn("manacoach") and get("card") ~= false and hasBar() then
    local f = function() ns.Ev.Coalesce("manacoach", 1, function() C.Update(false) end) end
    ns.Ev.On("UNIT_POWER_UPDATE", "manacoach", function(_, unit, kind) if unit == "player" and (kind == nil or kind == "MANA") then f() end end)
    ns.Ev.On("PLAYER_REGEN_ENABLED", "manacoach", f); ns.Ev.On("PLAYER_REGEN_DISABLED", "manacoach", f); ns.Ev.On("BAG_UPDATE_DELAYED", "manacoach", f)
    for _, e in ipairs({ "PLAYER_CONTROL_LOST", "PLAYER_CONTROL_GAINED", "PLAYER_ENTERING_WORLD" }) do ns.Ev.On(e, "manacoach", f) end      -- a flight starts or ends, a loading screen
    f()
  else
    for _, e in ipairs({ "UNIT_POWER_UPDATE", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED", "BAG_UPDATE_DELAYED", "PLAYER_CONTROL_LOST", "PLAYER_CONTROL_GAINED", "PLAYER_ENTERING_WORLD" }) do ns.Ev.Off(e, "manacoach") end
    ns.Dock.Hide("manacoach")
  end
end
function C.OnLogin() S.OnChange("manacoach", "manacoach", C.Apply); C.Apply() end
function C.Sample()
  ns.Dock.Show("manacoach", { force = true, title = "Mana 32%", icon = "Interface\\Icons\\INV_Drink_18", w = 250, fit = true, lineTypes = LT,
    rows = { { type = "drink", icon = "Interface\\Icons\\INV_Drink_04", text = "|cff7fd0ffDrink now:|r Refreshing Spring Water x14" }, { type = "stock", icon = "Interface\\Icons\\INV_Drink_04", text = "|cffffa040Only 6 drinks left|r" } },
    tip = "A sample of the card." })
end
function C.Report()
  local cur, mx, pct = mana()
  local MD = ns.ManaDrink; local d, p, all = nil, nil, nil
  if MD and MD.Pick then d, p, all = MD.Pick() end
  return ("Mana coach check: module %s, card %s, mana bar %s (%s/%s = %s%%), in combat %s, drink %s, potion %s, drinks carried %d, card now %s"):format(
    tostring(ns.Modules.IsOn("manacoach")), tostring(get("card") ~= false), tostring(cur ~= nil), tostring(cur), tostring(mx), tostring(pct), tostring(A.InCombat()),
    d and d.name or "none", p and p.name or "none", drinkCount(d, all), C.Build(false) and "shown" or "not needed")
end
function C.Preview()
  ns.Preview.Show("manacoach", "Mana coach preview", function(p)
    p:Box(0, 0, 250, 62, .05, .06, .08, .9); p:Text(8, 8, "Mana 32%", 1, .82, .38, 230); p:Text(8, 28, "Drink now: Refreshing Spring Water x14", .5, .82, 1, 236)
  end)
end
S.Define("manacoach", {
  { key = "card", default = true, kind = "check", label = "Mana coach card", tip = "When your mana is low and you are out of combat, a card offers your best drink with a Use button. Only for classes with a mana bar.", tab = "Card", preview = true },
  { key = "below", default = 40, kind = "slider", min = 10, max = 80, step = 5, label = "Below", tip = "The card appears out of combat when your mana is under this percent.", tab = "Card", preview = true },
  { key = "drink", default = true, kind = "check", label = "Drink", tip = "Show the drink line (the best drink in your bags, or a warning when you carry none).", tab = "Card", preview = true },
  { key = "stock", default = true, kind = "check", label = "Stock", tip = "Warn when you carry only a few drinks.", tab = "Card", preview = true },
  { key = "stockBelow", default = 10, kind = "slider", min = 2, max = 40, step = 1, label = "Few", tip = "How many drinks count as running low.", tab = "Card" },
  { key = "potion", default = true, kind = "check", label = "Potion", tip = "In a fight, when mana is nearly gone, show the mana potion you carry.", tab = "Card", preview = true },
  { key = "potionBelow", default = 20, kind = "slider", min = 5, max = 50, step = 5, label = "Potion at", tip = "In combat the potion line shows at or under this mana percent.", tab = "Card" },
})
-- ---------- Druid (5.0.749): what a druid cannot see on the normal screen ----------
-- One small window that shows only what counts right now: your mana while you are a cat or bear (with a mark for every shift you can still pay), the free cast (Clearcasting), and how long your
-- heals still run on each friend. Beside it an Innervate button for the healer that lights up when their mana is low. In a fight the game hides mana and buffs from addons: the bar is filled and
-- coloured by the game itself, heals are timed from your own casts. Only druids load any of it running; nothing ticks while nothing is shown. (Lives in this file because a new file needs a full restart.)
do
  local D = {}; ns.Druid = D
  local function g(k) return S.Get("druid", k) end
  local function db() local d = AzerothMentor5DB; d.m = d.m or {}; d.m.druid = d.m.druid or {}; return d.m.druid end
  local W, BARW = nil, 196
  local win, sample, hots, sent, cost = nil, false, {}, {}, nil
  local function info(x) local C = _G.C_Spell; local i = C and C.GetSpellInfo and A.Safe(C.GetSpellInfo, x); return type(i) == "table" and i or nil end
  local function nameOf(id, en) local i = info(id); return i and A.Str(i.name) or en end
  local function iconOf(x) local i = info(x); return i and (i.iconID or i.originalIconID) or 134400 end
  local function knows(x) local i = info(x); return i and i.spellID and A.SpellKnown(i.spellID) or false end
  local function isDruid() local _, c = A.Safe(_G.UnitClass, "player"); return c == "DRUID" end
  local function ptype() return A.Num((A.Safe(_G.UnitPowerType, "player"))) or 0 end
  local function curves() return _G.C_CurveUtil and _G.C_CurveUtil.CreateColorCurve and _G.UnitPowerPercent and _G.CreateColor and _G.Enum and _G.Enum.LuaCurveType and true or false end
  -- a step curve of colours: { { from, r, g, b, a }, ... }, from = 0..1
  local made = {}
  local function steps(key, list)
    if made[key] then return made[key] end
    local c = _G.C_CurveUtil.CreateColorCurve(); if c.SetType then c:SetType(_G.Enum.LuaCurveType.Step) end
    for _, s in ipairs(list) do c:AddPoint(s[1], _G.CreateColor(s[2], s[3], s[4], s[5] or 1)) end
    made[key] = c; return c
  end
  -- what one shift costs, in mana (Cat Form, else Bear Form)
  local function shiftCost()
    local f = _G.C_Spell and _G.C_Spell.GetSpellPowerCost; if not f then return cost end
    for _, id in ipairs({ 768, 5487 }) do
      if knows(id) then
        local t = A.Safe(f, id)
        if type(t) == "table" and not A.IsSecret(t) then for _, e in ipairs(t) do local c = A.Num(e.cost); if c and c > 0 and (A.Num(e.type) or 0) == 0 then cost = c; return c end end end
      end
    end
    return cost
  end
  -- ---- the free cast ----
  -- Three ways to notice it, because the game may hide one of them in a fight: the buff itself, the game's own glow, and a spell that normally costs something costing nothing
  local base, glow, how = {}, {}, nil
  local function priceOf(id)
    local f = _G.C_Spell and _G.C_Spell.GetSpellPowerCost; local t = f and A.Safe(f, id); if type(t) ~= "table" or A.IsSecret(t) then return nil end
    local m; for _, e in ipairs(t) do local c = A.Num(e.cost); if c then m = math.max(m or 0, c) end end return m
  end
  function D.Free()
    if sample then return true end
    how = nil
    local C = _G.C_UnitAuras
    if C and C.GetPlayerAuraBySpellID then local ok, d = pcall(C.GetPlayerAuraBySpellID, 16870); if ok and d ~= nil then how = "buff"; return true end end
    if next(glow) then how = "glow"; return true end
    local p = ptype(); local id = p == 3 and 1082 or p == 1 and 6807 or 5176      -- Claw, Maul, Wrath
    if knows(id) then
      local c = priceOf(id)
      if c and c > 0 then base[id] = true elseif c == 0 and base[id] then how = "price"; return true end
    end
    return false
  end
  -- ---- heals over time, from your own casts ----
  local HOT = { { key = "rejuv", id = 774, en = "Rejuvenation", dur = 12 }, { key = "regrowth", id = 8936, en = "Regrowth", dur = 21 }, { key = "wild", en = "Wild Growth", dur = 7, group = true } }
  local byName
  local function hotNames()
    if byName then return byName end
    byName = {}
    for _, h in ipairs(HOT) do
      h.name = h.id and nameOf(h.id, h.en) or h.en; byName[h.name] = h
      local C = _G.C_Spell; local i = info(h.name); local t = i and C.GetSpellDescription and A.Str(A.Safe(C.GetSpellDescription, i.spellID))      -- the length your own tooltip gives (talents and sets change it)
      local n; for v in (t or ""):gmatch("over (%d+) sec") do n = tonumber(v) end
      if n and n >= 4 and n <= 60 then h.dur = n end
    end
    return byName
  end
  local function members() local u = { "player", "target", "focus" }; if A.Yes(_G.IsInRaid) then for i = 1, 40 do u[#u + 1] = "raid" .. i end else for i = 1, 4 do u[#u + 1] = "party" .. i end end return u end
  local function unitNamed(n) for _, u in ipairs(members()) do if A.Yes(_G.UnitExists, u) and A.Str((A.Safe(_G.UnitName, u))) == n then return u end end end
  local function short(n) return (n:gsub("%-.*$", "")) end
  local function me() return A.Str((A.Safe(_G.UnitName, "player"))) or "?" end
  function D.Sent(_, unit, target, guid)
    if unit ~= "player" or not guid or A.IsSecret(guid) then return end
    local t = A.Str(target); if t == "" then t = nil end
    if not t then t = A.Yes(_G.UnitExists, "target") and A.Yes(_G.UnitIsFriend, "player", "target") and A.Str((A.Safe(_G.UnitName, "target"))) or me() end
    sent = { guid = guid, who = short(t) }
  end
  function D.Cast(_, unit, guid, id)
    if unit ~= "player" or type(id) ~= "number" or A.IsSecret(id) then return end
    local nm = nameOf(id); if not nm then return end
    local who = sent.guid ~= nil and not A.IsSecret(guid) and sent.guid == guid and sent.who or nil
    local h = hotNames()[nm]
    if h then
      who = h.group and "Party" or who or me()
      local r = hots[who]; if not r then local u = not h.group and unitNamed(who); local _, c = nil, nil; if u then _, c = A.Safe(_G.UnitClass, u) end r = { who = who, unit = u, class = A.Str(c) }; hots[who] = r end
      r[h.key] = { t = A.Now(), dur = h.dur }; D.Show()
    elseif nm == nameOf(18562, "Swiftmend") and who and hots[who] then      -- only when the spell's own text says that it uses the heal up
      local C = _G.C_Spell; local t = C and C.GetSpellDescription and A.Str(A.Safe(C.GetSpellDescription, id)) or ""
      if t:lower():find("consum") then local r = hots[who]; if r.rejuv then r.rejuv = nil else r.regrowth = nil end D.Show() end
    end
  end
  -- { { who, class, rejuv = seconds left, regrowth =, wild = } }, the one that runs out first on top
  function D.List()
    if sample then return { { who = "Tamsin", class = "PRIEST", rejuv = 3, regrowth = 14 }, { who = "Rook", class = "WARRIOR", rejuv = 9 }, { who = "Party", wild = 5 } } end
    local now, out = A.Now(), {}
    for who, r in pairs(hots) do
      if r.unit and (A.Str((A.Safe(_G.UnitName, r.unit))) ~= who) then r.unit = unitNamed(who) end
      local dead = r.unit and A.Yes(_G.UnitIsDeadOrGhost, r.unit); local row, low = { who = who, class = r.class }, nil
      for _, h in ipairs(HOT) do
        local x = r[h.key]
        if x then
          local left = x.t + x.dur - now
          -- outside a fight the buff itself can be read: gone early means gone here too
          if left > 0 and now - x.t > 1.5 and r.unit and not h.group and not A.InCombat() and _G.C_UnitAuras and _G.C_UnitAuras.GetAuraDataBySpellName then
            local ok, d = pcall(_G.C_UnitAuras.GetAuraDataBySpellName, r.unit, h.name or h.en, "HELPFUL|PLAYER"); if ok and d == nil then left = 0 end
          end
          if left <= 0 or dead then r[h.key] = nil else row[h.key] = left; low = math.min(low or 99, left) end
        end
      end
      if low then row.low = low; out[#out + 1] = row else hots[who] = nil end
    end
    table.sort(out, function(a, b) if a.low ~= b.low then return a.low < b.low end return a.who < b.who end)
    return out
  end
  -- ---- the window ----
  local ROWS = 5
  local function build()
    if win then return win end
    W = ns.Window
    local f = W.New({ key = "druid", title = "Druid", w = BARW + 18, h = 80, noesc = true }); win = f
    local m = CreateFrame("Frame", nil, f.body); m:SetSize(BARW, 16); f.mana = m
    m.bg = W.fill(m, "BACKGROUND", "inset", 1); m.bg:SetAllPoints()
    m.bar = CreateFrame("StatusBar", nil, m); m.bar:SetAllPoints(); m.bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8"); m.bar:SetStatusBarColor(.20, .45, .85)
    m.top = CreateFrame("Frame", nil, m); m.top:SetAllPoints(); m.top:SetFrameLevel(m.bar:GetFrameLevel() + 2); m.marks = {}
    m.l = W.text(m.top, "GameFontHighlightSmall", "text"); m.l:SetPoint("LEFT", 5, 0); m.r = W.text(m.top, "GameFontHighlightSmall", "text"); m.r:SetPoint("RIGHT", -5, 0)
    m.top:EnableMouse(true); W.Tip(m.top, "Mana", "Your mana while you are in a form. Every mark is one more shift you can pay. Orange: one shift left. Red: none.", "ANCHOR_TOP")
    local c = CreateFrame("Frame", nil, f.body); c:SetSize(BARW, 20); f.free = c
    c.bg = W.fill(c, "BACKGROUND", { .10, .36, .30 }, 1, "field"); c.bg:SetAllPoints()
    c.ic = c:CreateTexture(nil, "ARTWORK"); c.ic:SetSize(16, 16); c.ic:SetPoint("LEFT", 3, 0); c.ic:SetTexCoord(.08, .92, .08, .92)
    c.t = W.text(c, "GameFontHighlightSmall", "text"); c.t:SetPoint("LEFT", 24, 0); c.t:SetText("|cff8ff0d0Free cast|r")
    c:EnableMouse(true); W.Tip(c, "Free", "Clearcasting: your next spell or ability costs nothing. Use it on an expensive one.", "ANCHOR_TOP")
    -- 5.0.799: your energy or rage in a form, and your Druid cooldowns as icons (the game draws the sweep itself, so it also works in a fight)
    local e = CreateFrame("Frame", nil, f.body); e:SetSize(BARW, 14); f.res = e
    e.bg = W.fill(e, "BACKGROUND", "inset", 1); e.bg:SetAllPoints()
    e.bar = CreateFrame("StatusBar", nil, e); e.bar:SetAllPoints(); e.bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    e.top = CreateFrame("Frame", nil, e); e.top:SetAllPoints(); e.top:SetFrameLevel(e.bar:GetFrameLevel() + 2)
    e.l = W.text(e.top, "GameFontHighlightSmall", "text"); e.l:SetPoint("LEFT", 5, 0); e.r = W.text(e.top, "GameFontHighlightSmall", "text"); e.r:SetPoint("RIGHT", -5, 0)
    e.top:EnableMouse(true); W.Tip(e.top, "Energy and rage", "Your energy as a cat, your rage as a bear.", "ANCHOR_TOP")
    local k = CreateFrame("Frame", nil, f.body); k:SetSize(BARW, 22); f.cds = k; k.b = {}
    f:HookScript("OnHide", function() if not D.hiding and not f:IsShown() then D.shut = true end end)      -- closed with the x: it stays closed until the next loading screen or until a setting is changed
    f.rows = {}
    for i = 1, ROWS do
      local r = CreateFrame("Frame", nil, f.body); r:SetSize(BARW, 18); f.rows[i] = r; r.cell = {}
      r.nm = W.text(r, "GameFontHighlightSmall", "text"); r.nm:SetPoint("LEFT", 2, 0); r.nm:SetJustifyH("LEFT"); r.nm:SetWidth(80); r.nm:SetWordWrap(false)
      for k, h in ipairs(HOT) do
        local x = CreateFrame("Frame", nil, r); x:SetSize(36, 16); r.cell[h.key] = x
        x.ic = x:CreateTexture(nil, "ARTWORK"); x.ic:SetSize(14, 14); x.ic:SetPoint("LEFT"); x.ic:SetTexCoord(.08, .92, .08, .92)
        x.t = W.text(x, "GameFontHighlightSmall", "text"); x.t:SetPoint("LEFT", 17, 0); x:SetPoint("LEFT", 84 + (k - 1) * 38, 0)
      end
      r:EnableMouse(true); W.Tip(r, "Heals", "Seconds left on your own heals, timed from your casts. Red: about to run out. With the Bloom talent a heal that runs out by itself heals once more, so do not renew it early.", "ANCHOR_TOP")
    end
    return f
  end
  -- ---- energy / rage ----
  local function resWanted()
    if g("res") == false then return false end
    if sample then return true end
    local p = ptype(); if p ~= 1 and p ~= 3 then return false end
    if A.InCombat() then return true end
    local c, m = A.Num(A.Safe(_G.UnitPower, "player", p)), A.Num(A.Safe(_G.UnitPowerMax, "player", p))
    if not (c and m) then return true end
    if p == 3 then return c < m end
    return c > 0
  end
  local function drawRes(e)
    local p = sample and 3 or ptype()
    local mx = sample and 100 or A.Num(A.Safe(_G.UnitPowerMax, "player", p)); local raw = sample and 60 or (select(2, pcall(_G.UnitPower, "player", p)))
    pcall(e.bar.SetMinMaxValues, e.bar, 0, mx or 100); pcall(e.bar.SetValue, e.bar, raw)
    if p == 3 then e.bar:SetStatusBarColor(.92, .76, .16) else e.bar:SetStatusBarColor(.78, .20, .18) end
    e.l:SetText(p == 3 and "Energy" or "Rage")
    local plain = A.Num(raw); if plain then e.r:SetText(tostring(plain)) elseif not pcall(e.r.SetFormattedText, e.r, "%s", raw) then e.r:SetText("") end
  end
  -- ---- cooldowns ----
  local CDS = { { 22812, "Barkskin" }, { 22842, "Frenzied Regeneration" }, { 5229, "Enrage" }, { 5211, "Bash" }, { 5209, "Challenging Roar" }, { 5217, "Tiger's Fury" }, { 1850, "Dash" }, { 16689, "Nature's Grasp" },
    { 29166, "Innervate" }, { 17116, "Nature's Swiftness" }, { 18562, "Swiftmend" }, { 20484, "Rebirth" }, { 740, "Tranquility" }, { 16914, "Hurricane" } }
  local cdKnown
  local function cdList()
    if cdKnown then return cdKnown end
    local out = {}
    for _, c in ipairs(CDS) do
      local i = info(c[2]); local id = (i and i.spellID and A.SpellKnown(i.spellID) and i.spellID) or (knows(c[1]) and c[1]) or nil
      if id then out[#out + 1] = { id = id, name = (i and A.Str(i.name)) or c[2], icon = iconOf(id) } end
    end
    if #out > 0 then cdKnown = out end
    return out
  end
  local function cdOf(id)
    local C = _G.C_Spell
    if C and C.GetSpellCooldown then local t = A.Safe(C.GetSpellCooldown, id); if type(t) == "table" then return t.startTime, t.duration end end
    if _G.GetSpellCooldown then local s2, d2 = A.Safe(_G.GetSpellCooldown, id); return s2, d2 end
  end
  local function running(id)      -- true / false, or nil when the game hides the numbers (in a fight)
    local s2, d2 = cdOf(id); if s2 == nil or d2 == nil then return false end
    if A.IsSecret(s2) or A.IsSecret(d2) then return nil end
    s2, d2 = tonumber(s2) or 0, tonumber(d2) or 0
    return d2 > 1.5 and (s2 + d2) > A.Now()
  end
  local function cdsWanted()
    if g("cds") == false then return false end
    local l = cdList(); if #l == 0 then return false end
    if sample or A.InCombat() or g("cdIdle") == true then return true end
    for _, c in ipairs(l) do if running(c.id) ~= false then return true end end
    return false
  end
  local CDSZ, CDPER = 22, 8
  local function drawCds(k)
    local l = cdList()
    for n = 1, math.max(#l, #k.b) do
      local x, c = k.b[n], l[n]
      if c then
        if not x then
          x = CreateFrame("Frame", nil, k); x:SetSize(CDSZ, CDSZ); k.b[n] = x; x:EnableMouse(true)
          x.bd = x:CreateTexture(nil, "BACKGROUND"); x.bd:SetAllPoints(); x.bd:SetColorTexture(0, 0, 0, 1)
          x.ic = x:CreateTexture(nil, "ARTWORK"); x.ic:SetPoint("TOPLEFT", 1, -1); x.ic:SetPoint("BOTTOMRIGHT", -1, 1); x.ic:SetTexCoord(.08, .92, .08, .92)
          pcall(function() x.cd = CreateFrame("Cooldown", nil, x, "CooldownFrameTemplate"); x.cd:SetAllPoints(x.ic) end)
          x:SetScript("OnEnter", function(s2) local GT = _G.GameTooltip; if GT and s2.id then GT:SetOwner(s2, "ANCHOR_TOP"); if not (GT.SetSpellByID and pcall(GT.SetSpellByID, GT, s2.id)) then GT:AddLine(s2.nm or "") end GT:Show() end end)
          x:SetScript("OnLeave", function() if _G.GameTooltip then _G.GameTooltip:Hide() end end)
        end
        x.id, x.nm = c.id, c.name
        x:ClearAllPoints(); x:SetPoint("TOPLEFT", ((n - 1) % CDPER) * (CDSZ + 2.8), -math.floor((n - 1) / CDPER) * (CDSZ + 2))
        x.ic:SetTexture(c.icon)
        local s2, d2 = cdOf(c.id)
        if x.cd and s2 ~= nil and d2 ~= nil then pcall(x.cd.SetCooldown, x.cd, s2, d2) end
        local r = running(c.id); x.ic:SetDesaturated(r == true); x.ic:SetAlpha(r == true and .6 or 1)
        x:Show()
      elseif x then x:Hide() end
    end
    return math.ceil(#l / CDPER) * (CDSZ + 2) - 2
  end
  local function manaWanted()
    if g("mana") == false then return false end
    if sample then return true end
    if ptype() == 0 then return false end
    if A.InCombat() or g("always") == true then return true end
    local c, m = A.Num(A.Safe(_G.UnitPower, "player", 0)), A.Num(A.Safe(_G.UnitPowerMax, "player", 0))
    return not (c and m) or c < m
  end
  local function drawMana(m)
    local mx = sample and 1000 or A.Num(A.Safe(_G.UnitPowerMax, "player", 0)); local c = sample and 180 or shiftCost()
    local raw = sample and 520 or (select(2, pcall(_G.UnitPower, "player", 0)))
    pcall(m.bar.SetMinMaxValues, m.bar, 0, mx or 1); pcall(m.bar.SetValue, m.bar, raw)
    local n = (mx and c and c > 0 and g("marks") ~= false) and math.min(12, math.floor(mx / c)) or 0
    for i = 1, math.max(n, #m.marks) do
      local t = m.marks[i]; if not t then t = m.top:CreateTexture(nil, "ARTWORK"); t:SetSize(1, 16); t:SetColorTexture(0, 0, 0, .7); m.marks[i] = t end
      if i <= n and c * i < mx then t:ClearAllPoints(); t:SetPoint("LEFT", m, "LEFT", BARW * c * i / mx, 0); t:Show() else t:Hide() end
    end
    local plain = A.Num(raw); local tex = m.bar:GetStatusBarTexture()
    local f1, f2 = c and mx and mx > 0 and c / mx or .15, c and mx and mx > 0 and 2 * c / mx or .3
    if plain and mx and mx > 0 then
      local p = plain / mx; if p < f1 then m.bar:SetStatusBarColor(.80, .22, .20) elseif p < f2 then m.bar:SetStatusBarColor(.85, .52, .15) else m.bar:SetStatusBarColor(.20, .45, .85) end
    elseif curves() and tex and f1 < 1 then      -- hidden: the game picks the colour
      local cv = steps(("m%.3f"):format(f1), { { 0, .80, .22, .20 }, { f1, .85, .52, .15 }, { math.min(f2, .999), .20, .45, .85 } })
      pcall(function() tex:SetVertexColor(_G.UnitPowerPercent("player", 0, false, cv):GetRGBA()) end)
    end
    if plain then m.l:SetText(tostring(plain)) elseif not pcall(m.l.SetFormattedText, m.l, "%s", raw) then m.l:SetText("Mana") end      -- a hidden number may be shown, never read
    if plain and c and c > 0 then local k = math.floor(plain / c); m.r:SetText(k .. (k == 1 and " shift" or " shifts")) else m.r:SetText("") end
  end
  function D.Draw()
    if not win then return end
    local f, y = win, 0
    local function put(x, h) x:ClearAllPoints(); x:SetPoint("TOPLEFT", f.body, "TOPLEFT", 0, -y); x:Show(); y = y + h + 3 end
    if f.wantMana then put(f.mana, 16); drawMana(f.mana) else f.mana:Hide() end
    if f.wantRes then put(f.res, 14); drawRes(f.res) else f.res:Hide() end
    if f.wantFree then put(f.free, 20); if not f.free.set then f.free.set = true; f.free.ic:SetTexture(iconOf(16870)) end else f.free:Hide() end
    if f.wantCds then local ch = drawCds(f.cds); f.cds:SetHeight(ch); put(f.cds, ch) else f.cds:Hide() end
    for i = 1, ROWS do
      local r, e = f.rows[i], f.list[i]
      if e then
        put(r, 18); r.nm:SetText(e.class and A.ClassText(e.who, e.class) or e.who)
        for _, h in ipairs(HOT) do
          local x, v = r.cell[h.key], e[h.key]
          if v then if not x.set then x.set = true; x.ic:SetTexture(iconOf(h.id or h.en)) end x.t:SetText((v <= 3 and "|cffff6a5a" or "|cffe6e8ee") .. math.ceil(v) .. "|r"); x:Show() else x:Hide() end
        end
      else r:Hide() end
    end
    local h = 44 + math.max(y - 3, 10); if f.fullH ~= h then f.fullH = h; f:Apply() end
  end
  -- decides what is needed; no part needed = no window and no timer
  local function away() if win and win:IsShown() then D.hiding = true; win:Hide(); D.hiding = nil end end
  function D.Show()
    if not (ns.Modules.IsOn("druid") and isDruid()) and not sample then away() return end
    if D.shut and not sample then return end
    local mana, free, list = manaWanted(), g("free") ~= false and D.Free(), g("hots") ~= false and D.List() or {}
    local res, cds = resWanted(), cdsWanted()
    if not (mana or free or res or cds or #list > 0) then away() return end
    local f = build(); f.wantMana, f.wantFree, f.list, f.wantRes, f.wantCds = mana, free, list, res, cds; D.Draw(); if not f:IsShown() then f:Show() end
    if cds and not A.InCombat() and g("cdIdle") ~= true then ns.Sched.Every("druidcdtick", 1, D.Show, function() return win and win:IsShown() and win.wantCds and not A.InCombat() end) end      -- outside a fight the strip goes away when the last one is ready
    if #list > 0 then ns.Sched.Every("druidhots", .5, D.Show, function() return win and win:IsShown() and (sample or next(hots) ~= nil) end) end
  end
  -- ---- Innervate for somebody else ----
  local btn, who
  local RANK = { PRIEST = 5, DRUID = 4, SHAMAN = 4, PALADIN = 4, MAGE = 2, WARLOCK = 1, HUNTER = 1 }
  function D.Friends()
    local out = {}
    local n = A.Yes(_G.IsInRaid) and 40 or 4; local p = n == 40 and "raid" or "party"
    for i = 1, n do
      local u = p .. i
      if A.Yes(_G.UnitExists, u) and not A.Yes(_G.UnitIsUnit, u, "player") then
        local _, c = A.Safe(_G.UnitClass, u); c = A.Str(c); local nm = A.Str((A.Safe(_G.UnitName, u)))
        if nm and c and RANK[c] then out[#out + 1] = { unit = u, name = nm, class = c, w = RANK[c] + (A.Safe(_G.UnitGroupRolesAssigned, u) == "HEALER" and 10 or 0) } end
      end
    end
    table.sort(out, function(a, b) if a.w ~= b.w then return a.w > b.w end return a.name < b.name end)
    return out
  end
  local function lowAt() return (tonumber(g("innAt")) or 30) / 100 end
  function D.InnLight()
    if not (btn and btn:IsShown()) or not who then return end
    local cv = curves() and steps("i" .. lowAt(), { { 0, 1, 1, 1, 1 }, { lowAt(), 1, 1, 1, 0 } })
    if sample then btn.hot:SetAlpha(1)
    elseif cv then if not pcall(function() btn.hot:SetAlpha(select(4, _G.UnitPowerPercent(who.unit, 0, false, cv):GetRGBA())) end) then btn.hot:SetAlpha(0) end
    else local c, m = A.Num(A.Safe(_G.UnitPower, who.unit, 0)), A.Num(A.Safe(_G.UnitPowerMax, who.unit, 0)); btn.hot:SetAlpha(c and m and m > 0 and c / m < lowAt() and 1 or 0) end
  end
  local function innCooldown()
    if not (btn and btn:IsShown()) then return end
    local C, i = _G.C_Spell, info(29166); if not i then return end
    if C.GetSpellCooldownDuration and btn.cd.SetCooldownFromDurationObject then pcall(function() btn.cd:SetCooldownFromDurationObject(C.GetSpellCooldownDuration(i.spellID)) end); return end
    local t = C.GetSpellCooldown and A.Safe(C.GetSpellCooldown, i.spellID); local s, d = type(t) == "table" and A.Num(t.startTime), type(t) == "table" and A.Num(t.duration)
    if s and d and d > 2 then pcall(btn.cd.SetCooldown, btn.cd, s, d) else pcall(btn.cd.Clear, btn.cd) end
  end
  local function innPlace()
    if not btn then return end
    local p = db().inn; btn:ClearAllPoints(); btn:SetScale((tonumber(g("innScale")) or 100) / 100)
    if type(p) == "table" then btn:SetPoint(p[1] or "CENTER", _G.UIParent, p[2] or "CENTER", p[3] or 0, p[4] or 0) else btn:SetPoint("CENTER", _G.UIParent, "CENTER", 150, -130) end
  end
  local function innBuild()
    if btn then return end
    local b = CreateFrame("Button", "AM5Innervate", _G.UIParent, "SecureActionButtonTemplate"); btn = b
    b:SetSize(38, 38); b:SetFrameStrata("MEDIUM"); b:SetMovable(true); b:SetClampedToScreen(true); b:RegisterForClicks("AnyUp", "AnyDown"); b:RegisterForDrag("LeftButton")
    b.dim = b:CreateTexture(nil, "BACKGROUND"); b.dim:SetAllPoints(); b.dim:SetTexCoord(.08, .92, .08, .92); b.dim:SetAlpha(.4)
    b.hot = CreateFrame("Frame", nil, b); b.hot:SetAllPoints(); b.hot:SetAlpha(0)
    b.edge = b.hot:CreateTexture(nil, "BACKGROUND"); b.edge:SetPoint("TOPLEFT", -2, 2); b.edge:SetPoint("BOTTOMRIGHT", 2, -2); b.edge:SetColorTexture(.35, .75, 1, 1)
    b.ic = b.hot:CreateTexture(nil, "ARTWORK"); b.ic:SetAllPoints(); b.ic:SetTexCoord(.08, .92, .08, .92)
    b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate"); b.cd:SetAllPoints()
    b.nm = ns.Window.text(b, "GameFontHighlightSmall", "text"); b.nm:SetPoint("TOP", b, "BOTTOM", 0, -3)
    b:SetScript("OnDragStart", function() if g("innLock") ~= true and not A.InCombat() then b.drag = true; b:StartMoving() end end)
    b:SetScript("OnDragStop", function() if not b.drag then return end b.drag = nil; b:StopMovingOrSizing(); local p, _, r, x, y = b:GetPoint(); db().inn = { p, r, x, y } end)
    b:HookScript("OnClick", function(_, key, down) if key == "RightButton" and not down and not A.InCombat() and not sample then D.NextFriend() end end)
    ns.Window.Tip(b, "Innervate", "Click: cast it on them. It lights up when their mana is low. Right-click: somebody else. Drag to move (not in a fight).", "ANCHOR_TOP")
    local t = iconOf(29166); b.dim:SetTexture(t); b.ic:SetTexture(t); innPlace(); b:Hide()
  end
  function D.NextFriend()
    local L = D.Friends(); if #L < 2 then return end
    local at = 0; for i, e in ipairs(L) do if who and e.name == who.name then at = i end end
    db().friend = L[at % #L + 1].name; D.InnSetup()
  end
  function D.InnSetup()
    if A.InCombat() then D.later = true; return end      -- the game does not let the button change in a fight
    D.later = nil
    local L = ns.Modules.IsOn("druid") and g("inn") ~= false and isDruid() and knows(29166) and D.Friends() or {}
    who = L[1]; for _, e in ipairs(L) do if e.name == db().friend then who = e end end
    if not who and not sample then if btn then btn:Hide() end return end
    innBuild()
    if sample then who = { unit = "player", name = "Tamsin", class = "PRIEST" }; btn:SetAttribute("type1", nil)
    else btn:SetAttribute("type1", "spell"); btn:SetAttribute("spell1", nameOf(29166, "Innervate")); btn:SetAttribute("unit", who.unit) end
    btn.nm:SetText(A.ClassText(short(who.name), who.class)); btn:Show(); D.InnLight(); innCooldown()
  end
  -- ---- Shift (5.0.750): a button for every form you know, and one that picks the form ----
  -- The list comes from the game (GetShapeshiftFormInfo), so new forms appear by themselves. The buttons are the game's own secure ones: one press, one change, also in a fight.
  local bar, fb = nil, {}
  local FORMS = { [5487] = "bear", [9634] = "bear", [768] = "cat", [783] = "travel", [1066] = "aqua", [24858] = "moon" }
  function D.Forms()
    local out = {}
    for i = 1, A.Num(A.Safe(_G.GetNumShapeshiftForms)) or 0 do
      local ic, active, _, id = A.Safe(_G.GetShapeshiftFormInfo, i); id = A.Num(id); local nm = id and nameOf(id)
      if nm then out[#out + 1] = { i = i, id = id, name = nm, icon = ic or iconOf(id), kind = FORMS[id], active = A.IsSecret(active) == false and active == true } end
    end
    return out
  end
  -- which form to fight in: your choice, else bear for a tank, moonkin when known, cat, bear
  local function fightForm(by)
    local w = g("fight"); if w and w ~= "auto" and by[w] then return by[w] end
    if by.bear and A.Safe(_G.UnitGroupRolesAssigned, "player") == "TANK" then return by.bear end
    return by.moon or by.cat or by.bear
  end
  function D.AutoMacro(list)
    local by = {}; for _, f in ipairs(list) do if f.kind then by[f.kind] = f end end
    local f, t = fightForm(by), {}
    if by.aqua then t[#t + 1] = "[noform,swimming] " .. by.aqua.name end
    if f then t[#t + 1] = "[noform,combat] " .. f.name end
    if by.travel then t[#t + 1] = "[noform,outdoors] " .. by.travel.name end
    if by.cat or f then t[#t + 1] = "[noform] " .. (by.cat or f).name end
    return #t > 0 and "/cast " .. table.concat(t, "; ") .. "\n/cancelform [form]" or nil      -- leaving comes last: in a form only that line does anything
  end
  local function shiftPlace()
    if not bar then return end
    local p = db().shift; bar:ClearAllPoints(); bar:SetScale((tonumber(g("shiftScale")) or 100) / 100)
    if type(p) == "table" then bar:SetPoint(p[1] or "CENTER", _G.UIParent, p[2] or "CENTER", p[3] or 0, p[4] or 0) else bar:SetPoint("CENTER", _G.UIParent, "CENTER", 0, -180) end
  end
  local function shiftButton(n)
    local b = fb[n]; if b then return b end
    b = CreateFrame("Button", n == 0 and "AM5ShiftAuto" or "AM5Shift" .. n, bar, "SecureActionButtonTemplate"); fb[n] = b
    b:SetSize(34, 34); b:RegisterForClicks("AnyUp", "AnyDown"); b:RegisterForDrag("LeftButton")
    b.on = b:CreateTexture(nil, "BACKGROUND", nil, -1); b.on:SetPoint("TOPLEFT", -4, 4); b.on:SetPoint("BOTTOMRIGHT", 4, -4); b.on:SetColorTexture(.45, .85, .45, 1); b.on:Hide()
    -- 5.0.802: the edge of every shift button takes the colour of your mana: blue = two shifts or more, orange = one left, red = you cannot pay for a shift. The form you are in keeps its green frame around that.
    b.mn = b:CreateTexture(nil, "BACKGROUND", nil, 0); b.mn:SetPoint("TOPLEFT", -2, 2); b.mn:SetPoint("BOTTOMRIGHT", 2, -2); b.mn:SetColorTexture(1, 1, 1, 1); b.mn:Hide()
    b.ic = b:CreateTexture(nil, "ARTWORK"); b.ic:SetAllPoints(); b.ic:SetTexCoord(.08, .92, .08, .92)
    b:SetScript("OnDragStart", function() if g("shiftLock") ~= true and not A.InCombat() then bar.drag = true; bar:StartMoving() end end)
    b:SetScript("OnDragStop", function() if not bar.drag then return end bar.drag = nil; bar:StopMovingOrSizing(); local p, _, r, x, y = bar:GetPoint(); db().shift = { p, r, x, y } end)
    if n == 0 then b.tx = ns.Window.text(b, "GameFontHighlightSmall", "text"); b.tx:SetPoint("BOTTOM", 0, 2); b.tx:SetText("Auto") end
    b:HookScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(n == 0 and "Auto" or self.nm or "Form", 1, 1, 1)
      if n == 0 then GameTooltip:AddLine("Leaves your form. When you are in none: the water form while you swim, your fighting form in a fight, Travel Form outdoors, else Cat Form.", .8, .8, .85, true)
      else GameTooltip:AddLine("Click: change into it. Already in it: leave it.", .8, .8, .85, true) end
      GameTooltip:AddLine("Drag to move (not in a fight).", .6, .6, .66, true); GameTooltip:Show()
    end)
    b:HookScript("OnLeave", function() GameTooltip:Hide() end)
    return b
  end
  function D.ShiftMana()
    if not (bar and bar:IsShown()) then return end
    local want = g("shiftMana") ~= false
    local mx, c = A.Num(A.Safe(_G.UnitPowerMax, "player", 0)), shiftCost()
    local raw = select(2, pcall(_G.UnitPower, "player", 0)); local plain = A.Num(raw)
    local f1, f2 = c and mx and mx > 0 and c / mx or .15, c and mx and mx > 0 and 2 * c / mx or .3
    local r, gg, bl
    if plain and mx and mx > 0 then local p = plain / mx; if p < f1 then r, gg, bl = .80, .22, .20 elseif p < f2 then r, gg, bl = .85, .52, .15 else r, gg, bl = .20, .45, .85 end end
    for _, b in pairs(fb) do
      if b.mn then
        b.mn:SetShown(want)
        if want then
          if r then b.mn:SetVertexColor(r, gg, bl)
          elseif curves() and f1 < 1 then      -- in a fight the number is hidden: the game picks the colour itself
            local cv = steps(("m%.3f"):format(f1), { { 0, .80, .22, .20 }, { f1, .85, .52, .15 }, { math.min(f2, .999), .20, .45, .85 } })
            pcall(function() b.mn:SetVertexColor(_G.UnitPowerPercent("player", 0, false, cv):GetRGBA()) end)
          end
        end
      end
    end
  end
  function D.ShiftLight()
    D.ShiftMana()
    if not (bar and bar:IsShown()) then return end
    local at = {}; for _, f in ipairs(D.Forms()) do at[f.i] = f.active end
    for n, b in pairs(fb) do if n > 0 then if at[b.form] then b.on:Show() else b.on:Hide() end end end
  end
  function D.ShiftSetup()
    if A.InCombat() then D.later = true; return end
    local L = ns.Modules.IsOn("druid") and g("shift") ~= false and isDruid() and D.Forms() or {}
    if #L == 0 then if bar then bar:Hide() end return end
    if not bar then bar = CreateFrame("Frame", "AM5Shift", _G.UIParent); bar:SetFrameStrata("MEDIUM"); bar:SetMovable(true); bar:SetClampedToScreen(true); shiftPlace() end
    local x, used = 0, {}
    local function put(n, macro, icon) local b = shiftButton(n); used[n] = true; b:SetAttribute("type1", "macro"); b:SetAttribute("macrotext1", macro); b.ic:SetTexture(icon); b:ClearAllPoints(); b:SetPoint("LEFT", bar, "LEFT", x, 0); b:Show(); x = x + 39; return b end
    local auto = g("autoForm") ~= false and #L > 1 and D.AutoMacro(L)
    if auto then put(0, auto, "Interface\\Icons\\Spell_Nature_Regeneration") end
    if g("forms") ~= false or not auto then
      for n, f in ipairs(L) do local b = put(n, ("/cancelform [noform:%d]\n/cast [noform:%d] %s\n/cancelform [form:%d]"):format(f.i, f.i, f.name, f.i), f.icon); b.form, b.nm = f.i, f.name end
    end
    for n, b in pairs(fb) do if not used[n] then b:Hide() end end
    bar:SetSize(math.max(34, x - 5), 34); bar:Show(); D.ShiftLight()
  end
  -- ---- on and off ----
  local on
  local EV = { "UPDATE_SHAPESHIFT_FORM", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD" }
  function D.Apply()
    D.shut = nil; local want = ns.Modules.IsOn("druid") and isDruid()
    if want and not on then
      on = true; local E = ns.Ev
      local function soon() E.Coalesce("druid", .08, D.Show) end
      local function inn() E.Coalesce("druidinn", 1, function() D.InnSetup(); D.ShiftSetup() end) end
      E.On("UPDATE_SHAPESHIFT_FORMS", "druid", inn)
      for _, e in ipairs(EV) do E.On(e, "druid", function() if e == "UPDATE_SHAPESHIFT_FORM" then D.ShiftLight() end if e == "PLAYER_ENTERING_WORLD" then D.shut = nil end soon(); if e == "PLAYER_ENTERING_WORLD" or (e == "PLAYER_REGEN_ENABLED" and D.later) then inn() end end) end
      E.On("UNIT_POWER_UPDATE", "druid", function(_, u, kind)
        if u == "player" and kind == "MANA" then D.ShiftMana() end
        if u == "player" and (kind == "ENERGY" or kind == "RAGE") then
          if win and win:IsShown() and win.wantRes and A.InCombat() then drawRes(win.res) elseif g("res") ~= false then soon() end
        elseif u == "player" then if kind == "MANA" and win and win:IsShown() and win.wantMana or kind == "MANA" and not A.InCombat() and ptype() ~= 0 then soon() end
        elseif who and u == who.unit and kind == "MANA" then E.Coalesce("druidlight", .3, D.InnLight) end
      end)
      E.On("UNIT_AURA", "druid", function(_, u) if u == "player" then soon() end end)
      E.On("SPELL_ACTIVATION_OVERLAY_SHOW", "druid", function(_, id) id = A.Num(id); if id == 16870 or id == 135700 then glow[id] = true; soon() end end)
      E.On("SPELL_ACTIVATION_OVERLAY_HIDE", "druid", function(_, id) id = A.Num(id); if id then glow[id] = nil else for k in pairs(glow) do glow[k] = nil end end soon() end)
      E.On("UNIT_SPELLCAST_SENT", "druid", D.Sent); E.On("UNIT_SPELLCAST_SUCCEEDED", "druid", D.Cast)
      E.On("SPELL_UPDATE_COOLDOWN", "druid", function() if btn and btn:IsShown() then E.Coalesce("druidcd", .2, innCooldown) end if g("cds") ~= false then E.Coalesce("druidcds", .25, D.Show) end end)
      for _, e in ipairs({ "GROUP_ROSTER_UPDATE", "PLAYER_ROLES_ASSIGNED" }) do E.On(e, "druid", inn) end
      E.On("SPELLS_CHANGED", "druid", function() byName = nil; cdKnown = nil; inn() end)
    elseif not want and on then
      on = nil
      for _, e in ipairs({ "UPDATE_SHAPESHIFT_FORM", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD", "UNIT_POWER_UPDATE", "UNIT_AURA", "SPELL_ACTIVATION_OVERLAY_SHOW", "SPELL_ACTIVATION_OVERLAY_HIDE",
        "UNIT_SPELLCAST_SENT", "UNIT_SPELLCAST_SUCCEEDED", "SPELL_UPDATE_COOLDOWN", "GROUP_ROSTER_UPDATE", "PLAYER_ROLES_ASSIGNED", "SPELLS_CHANGED" }) do ns.Ev.Off(e, "druid") end
      ns.Ev.Off("UPDATE_SHAPESHIFT_FORMS", "druid")
    end
    D.InnSetup(); D.ShiftSetup(); if not A.InCombat() then innPlace(); shiftPlace() end D.Show()
  end
  function D.OnLogin() S.OnChange("druid", "druid", D.Apply); D.Apply() end
  function D.Sample()
    if A.InCombat() then ns.Say("Not in a fight."); return end
    sample = not sample; D.InnSetup(); D.Show()
    if sample then local id = (D.sid or 0) + 1; D.sid = id; ns.Sched.After(20, function() if sample and D.sid == id and not A.InCombat() then sample = false; D.InnSetup(); D.Show() end end) end
  end
  function D.ResetPlace() db().inn, db().friend, db().shift = nil, nil, nil; if not A.InCombat() then innPlace(); shiftPlace(); D.InnSetup() end end
  function D.Report()
    local L = { "Druid check", ("on %s, druid %s, listening %s, in combat %s, power type %d, game curves %s"):format(tostring(ns.Modules.IsOn("druid")), tostring(isDruid()), tostring(on == true), tostring(A.InCombat()), ptype(), tostring(curves())) }
    local c, m = A.Num(A.Safe(_G.UnitPower, "player", 0)), A.Num(A.Safe(_G.UnitPowerMax, "player", 0))
    L[#L + 1] = ("mana %s of %s, one shift costs %s"):format(c and tostring(c) or "hidden", m and tostring(m) or "hidden", tostring(shiftCost() or "unknown"))
    local fr = D.Free(); L[#L + 1] = ("free cast: %s (noticed by %s)"):format(tostring(fr), tostring(how or "nothing"))
    hotNames(); local t = {}; for _, h in ipairs(HOT) do t[#t + 1] = ("%s %d sec"):format(h.name, h.dur) end; L[#L + 1] = "heals timed: " .. table.concat(t, ", ")
    for _, e in ipairs(D.List()) do L[#L + 1] = ("  %s: rejuvenation %s, regrowth %s, wild growth %s"):format(e.who, tostring(e.rejuv and math.ceil(e.rejuv) or "-"), tostring(e.regrowth and math.ceil(e.regrowth) or "-"), tostring(e.wild and math.ceil(e.wild) or "-")) end
    do local p = ptype(); local t = {}; for _, c in ipairs(cdList()) do local r = running(c.id); t[#t + 1] = c.name .. (r == true and " (running)" or r == nil and " (hidden)" or "") end
      L[#L + 1] = ("energy or rage bar: wanted %s (power type %d) | cooldowns: wanted %s, known %d: %s"):format(tostring(resWanted()), p, tostring(cdsWanted()), #t, #t > 0 and table.concat(t, ", ") or "none") end
    local fo = D.Forms(); L[#L + 1] = ("Shift buttons: shown %s, forms the game lists: %d"):format(tostring(bar and bar:IsShown() or false), #fo)
    for _, f in ipairs(fo) do L[#L + 1] = ("  %d %s (%d)%s"):format(f.i, f.name, f.id, f.active and ", in it now" or "") end
    local am = D.AutoMacro(fo); if am then L[#L + 1] = "  Auto: " .. am:gsub("\n", " / ") end
    local fl = {}; for _, e in ipairs(D.Friends()) do fl[#fl + 1] = e.name .. " (" .. e.class .. ")" end
    L[#L + 1] = ("Innervate: known %s, button shown %s, for %s, choices: %s"):format(tostring(knows(29166)), tostring(btn and btn:IsShown() or false), who and who.name or "nobody", #fl > 0 and table.concat(fl, ", ") or "nobody with mana in the group")
    return table.concat(L, "\n")
  end
  function D.Preview()
    ns.Preview.Show("druid", "Druid preview", function(p)
      local y = 28; p:Box(0, 0, 214, 160, .09, .09, .12, .96); p:Text(8, 6, "Druid", 1, 1, 1, 150)
      if g("mana") ~= false then p:Box(8, y, 198, 16, .07, .08, .10, 1); p:Box(8, y, 103, 16, .20, .45, .85, 1); if g("marks") ~= false then for i = 1, 5 do p:Box(8 + math.floor(35.6 * i), y, 1, 16, 0, 0, 0, .7) end end p:Text(13, y + 1, "520", 1, 1, 1, 60); p:Text(160, y + 1, "2 shifts", 1, 1, 1, 60); y = y + 19 end
      if g("res") ~= false then p:Box(8, y, 198, 14, .07, .08, .10, 1); p:Box(8, y, 119, 14, .92, .76, .16, 1); p:Text(13, y, "Energy", 1, 1, 1, 60); p:Text(180, y, "60", 1, 1, 1, 30); y = y + 17 end
      if g("cds") ~= false then for i, id in ipairs({ 22812, 5217, 1850, 5211, 29166, 20484 }) do p:Icon(8 + (i - 1) * 25, y, 22, iconOf(id)) end y = y + 25 end
      if g("free") ~= false then p:Box(8, y, 198, 20, .10, .36, .30, 1); p:Icon(11, y + 2, 16, iconOf(16870)); p:Text(32, y + 3, "Free cast", .56, .94, .82, 120); y = y + 23 end
      if g("hots") ~= false then p:Text(10, y + 1, "Tamsin", 1, 1, 1, 80); p:Icon(92, y, 14, iconOf(774)); p:Text(109, y + 1, "3", 1, .42, .35, 20); p:Icon(130, y, 14, iconOf(8936)); p:Text(147, y + 1, "14", .9, .91, .93, 20) end
    end)
  end
  local C = { DRUID = true }
  S.Define("druid", {
    { key = "mana", default = true, kind = "check", class = C, label = "Mana", tip = "Your mana while you are a cat, a bear or travelling, with a mark for every shift you can still pay. Hidden outside a fight when it is full.", tab = "Window", preview = true },
    { key = "marks", default = true, kind = "check", class = C, label = "Shifts", tip = "The marks on the mana bar, one per shift.", tab = "Window", preview = true },
    { key = "always", default = false, kind = "check", class = C, label = "Always", tip = "Keep the mana bar in every form, also when your mana is full.", tab = "Window" },
    { key = "res", default = true, kind = "check", class = C, label = "Energy", tip = "Your energy as a cat and your rage as a bear, as a bar under the mana bar. Hidden outside a fight when energy is full or rage is empty.", tab = "Window", preview = true },
    { key = "cds", default = true, kind = "check", class = C, label = "Cooldowns", tip = "An icon for each Druid cooldown you know (Barkskin, Tiger's Fury, Dash, Bash, Innervate, Rebirth and so on) with the game's own sweep. Shown in a fight, and outside one while something is still cooling down.", tab = "Window", preview = true },
    { key = "cdIdle", default = false, kind = "check", class = C, label = "Ready too", tip = "Keep the cooldown icons up all the time, also when everything is ready.", tab = "Window" },
    { key = "free", default = true, kind = "check", class = C, label = "Free", tip = "A green line while Clearcasting makes your next spell or ability cost nothing.", tab = "Window", preview = true },
    { key = "hots", default = true, kind = "check", class = C, label = "Heals", tip = "How long your Rejuvenation, Regrowth and Wild Growth still run, per friend. Timed from your own casts.", tab = "Window", preview = true },
    { key = "shift", default = true, kind = "check", class = C, label = "Shift", tip = "Buttons to change form, one press each, also in a fight. The form you are in is marked green.", tab = "Shift" },
    { key = "autoForm", default = true, kind = "check", class = C, label = "Auto", tip = "One button that picks the form: water form while you swim, your fighting form in a fight, Travel Form outdoors, else Cat Form. In a form it leaves it. For a key, make a macro with: /click AM5ShiftAuto", tab = "Shift" },
    { key = "forms", default = true, kind = "check", class = C, label = "Forms", tip = "A button for every form you know. Off: only the Auto button.", tab = "Shift" },
    { key = "fight", default = "auto", kind = "choice", class = C, label = "Fight", choices = { { "auto", "By role" }, { "cat", "Cat" }, { "bear", "Bear" }, { "moon", "Moonkin" } }, tip = "The form the Auto button takes in a fight. By role: Bear as a tank, else Moonkin when you know it, else Cat.", tab = "Shift" },
    { key = "shiftMana", default = true, kind = "check", class = C, label = "Mana", tip = "The edge of every shift button takes the colour of your mana: blue when you can pay for two shifts or more, orange when one is left, red when you cannot shift.", tab = "Shift" },
    { key = "shiftScale", default = 100, kind = "slider", min = 60, max = 180, step = 5, class = C, label = "Size", tip = "How big the shift buttons are, in percent.", tab = "Shift" },
    { key = "shiftLock", default = false, kind = "check", class = C, label = "Lock", tip = "The shift buttons cannot be dragged.", tab = "Shift" },
    { key = "inn", default = true, kind = "check", class = C, label = "Innervate", tip = "A button for the healer in your group (or somebody else with mana, right-click changes it). It lights up when their mana is low. It never casts by itself.", tab = "Innervate" },
    { key = "innAt", default = 30, kind = "slider", min = 10, max = 70, step = 5, class = C, label = "Below", tip = "Light up when their mana is below this percent.", tab = "Innervate" },
    { key = "innScale", default = 100, kind = "slider", min = 60, max = 180, step = 5, class = C, label = "Size", tip = "How big the Innervate button is, in percent.", tab = "Innervate" },
    { key = "innLock", default = false, kind = "check", class = C, label = "Lock", tip = "The Innervate button cannot be dragged.", tab = "Innervate" },
  })
end
ns.Mark("Helpers/ManaCoach")

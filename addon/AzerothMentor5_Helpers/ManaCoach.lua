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
local function tex(it) return it and _G.GetItemIcon and A.Safe(_G.GetItemIcon, it.id) or "Interface\\Icons\\INV_Drink_04" end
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
ns.Mark("Helpers/ManaCoach")

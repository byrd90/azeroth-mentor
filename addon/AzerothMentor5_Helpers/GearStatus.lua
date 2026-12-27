-- Gear status (5.0.274): a dock card for how worn your gear is. The dock icon, the card's edge and its numbers change colour with the worst piece:
-- green (fine), yellow (getting worn), orange (low), red (nearly broken or broken). Lists the most worn pieces; at a repairing vendor it shows what repairing all costs.
-- It reads the game's own durability numbers only (no timers): on login, when durability changes, at a vendor and when you leave combat.
local ns = AzerothMentor5NS
local G = {}
ns.GearStatus = G
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("gearstatus", k) end
local SLOT = { [1] = "Head", [2] = "Neck", [3] = "Shoulders", [5] = "Chest", [6] = "Waist", [7] = "Legs", [8] = "Feet", [9] = "Wrists", [10] = "Hands", [11] = "Ring", [12] = "Ring", [13] = "Trinket", [14] = "Trinket", [15] = "Back", [16] = "Main hand", [17] = "Off hand", [18] = "Ranged" }
local COL = { good = { .35, .9, .4 }, ok = { 1, .85, .25 }, low = { 1, .55, .2 }, bad = { 1, .35, .3 } }
local NAME = { good = "Good", ok = "Wearing down", low = "Low", bad = "Repair now" }
local function hex(c) return ("|cff%02x%02x%02x"):format(math.floor(c[1] * 255), math.floor(c[2] * 255), math.floor(c[3] * 255)) end
local function num(k, lo, hi, d) return math.max(lo, math.min(hi, tonumber(get(k)) or d)) end
-- the state for a percent (a plain function: the smoke test feeds it numbers)
function G.State(pct, good, warn, bad)
  good, warn, bad = good or 75, warn or 50, bad or 25
  if pct >= good then return "good" elseif pct >= warn then return "ok" elseif pct >= bad then return "low" end
  return "bad"
end
local demo
function G.Read()
  local out, worst, sum, n, broken = {}, nil, 0, 0, 0
  local src = demo
  for slot = 1, 18 do
    local cur, max
    if src then cur, max = src[slot] and src[slot][1], src[slot] and src[slot][2] else cur, max = A.Safe(_G.GetInventoryItemDurability, slot); cur, max = A.Num(cur), A.Num(max) end
    if cur and max and max > 0 then
      local p = cur / max * 100
      local tex = (not src) and A.Safe(_G.GetInventoryItemTexture, "player", slot) or nil
      out[#out + 1] = { slot = slot, name = SLOT[slot] or ("Slot " .. slot), cur = cur, max = max, pct = p, icon = type(tex) == "string" and tex or nil }
      sum = sum + p; n = n + 1; if cur <= 0 then broken = broken + 1 end
      if not worst or p < worst.pct then worst = out[#out] end
    end
  end
  table.sort(out, function(a, b) if a.pct ~= b.pct then return a.pct < b.pct end return a.slot < b.slot end)
  return out, worst, n > 0 and sum / n or nil, broken
end
local function repairCost()
  if not (_G.MerchantFrame and _G.MerchantFrame:IsShown() and _G.GetRepairAllCost) then return nil end
  local cost, can = A.Safe(_G.GetRepairAllCost); cost = A.Num(cost)
  if cost and cost > 0 and can then return cost end
end
function G.Rows()
  local list, worst, avg, broken = G.Read()
  if not worst then return nil end
  local gd, wn, bd = num("good", 50, 95, 75), num("warn", 25, 90, 50), num("bad", 5, 60, 25)
  local st = broken > 0 and "bad" or G.State(worst.pct, gd, wn, bd); local c = COL[st]
  local rows = {}
  rows[#rows + 1] = { type = "state", text = ("%s%s|r  worst: %s %d%%"):format(hex(c), NAME[st], worst.name, math.floor(worst.pct + .5)), tip = { "Gear status", "The colour follows your most worn piece.", ("Green from %d%%, yellow from %d%%, orange from %d%%, red below."):format(gd, wn, bd) } }
  if broken > 0 then rows[#rows + 1] = { type = "state", text = ("|cffff5544%d piece%s broken and not working.|r"):format(broken, broken == 1 and " is" or "s are") } end
  if get("avg") ~= false and #list > 1 then rows[#rows + 1] = { type = "avg", text = ("Average: %d%% over %d pieces"):format(math.floor(avg + .5), #list) } end
  if get("pieces") ~= false then
    local shown, max = 0, math.floor(num("count", 1, 17, 6))
    for _, e in ipairs(list) do
      if e.pct < 99.5 then
        if shown >= max then rows[#rows + 1] = { type = "piece", text = "|cff9d9d9dand more worn pieces|r" } break end
        local pc = COL[e.cur <= 0 and "bad" or G.State(e.pct, gd, wn, bd)]
        rows[#rows + 1] = { type = "piece", icon = e.icon, text = ("%s%d%%|r  %s  |cff9d9d9d%d / %d|r"):format(hex(pc), math.floor(e.pct + .5), e.name, e.cur, e.max) }
        shown = shown + 1
      end
    end
    if shown == 0 then rows[#rows + 1] = { type = "piece", text = "|cff9d9d9dEverything is at full durability.|r" } end
  end
  local cost = repairCost()
  if cost and get("cost") ~= false then rows[#rows + 1] = { type = "cost", text = "Repair all: " .. A.Money(cost, "colour"), tip = { "Repair all", "What this vendor charges to repair everything you wear." } } end
  -- 5.0.727: the repair finder. Click the line or the button for an arrow to the nearest repair vendor.
  local find = worst.pct < 99.5 and not cost and get("finder") ~= false
  if find then
    local r = ns.Places.Nearest("repair", 1); r = type(r) == "table" and r[1]
    rows[#rows + 1] = { type = "find", icon = "Interface\\Icons\\Trade_BlackSmithing", text = r and ("Repair: " .. r.s[4]) or "Repair: |cff9d9d9dnone known in this zone|r", click = G.Find,
      clickTip = r and ("Click for an arrow to " .. r.s[4] .. ", the nearest repair vendor in this zone.") or "Click to find the nearest one in the zones around you." }
  end
  return rows, st, c, worst, find
end
function G.Find() ns.Places.Find("repair") end
local LINES = { { key = "state", label = "Status" }, { key = "avg", label = "Average" }, { key = "piece", label = "Worn pieces" }, { key = "cost", label = "Repair cost" }, { key = "find", label = "Repair finder" } }
function G.Card(force)
  if not ns.Modules.IsOn("gearstatus") or get("show") == false then ns.Dock.Hide("gearstatus"); return end
  local rows, st, c, worst, find = G.Rows()
  if not rows then ns.Dock.Hide("gearstatus"); return end      -- nothing you wear wears out yet
  if st == "good" and get("always") == false and not force then ns.Dock.Hide("gearstatus"); return end
  ns.Dock.Show("gearstatus", { tint = c, edge = c, force = force, badge = math.floor(worst.pct + .5) .. "%", title = "Gear", icon = "Interface\\Icons\\INV_Hammer_20", w = 300, rows = rows, lineTypes = LINES, buttons = find and { { "Repair", G.Find } } or nil,
    tip = "How worn your gear is. The colour follows your most worn piece: green, yellow, orange, red. Right-click to snooze." })
end
local function look() if A.InCombat() then return end ns.Ev.Coalesce("gearstatus", 2, function() G.Card() end) end
function G.OnEvent(ev) if ev == "PLAYER_REGEN_ENABLED" or ev == "MERCHANT_SHOW" or ev == "MERCHANT_UPDATE" or ev == "UPDATE_INVENTORY_DURABILITY" or ((ev == "ZONE_CHANGED" or ev == "ZONE_CHANGED_NEW_AREA") and get("finder") ~= false) then look() end end
function G.OnLogin() ns.Sched.After(8, function() G.Card() end); S.OnChange("gearstatus", "gearstatus", function() G.Card() end) end
-- an example in each colour, one after the other, so you can see them (the card goes back to your real gear after)
function G.Test()
  local steps = { { 100, 100 }, { 62, 100 }, { 38, 100 }, { 12, 100 } }
  local i = 0
  local function nxt()
    i = i + 1
    if i > #steps then demo = nil; G.Card(true); return end
    demo = { [1] = steps[i], [5] = { steps[i][1] + 10 > 100 and 100 or steps[i][1] + 10, 100 }, [7] = { 90, 100 }, [8] = { 100, 100 }, [16] = { 80, 100 } }
    G.Card(true); ns.Sched.After(3, nxt)
  end
  nxt()
end
G.Preview = function() G.Test() end
function G.Status()
  local list, worst, avg, broken = G.Read()
  local L = { "Gear status | module " .. ns.Modules.StatusText("gearstatus"), "pieces with durability: " .. #list .. ", broken: " .. tostring(broken) }
  if worst then L[#L + 1] = ("worst: %s %.0f%%, average %.0f%%, state %s"):format(worst.name, worst.pct, avg, broken > 0 and "bad" or G.State(worst.pct, num("good", 50, 95, 75), num("warn", 25, 90, 50), num("bad", 5, 60, 25))) end
  for _, e in ipairs(list) do L[#L + 1] = ("  %s %d/%d (%.0f%%)"):format(e.name, e.cur, e.max, e.pct) end
  return table.concat(L, "\n")
end
S.Define("gearstatus", {
  { key = "show", default = true, kind = "check", label = "Gear status card", tip = "The gear card on the dock. Its colour follows your most worn piece.", tab = "Show" },
  { key = "always", default = true, kind = "check", label = "Always show", tip = "Show when gear is fine. Off: the card only appears once something is worn (yellow or worse).", tab = "Show" },
  { key = "pieces", default = true, kind = "check", label = "List worn pieces", tip = "The most worn pieces with their percent and icon.", tab = "Show" },
  { key = "avg", default = true, kind = "check", label = "Average line", tip = "The average durability over everything you wear.", tab = "Show" },
  { key = "cost", default = true, kind = "check", label = "Repair cost", tip = "Repair cost at a vendor. What repairing everything costs, while a repairing vendor is open.", tab = "Show" },
  { key = "finder", default = true, kind = "check", label = "Repair", tip = "Repair finder. Once something is worn, the card names the nearest repair vendor in your zone. Click it, or the Repair button, for an arrow. With none in your zone it looks in the zones around you.", tab = "Show" },
  { key = "count", default = 6, kind = "slider", min = 1, max = 17, step = 1, label = "Pieces listed", tip = "How many worn pieces the card lists.", tab = "Show" },
  { key = "good", default = 75, kind = "slider", min = 50, max = 95, step = 5, label = "Green from %", tip = "At or above this percent your worst piece counts as good (green).", tab = "Colours" },
  { key = "warn", default = 50, kind = "slider", min = 25, max = 90, step = 5, label = "Yellow from %", tip = "From here up to the green line: yellow. Below it: orange.", tab = "Colours" },
  { key = "bad", default = 25, kind = "slider", min = 5, max = 60, step = 5, label = "Orange from %", tip = "From here up to the yellow line: orange. Below it: red.", tab = "Colours" },
})
ns.Mark("Helpers/GearStatus")

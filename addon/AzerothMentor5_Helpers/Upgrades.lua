-- Upgrades: a logbook of every gear upgrade you equip. When an item goes into a slot and beats what was there (Mentor's gear score for your class, or the item level
-- when the score is not known yet, or the slot was empty), one entry is kept: day, time, item, slot, old item, change, group, content (dungeon, raid or zone) and where it came from.
-- Two views: the "Upgrades this session" dock card (this login only) and the Upgrade history window (every day, every character, copyable as text).
-- Idle cost: four events that only stamp a time or compare one slot; no timers except one short startup snapshot.
local ns = AzerothMentor5NS
local U = {}
ns.Upgrades = U
local S, A = ns.Settings, ns.Api
local function opt(k) return S.Get("upgrades", k) end
local MAX = 1500
local SLOT = { [1] = "Head", [2] = "Neck", [3] = "Shoulder", [4] = "Shirt", [5] = "Chest", [6] = "Waist", [7] = "Legs", [8] = "Feet", [9] = "Wrist", [10] = "Hands", [11] = "Ring", [12] = "Ring", [13] = "Trinket", [14] = "Trinket", [15] = "Back", [16] = "Main hand", [17] = "Off hand", [18] = "Ranged", [19] = "Tabard" }
local worn, ready = {}, false
local from, fromAt = nil, 0        -- where the last gear came from: "Quest reward", "Bought", "Mail"; set a moment before the item is equipped
local sessionStart = _G.time and _G.time() or 0
local function db()
  local d = AzerothMentor5DB; if not d then return { list = {} } end
  d.upg = d.upg or {}; d.upg.list = d.upg.list or {}
  return d.upg
end
local function linkOf(slot)
  local l = _G.GetInventoryItemLink and A.Safe(_G.GetInventoryItemLink, "player", slot)
  if type(l) == "string" and not A.IsSecret(l) and l ~= "" then return l end
end
local function score(link)
  local G = ns.Gear; if not (G and G.Weights and G.Read and G.Score) then return nil end
  local ok, v = pcall(function() local w = G.Weights(); local st = G.Read(link); if w and st then return G.Score(st, w) end end)
  return ok and tonumber(v) or nil
end
local function groupText()
  local n = (_G.GetNumGroupMembers and A.Safe(_G.GetNumGroupMembers)) or 0
  if type(n) ~= "number" or A.IsSecret(n) or n <= 1 then return "Solo" end
  local raid = _G.IsInRaid and A.Safe(_G.IsInRaid)
  if not A.IsSecret(raid) and raid == true then return "Raid " .. n end
  local names = {}
  for i = 1, 4 do
    local nm = _G.UnitName and A.Safe(_G.UnitName, "party" .. i)
    if type(nm) == "string" and not A.IsSecret(nm) then names[#names + 1] = nm end
  end
  return "Party " .. n .. (#names > 0 and (": " .. table.concat(names, ", ")) or "")
end
local function contentText()
  local nm, kind = nil, nil
  local r = _G.GetInstanceInfo and { A.Safe(_G.GetInstanceInfo) }
  if r and type(r[1]) == "string" and not A.IsSecret(r[1]) then
    local ty = r[2]
    if ty == "party" or ty == "raid" or ty == "pvp" or ty == "arena" then return r[1] .. (ty == "party" and " (dungeon)" or (ty == "raid" and " (raid)" or " (battleground)")) end
  end
  local z = _G.GetZoneText and A.Safe(_G.GetZoneText)
  local sz = _G.GetSubZoneText and A.Safe(_G.GetSubZoneText)
  if type(z) ~= "string" or A.IsSecret(z) or z == "" then return "Unknown" end
  if type(sz) == "string" and not A.IsSecret(sz) and sz ~= "" and sz ~= z then return z .. " - " .. sz end
  return z
end
-- one entry for an equipped item, or nil when it is not an upgrade
function U.Judge(slot, new, old)
  local ni = A.ItemInfo(new); if not ni then return nil end
  local oi = old and A.ItemInfo(old) or nil
  local e = { slot = SLOT[slot] or ("Slot " .. slot), name = ni.name or "?", link = new, ilvl = ni.ilvl or 0, oname = oi and oi.name or nil, oilvl = oi and oi.ilvl or nil }
  if not old then e.kind = "empty"; return e end
  local a, b = score(new), score(old)
  if a and b and b > 0 then
    e.pct = math.floor((a - b) / b * 100 + .5)
    if a > b * 1.005 then e.kind = "upgrade"; return e end
    return nil
  end
  if (ni.ilvl or 0) > (oi and oi.ilvl or 0) then e.kind = "upgrade"; return e end
  return nil
end
local function record(e)
  local t = _G.time and _G.time() or 0
  e.t = t
  e.day = _G.date and _G.date("%Y-%m-%d", t) or "?"
  e.hm = _G.date and _G.date("%H:%M", t) or "?"
  e.who = (_G.UnitName and A.Safe(_G.UnitName, "player")) or "?"
  e.group, e.content = groupText(), contentText()
  e.from = (from and (t - fromAt) < 60) and from or "Loot or found"
  local lg = db().list
  lg[#lg + 1] = e
  while #lg > MAX do table.remove(lg, 1) end
end
function U.Session()
  local out = {}
  for _, e in ipairs(db().list) do if (e.t or 0) >= sessionStart then out[#out + 1] = e end end
  return out
end
local LT = { { key = "upgrade", label = "Upgrades" }, { key = "head", label = "Total" } }
local function change(e)
  if e.kind == "empty" then return "filled an empty slot" end
  local s = e.pct and ((e.pct >= 0 and "+" or "") .. e.pct .. "%") or ""
  if e.oilvl and e.ilvl then s = s .. (s ~= "" and "  " or "") .. "ilvl " .. e.oilvl .. " > " .. e.ilvl end
  return s
end
function U.Card(force)
  if not (ns.Modules.IsOn("upgrades") and opt("card") ~= false) and not force then ns.Dock.Hide("upgrades"); return end
  local list = U.Session()
  if #list == 0 and not force then ns.Dock.Hide("upgrades"); return end
  local rows = { { type = "head", text = #list == 0 and "No upgrades yet this session" or (#list .. (#list == 1 and " upgrade" or " upgrades") .. " this session") } }
  local show = tonumber(opt("rows")) or 6
  for i = #list, math.max(1, #list - show + 1), -1 do
    local e = list[i]
    local info = A.ItemInfo(e.link)
    rows[#rows + 1] = { type = "upgrade", icon = info and info.icon, link = e.link,
      text = ("|cff9fe0a8%s|r  %s  |cffa0a0a8%s|r"):format(e.name, e.slot, change(e)),
      tip = { e.name, ("%s, %s\n%s\n%s\n%s"):format(e.slot, e.hm, e.group, e.content, e.from) .. (e.oname and ("\nReplaced: " .. e.oname) or "") } }
  end
  ns.Dock.Show("upgrades", { title = "Upgrades", icon = "Interface\\Icons\\INV_Misc_Book_09", w = 330, fit = true, rows = rows, lineTypes = LT, force = force,
    buttons = { { "History", function() U.History() end } },
    tip = "Every gear upgrade you equipped since you logged in. Hover a line for where, with whom and where it came from. Right-click to snooze." })
end
function U.Text()
  local lg, out, day = db().list, {}, nil
  local per = {}
  for _, e in ipairs(lg) do per[e.day or "?"] = (per[e.day or "?"] or 0) + 1 end
  for i = #lg, 1, -1 do
    local e = lg[i]
    if e.day ~= day then day = e.day; out[#out + 1] = ""; out[#out + 1] = ("%s  (%d upgrades)"):format(day or "?", per[day or "?"] or 0) end
    out[#out + 1] = ("%s  %s - %s (%s)  %s  |  %s  |  %s  |  %s%s"):format(e.hm or "?", e.who or "?", e.name or "?", e.slot or "?", change(e), e.group or "?", e.content or "?", e.from or "?", e.oname and ("  |  was " .. e.oname) or "")
  end
  if #lg == 0 then return "No upgrades recorded yet. Equip something better than what you wear and it appears here." end
  return table.concat(out, "\n")
end
function U.History()
  local f = ns.Window.TextWindow("upgradehist", "Upgrade history", 700, 460, true)
  f:SetText(U.Text()); f:Show()
end
function U.Clear() db().list = {}; U.Card() end
function U.Status() return ("Upgrades: %d saved, %d this session, snapshot %s"):format(#db().list, #U.Session(), ready and "taken" or "pending") end
function U.OnEvent(ev, a1, a2)
  if ev == "QUEST_TURNED_IN" then from, fromAt = "Quest reward", _G.time and _G.time() or 0; return end
  if ev == "MERCHANT_SHOW" then from, fromAt = "Bought", _G.time and _G.time() or 0; return end
  if ev == "MAIL_SHOW" then from, fromAt = "Mail", _G.time and _G.time() or 0; return end
  if ev ~= "PLAYER_EQUIPMENT_CHANGED" or not ready then return end
  local slot = tonumber(a1); if not slot or A.IsSecret(a1) or slot < 1 or slot > 19 or slot == 4 or slot == 19 then return end
  local new, old = linkOf(slot), worn[slot]
  worn[slot] = new
  if not new or new == old then return end
  -- the item's data may still be loading: look again in a moment once, then judge
  local function judge()
    local e = U.Judge(slot, new, old)
    if e then record(e); U.Card() end
  end
  if A.ItemInfo(new) then judge() else ns.Sched.After(2, judge, "upgrades judge") end
end
-- 5.0.592: Equip card. An item in your bags that beats what you wear gets a line with the item and a click to put it on. Never automatic, never in a fight.
local EQ = { { key = "upgrade", label = "Upgrades" }, { key = "head", label = "Total" } }
local function bagLink(bag, slot)
  local f = (_G.C_Container and _G.C_Container.GetContainerItemLink) or _G.GetContainerItemLink
  local l = f and A.Safe(f, bag, slot)
  if type(l) == "string" and not A.IsSecret(l) then return l end
end
local function equipNow(c)
  if A.InCombat and A.InCombat() then ns.Say("Equip after the fight."); return end
  -- using a bag item while a shop, bank, mailbox, trade or auction window is open would sell, deposit, attach or offer it instead of wearing it
  for _, n in ipairs({ "MerchantFrame", "BankFrame", "SendMailFrame", "TradeFrame", "AuctionFrame", "GuildBankFrame" }) do
    local fr = _G[n]
    if fr and fr.IsShown and A.Yes(fr.IsShown, fr) then ns.Say("Close the " .. (n:gsub("Frame$", ""):lower()) .. " window first, then click again."); return end
  end
  if bagLink(c.bag, c.slot) ~= c.link then ns.Say("That item moved: the card refreshes."); U.EquipCard(); return end
  local f = (_G.C_Container and _G.C_Container.UseContainerItem) or _G.UseContainerItem
  if f then pcall(f, c.bag, c.slot) end
end
function U.EquipCard(force)
  if not (ns.Modules.IsOn("upgrades") and opt("equip") ~= false) then ns.Dock.Hide("upgequip"); return end
  if A.InCombat and A.InCombat() and not force then U.after = true; return end      -- 5.0.738: looked at again when the fight ends
  U.after = nil; ns.Load("items")
  local G = ns.Gear; if not (G and G.Rebuild and G.Upgrades) then return end
  if G.dirty or not G.bagRes then pcall(G.Rebuild) end
  local list = {}
  for _, c in ipairs(G.Upgrades() or {}) do if c.link and c.bag and c.slot and (c.kind == "upgrade" or c.kind == "empty") and bagLink(c.bag, c.slot) == c.link then list[#list + 1] = c end end
  if #list == 0 and not force then ns.Dock.Hide("upgequip"); return end
  local rows = { { type = "head", text = #list == 0 and "No upgrades in your bags" or (#list .. (#list == 1 and " upgrade" or " upgrades") .. " in your bags") } }
  for i = 1, math.min(#list, tonumber(opt("equipRows")) or 3) do
    local c = list[i]
    local info = A.ItemInfo(c.link)
    rows[#rows + 1] = { type = "upgrade", icon = info and info.icon, link = c.link,
      text = ("%s  %s"):format(c.link, c.kind == "empty" and "|cff80e680empty slot|r" or ("|cff80e680+" .. math.floor((c.pct or 0) + .5) .. "%|r")),
      click = function() equipNow(c) end, clickTip = "Click: equip it (a Bind on Pickup item asks you first)." }
  end
  ns.Dock.Show("upgequip", { title = "Equip", icon = "Interface\\Icons\\INV_Chest_Plate07", w = 300, fit = true, rows = rows, lineTypes = EQ, force = force,
    tip = "Gear in your bags that beats what you wear. Click a line to equip it; nothing is equipped by itself and never in a fight. Right-click to snooze." })
end
local equipHooked
local function hookEquip()
  if equipHooked or opt("equip") == false or not ns.State then return end
  equipHooked = true
  ns.State.OnChange("bags", "upgequip", function() if opt("equip") ~= false then ns.Ev.Coalesce("upgequip", 1.2, U.EquipCard) end end)
  ns.Ev.On("PLAYER_EQUIPMENT_CHANGED", "upgequip", function() if opt("equip") ~= false then ns.Ev.Coalesce("upgequipworn", .5, function() if ns.Gear then ns.Gear.dirty = true end U.EquipCard() end) end end)
  ns.Ev.On("PLAYER_REGEN_ENABLED", "upgequip", function() if U.after then ns.Ev.Coalesce("upgequip", 1.2, U.EquipCard) end end)
end
function U.Snapshot() for s = 1, 19 do worn[s] = linkOf(s) end ready = true end
function U.OnLogin() ns.Sched.After(6, U.Snapshot, "upgrades snapshot"); ns.Sched.After(8, function() hookEquip(); U.EquipCard() end, "upgrades equip") end
function U.Preview()
  ns.Preview.Show("upgrades", "Upgrades preview", function(p)
    p:Box(0, 0, 300, 120, .09, .09, .12, .96)
    p:Text(8, 8, "2 upgrades this session", .95, .95, .6, 284)
    p:Text(8, 28, "Soldier's Wristguards  Wrist  +14%", .6, .88, .66, 284)
    p:Text(8, 44, "Catacomb Cloak  Back  ilvl 11 > 14", .6, .88, .66, 284)
    p:Text(8, 96, "Equip card: Soldier's Cloak  +12%  (click to equip)", .6, .88, .66, 284)
    p:Text(8, 70, "Party 3  -  Deadmines (dungeon)  -  Quest reward", .6, .62, .68, 284)
  end)
end
S.Define("upgrades", {
  { key = "card", default = true, kind = "check", label = "Session card", tip = "The Upgrades dock card: what you upgraded since you logged in. It appears with the first upgrade.", tab = "Upgrades", preview = true },
  { key = "equip", default = true, kind = "check", label = "Equip card", tip = "A small card when gear in your bags beats what you wear, with a click to equip it. Nothing is equipped by itself and never in a fight.", tab = "Upgrades", preview = true },
  { key = "equipRows", default = 3, kind = "slider", min = 1, max = 6, step = 1, label = "Equip lines", tip = "Lines on the Equip card. How many bag upgrades the Equip card lists.", tab = "Upgrades" },
  { key = "rows", default = 6, kind = "slider", min = 3, max = 12, step = 1, label = "Lines on the card", tip = "How many of the newest upgrades the card lists.", tab = "Upgrades", preview = true },
})
S.OnChange("upgrades", "upgrades", function() U.Card(); hookEquip(); U.EquipCard() end)
ns.Mark("Helpers/Upgrades")

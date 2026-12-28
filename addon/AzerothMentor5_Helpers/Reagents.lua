-- Reagents coach: a card when a reagent your class spends is running low or gone (Warlock soul shards, Shaman ankhs, Paladin and Priest raid-buff reagents, Rogue flash powder).
-- Only for the classes that use one, and (where it is optional) only if you know the spell that uses it. Runs on bag changes only, coalesced; nothing runs while it is off or your class has none.
local ns = AzerothMentor5NS
local R = {}
ns.Reagents = R
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("reagents", k) end
-- class -> { item id, name, spell that needs it (nil = always), warn below }
local TABLE = {
  WARLOCK = { id = 6265, name = "Soul Shard", short = "Shards", icon = "Interface\\Icons\\INV_Misc_Gem_Amethyst_02", warn = 3 },
  SHAMAN = { id = 17030, name = "Ankh", short = "Ankhs", spell = "Reincarnation", icon = "Interface\\Icons\\INV_Jewelry_Talisman_06", warn = 2 },
  PALADIN = { id = 21177, name = "Symbol of Kings", short = "Symbols", spell = "Greater Blessing of Kings", icon = "Interface\\Icons\\INV_Misc_Rune_13", warn = 10 },
  PRIEST = { id = 17029, name = "Sacred Candle", short = "Candles", spell = "Prayer of Fortitude", icon = "Interface\\Icons\\INV_Misc_Candle_03", warn = 10 },
  ROGUE = { id = 5140, name = "Flash Powder", short = "Powder", spell = "Vanish", icon = "Interface\\Icons\\INV_Misc_Dust_01", warn = 3 },
}
local LT = { { key = "low", label = "Low" }, { key = "none", label = "None" } }
local function entry()
  local cls = select(2, _G.UnitClass("player"))
  local e = cls and TABLE[cls]; if not e then return nil end
  if e.spell then
    local known = (_G.IsPlayerSpell and e.sid and A.Safe(_G.IsPlayerSpell, e.sid)) or (ns.Api.Old.GetSpellInfo and A.Safe(ns.Api.Old.GetSpellInfo, e.spell))
    if not known then return nil end
  end
  return e
end
function R.Build(force)
  local e = entry(); if not e then return nil end
  if A.InCombat() and not force then return nil end
  local n = tonumber(A.ItemCount(e.id)) or 0
  local warn = tonumber(get("low")) or 0; if warn <= 0 then warn = e.warn end
  if n >= warn and not force then return nil end
  local rows = {}
  if n == 0 then rows[1] = { type = "none", icon = e.icon, text = "|cffff7766No " .. e.name .. "s left|r", tip = { e.name, "You have none. " .. (e.spell and (e.spell .. " needs it.") or "Spells that need it will fail.") .. " Restock before you need it." } }
  else rows[1] = { type = "low", icon = e.icon, text = ("|cffffa040Only %d %s%s left|r"):format(n, e.name, n == 1 and "" or "s"), tip = { e.name, "You carry " .. n .. ". The card shows under " .. warn .. "." } } end
  return { title = (e.short or e.name) .. " " .. n, icon = e.icon, rows = rows }      -- the title alone tells it, also when the cards are folded
end
function R.Update(force)
  if not ns.Modules.IsOn("reagents") or get("card") == false then ns.Dock.Hide("reagents"); return end
  local b = R.Build(force)
  if not b then ns.Dock.Hide("reagents"); return end
  ns.Dock.Show("reagents", { title = b.title, icon = b.icon, w = 230, fit = true, rows = b.rows, lineTypes = LT, force = force,
    tip = "A reagent your class spends is low or gone. Right-click to snooze." })
end
function R.Apply()
  if ns.Modules.IsOn("reagents") and get("card") ~= false and entry() then
    local f = function() ns.Ev.Coalesce("reagents", 2, function() R.Update(false) end) end
    ns.Ev.On("BAG_UPDATE_DELAYED", "reagents", f); ns.Ev.On("PLAYER_REGEN_ENABLED", "reagents", f)
    f()
  else ns.Ev.Off("BAG_UPDATE_DELAYED", "reagents"); ns.Ev.Off("PLAYER_REGEN_ENABLED", "reagents"); ns.Dock.Hide("reagents") end
end
function R.OnLogin() S.OnChange("reagents", "reagents", R.Apply); R.Apply() end
function R.Sample()
  ns.Dock.Show("reagents", { force = true, title = "Shards 2", icon = "Interface\\Icons\\INV_Misc_Gem_Amethyst_02", w = 230, fit = true, lineTypes = LT,
    rows = { { type = "low", icon = "Interface\\Icons\\INV_Misc_Gem_Amethyst_02", text = "|cffffa040Only 2 Soul Shards left|r" } }, tip = "A sample of the card." })
end
function R.Report()
  local e = entry()
  return ("Reagents check: module %s, card %s, class reagent %s, carried %s, card now %s"):format(tostring(ns.Modules.IsOn("reagents")), tostring(get("card") ~= false),
    e and e.name or "none for this class (or its spell is not known)", e and tostring(A.ItemCount(e.id)) or "-", R.Build(false) and "shown" or "not needed")
end
function R.Preview()
  ns.Preview.Show("reagents", "Reagents preview", function(p)
    p:Box(0, 0, 230, 42, .05, .06, .08, .9); p:Text(8, 8, "Shards 2", 1, .82, .38, 210); p:Text(8, 24, "Only 2 Soul Shards left", 1, .66, .25, 210)
  end)
end
S.Define("reagents", {
  { key = "card", default = true, kind = "check", label = "Reagents card", tip = "A card when the reagent your class spends is low or gone: soul shards, ankhs, Symbols of Kings, Sacred Candles, Flash Powder. Only for those classes, and only if you know the spell that needs it.", tab = "Card", preview = true },
  { key = "low", default = 0, kind = "slider", min = 0, max = 40, step = 1, label = "Low at", tip = "Show the card when you carry fewer than this. 0 uses the usual number for your reagent.", tab = "Card" },
})
ns.Mark("Helpers/Reagents")

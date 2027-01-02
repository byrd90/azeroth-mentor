-- Core/Modules: the module registry. Every feature module is declared here by a small descriptor; its body loads only when it is on, relevant,
-- not handled by another addon, and needed (its page or window opens, a tooltip it provides is shown, its event fires).
--   ns.Module{ key, label, area, icon, games, relevant = fn, detect = { "Polestar" }, group = "items" (the companion folder), tips = { "item" }, features = {...}, status = "soon" | "on" }
-- Status: "soon" (not ported yet), "off" (switched off), "other" (another addon already does it and Detect is on), "notrelevant" (class or game), "on".
local _, ns = ...
local M = {}
ns.Modules = M
local mods, order = {}, {}
M.list = order

local function db() AzerothMentor5DB = AzerothMentor5DB or {}; AzerothMentor5DB.mod = AzerothMentor5DB.mod or {}; return AzerothMentor5DB.mod end

local FEAT = { __index = function(t, k)   -- the plain-language feature lines live in the UI companion (UI/FeatureText.lua), read only when a page, the roadmap or the search asks
  if k ~= "features" then return nil end
  local ft = ns.FeatureText; if not ft and ns.Load then pcall(ns.Load, "ui"); ft = ns.FeatureText end
  local f = ft and ft[rawget(t, "key")]; if f then rawset(t, "features", f) end
  return f
end }
function ns.Module(d)
  setmetatable(d, FEAT)
  if not mods[d.key] then order[#order + 1] = d.key end
  d.status = d.status or "soon"
  mods[d.key] = d
  return d
end
function M.Get(key) return mods[key] end

function M.Enabled(key) local v = db()[key]; if v == nil then return true end return v ~= false end
function M.SetEnabled(key, on) if on then db()[key] = nil else db()[key] = false end; if ns.OnFeatureChange then pcall(ns.OnFeatureChange) end end
function M.DetectOn(key) local v = (db()[key .. "_detect"]); if v == nil then return true end return v ~= false end
function M.SetDetect(key, on) if on then db()[key .. "_detect"] = nil else db()[key .. "_detect"] = false end end   -- (not "on and nil or false": that is always false)

-- the other addon that already does this (and is loaded), or nil
function M.Other(key)
  local d = mods[key]; if not d or not d.detect or not M.DetectOn(key) then return nil end
  for _, name in ipairs(d.detect) do if ns.Api.AddonLoaded(name) then return name end end
end
function M.Relevant(key)
  local d = mods[key]; if not d then return false end
  if d.games and not d.games[ns.Game.key] then return false end
  if d.devOnly == "dev" then if not (ns.DevMode and ns.DevMode()) then return false end      -- not public-ready (Rotation Lab): the author's Dev mode only
  elseif d.devOnly and not (ns.DebugMode and ns.DebugMode()) then return false end      -- tester tools: only in Debug / Dev mode
  if d.relevant then local ok, r = pcall(d.relevant); if ok and r == false then return false end end
  return true
end
function M.Status(key)
  local d = mods[key]; if not d then return "soon" end
  if d.status == "soon" then return "soon" end
  if not M.Relevant(key) then return "notrelevant" end
  if not M.Enabled(key) then return "off" end
  if M.Other(key) then return "other" end
  return "on"
end
function M.Keys() local l = {}; for i, k in ipairs(order) do l[i] = k end return l end
function M.IsOn(key) return M.Status(key) == "on" end
-- the tooltip line of a module that says "handled by another addon" for its windows can still add its one verdict line (tipsWhenOther): only when the tooltip does not already say it
function M.TipOn(key) local st = M.Status(key); if st == "on" then return true end local d = mods[key]; return st == "other" and d and d.tipsWhenOther and true or false end
local LABEL = { soon = "Coming soon", off = "Off", other = "Handled by another addon", notrelevant = "Not for your character", on = "On" }
function M.StatusText(key) local st = M.Status(key); local o = st == "other" and M.Other(key); return LABEL[st] .. (o and (" (" .. o .. ")") or "") end

-- load the body (its companion folder). Never in combat for modules that touch secure frames.
function M.Load(key, force)
  local d = mods[key]; if not d or not (M.IsOn(key) or (force and M.Status(key) ~= "soon")) then return false end
  if d.secure and ns.Api.InCombat() then return false end
  if d.group then return ns.Load(d.group) end
  return true
end

-- a setting that makes a login-only body worth loading (auto learn talents) was switched on in this session: load it now, once
function M.Wake(key)
  local d = mods[key]; if not d or d.woke or not M.IsOn(key) then return end
  local ol = d.onLogin; if type(ol) == "function" then ol = ol() end
  if ol == true or not ol then return end
  d.woke = true
  if M.Load(key) then local api = ns[d.api]; if api and api.OnLogin then ns.Try("wake " .. key, api.OnLogin) end end
end
-- at login: tell Tips which module wants which tooltip kind (the hooks are installed only for kinds somebody wants)
ns.Ev.Login("testask", function() if ns.DebugUI() and AzerothMentor5DB and AzerothMentor5DB.askVer ~= ns.version then ns.Sched.After(30, function() if ns.Load("tools") then pcall(ns.TestWin.Rebuild) end end) end end)   -- once per update: work out which windows are still to be tested
ns.Ev.Login("modules", function()
  local paint = {}
  for _, key in ipairs(order) do
    local d = mods[key]
    if d.tips and M.TipOn(key) then for _, kind in ipairs(d.tips) do ns.Tips.Want(kind, key) end end
    -- events the module wants: registered here (cheap); the body loads the first time one fires and gets it through ns[d.api].OnEvent
    if d.paint and M.IsOn(key) then paint[#paint + 1] = key end
    -- onLogin: a tiny body that must act once at login (the quest glow keeper). Loaded a few seconds after login, not during it.
    local ol = d.onLogin; if type(ol) == "function" then ol = ol() end
    if ol and M.IsOn(key) then ns.Sched.After(3, function() if M.Load(key) then local api = ns[d.api]; if api and api.OnLogin then ns.Try("onLogin " .. key, api.OnLogin) end end end) end
    if (d.hooks or d.frames) and M.IsOn(key) and _G.hooksecurefunc then   -- the game's own window: its toggles and its frames (a window can open without calling a toggle). The first open loads the module and gives it the call (api.OnHook). Anything that does not exist yet (its game add-on loads later) is hooked when that add-on loads.
      d.hooked = {}
      local function fire(fn) if M.IsOn(key) and M.Load(key) then local api = ns[d.api]; if api and api.OnHook then api.OnHook(fn) end end end
      local function hookAll()
        local miss
        for _, fn in ipairs(d.hooks or {}) do
          if not d.hooked[fn] then if type(_G[fn]) == "function" then d.hooked[fn] = true; pcall(_G.hooksecurefunc, fn, function() fire(fn) end) else miss = true end end
        end
        for _, fr in ipairs(d.frames or {}) do
          local f = _G[fr]
          if f and f.HookScript then if not d.hooked[fr] then d.hooked[fr] = true; f:HookScript("OnShow", function() fire(fr) end); if f:IsShown() then fire(fr) end end else miss = true end
        end
        if miss and not d.waiting then d.waiting = true; ns.Ev.On("ADDON_LOADED", "hook_" .. key, hookAll) elseif not miss and d.waiting then d.waiting = nil; ns.Ev.Off("ADDON_LOADED", "hook_" .. key) end   -- registered once (it used to add itself again on every add-on load)
      end
      hookAll()
    end
    if d.events and M.IsOn(key) then
      for _, e in ipairs(d.events) do
        ns.Ev.On(e, "mod_" .. key, function(ev, ...)
          if M.IsOn(key) and (not d.gate or d.gate(ev, ...)) and M.Load(key) then      -- gate: a cheap test in the core so a folder is not loaded for an event that does not concern it
            for _, name in ipairs(type(d.api) == "table" and d.api or { d.api }) do local api = ns[name]; if api and api.OnEvent then api.OnEvent(ev, ...) end end
          end
        end)
      end
    end
  end
  -- bag overlays: nothing runs until a bag is opened; the body loads then and paints once (d.paint = function name on ns[d.api])
  if #paint > 0 and _G.hooksecurefunc then
    local function onOpen()
      ns.Ev.Coalesce("bagpaint", 0.12, function()
        local done = {}
        for _, key in ipairs(paint) do
          local d = mods[key]
          if M.IsOn(key) and not done[d.api] and M.Load(key) then done[d.api] = true; local api = ns[d.api]; if api and api[d.paint] then ns.Try("bagpaint", api[d.paint]) end end
        end
      end)
    end
    for _, name in ipairs({ "OpenAllBags", "ToggleAllBags", "ToggleBackpack", "OpenBackpack", "ToggleBag", "OpenBag" }) do
      if type(_G[name]) == "function" then pcall(_G.hooksecurefunc, name, onOpen) end
    end
    M.onBagOpen = onOpen
  end
end)

-- the descriptors: one line each. status = "on" only for the modules that are ported. features = what the 4.6 module did (the test windows list the same).
local function mod(key, label, area, extra) local d = { key = key, label = label, area = area }; for k, v in pairs(extra or {}) do d[k] = v end ns.Module(d) end
mod("items", "Items and bags", "gear", { status = "on", tipsWhenOther = true, group = "items", tips = { "item" }, detect = { "Polestar" }, icon = "Interface\\Icons\\INV_Misc_Bag_08",
  actions = { { "Bag review", function() ns.Items.Review() end }, { "Sell coin", function() ns.Items.SellCoin() end }, { "Make room", function() ns.Items.MakeRoom() end }, { "Other characters", function() ns.Alts.Card(true) end } },
  preview = function() ns.Items.Preview() end, events = { "MERCHANT_SHOW", "MERCHANT_CLOSED", "PLAYER_LEVEL_UP", "PLAYER_EQUIPMENT_CHANGED" }, api = "Items", paint = "PaintBags",
  -- load at login only when this character is not saved yet (or was saved over 12 hours ago): the folder holds the recorder that remembers your characters
  onLogin = function() local d = AzerothMentor5DB; local g = _G.UnitGUID and _G.UnitGUID("player"); local r = d and d.alts and g and d.alts[g]; return not r or ((_G.time and _G.time() or 0) - (tonumber(r.seen) or 0)) > 43200 end })
-- compact bags: secure bag slots, so the folder never loads in combat (secure = true). It loads when opened (/am5 bags, its key, the page) or a few seconds after login when the bag key opens it.
mod("bags", "Compact bags", "gear", { status = "on", group = "bags", api = "Bags", secure = true, icon = "Interface\\Icons\\INV_Misc_Bag_10",
  onLogin = function() local d = AzerothMentor5DB and AzerothMentor5DB.m and AzerothMentor5DB.m.bags; return not (type(d) == "table" and d.bagKey == "off" and AzerothMentor5DB.m.bagKey848) and ns.Settings.Get("bags", "enabled") ~= false end,
  actions = { { "Open compact bags", function() ns.Bags.Toggle() end }, { "Compact bags check", function() ns.TestWin.Copy(ns.Bags.Report()) end } }, preview = function() ns.Bags.Preview() end })
mod("gearfind", "Finder", "gear", { status = "on", group = "items", icon = "Interface\\Icons\\INV_Misc_Spyglass_03", api = "GearFind", events = { "ZONE_CHANGED_NEW_AREA" }, gate = function() local m = AzerothMentor5DB and AzerothMentor5DB.m; local g = m and m.goals; local k = g and _G.UnitGUID and _G.UnitGUID("player"); return k ~= nil and type(g[k]) == "table" and next(g[k]) ~= nil end,
  actions = { { "Open Path", function() ns.GearFind.Open("path") end }, { "Open Goals", function() ns.GearFind.Open("goals") end }, { "Open Enchants", function() ns.GearFind.Open("enchant") end }, { "Open Suggest", function() ns.GearFind.Open("now") end }, { "Open Quests", function() ns.GearFind.Open("quest") end }, { "Open Crafted", function() ns.GearFind.Open("pattern") end }, { "Suggest check", function() ns.TestWin.Copy(ns.GearFind.Report()) end } }, preview = function() ns.GearFind.Preview() end })
mod("style", "Style", "gear", { status = "on", group = "items", detect = { "GearQuestForever" }, icon = "Interface\\Icons\\INV_Misc_Spyglass_02",
  actions = { { "Next style", function() ns.GearFind.StyleCycle() end } }, preview = function() ns.GearFind.Preview() end })
mod("gear", "Arrows", "gear", { status = "on", group = "items", tips = { "item" }, detect = { "Pawn" }, icon = "Interface\\Icons\\INV_Chest_Plate07",
  actions = { { "Upgrades in bags", function() ns.Gear.ShowUpgrades() end }, { "Party line check", function() ns.TestWin.Copy(ns.Rolls.Report()) end }, { "Quest card check", function() ns.TestWin.Copy(ns.QuestPick.Report()) end } },
  preview = function() ns.Items.Preview() end, events = { "MERCHANT_UPDATE", "START_LOOT_ROLL", "LOOT_OPENED", "QUEST_COMPLETE", "QUEST_FINISHED" }, api = { "Items", "QuestPick" }, paint = "PaintBags" })
mod("rollwin", "Loot roll window", "gear", { status = "on", group = "items", icon = "Interface\\Buttons\\UI-GroupLoot-Dice-Up", detect = { "ElvUI", "XLoot", "XLootGroup", "EllesmereUILoot", "LootRollFrames" },
  actions = { { "Show an example", function() ns.RollWin.Example() end }, { "Roll window check", function() ns.TestWin.Copy(ns.RollWin.Report()) end } }, preview = function() ns.RollWin.Preview() end,
  events = { "START_LOOT_ROLL" }, api = "RollWin" })
mod("vendor", "Vendor plans", "gear", { status = "on", group = "vendor", onLogin = function() local S = ns.Settings; return S and S.Get("vendor", "questCoin") == true end, icon = "Interface\\Icons\\INV_Misc_Coin_01",
  actions = { { "Stack buying check", function() ns.TestWin.Copy(ns.StackBuy.Report()) end }, { "Shopping card", function() ns.BuyPlan.Show(true) end }, { "Where to buy", function() ns.Vendors.Card(true) end } }, events = { "MERCHANT_SHOW", "MERCHANT_CLOSED", "MERCHANT_UPDATE" }, api = { "BuyPlan", "QuestBuy", "Vendors", "StackBuy" }, tips = { "item" }, preview = function() ns.Vendors.Preview() end })
mod("loot", "Loot", "gear", { status = "on", group = "vendor", icon = "Interface\\Icons\\INV_Misc_Bag_07",
  actions = { { "Last loot", function() ns.LootCard.Card(true) end }, { "Left behind", function() ns.LootCard.LeftCard(true) end } }, events = { "LOOT_OPENED", "CHAT_MSG_LOOT", "CHAT_MSG_MONEY" }, api = "LootCard", tips = { "item" } })
mod("world", "World tips", "world", { status = "on", group = "world", icon = "Interface\\Icons\\INV_Misc_Map_01", detect = { "ForeverLootSparkles" }, onLogin = true, preview = function() ns.QuestGlow.Preview() end,
  actions = { { "Glow status", function() ns.TestWin.Copy("Quest item glow: " .. ns.QuestGlow.Status()) end } }, events = { "PLAYER_REGEN_ENABLED", "CVAR_UPDATE" }, api = "QuestGlow" })
mod("places", "Places", "world", { status = "on", group = "world", icon = "Interface\\Icons\\INV_Misc_Map_01",
  actions = { { "Open Places", function() ns.Places.Window(true) end }, { "Lead me to my trainer", function() ns.Places.LeadNearest("trainer") end }, { "Party arrow", function() ns.Places.LeadParty() end }, { "Party arrows window", function() ns.PartyArrow.Show() end }, { "Places check", function() ns.TestWin.Copy(ns.Places.Status()) end } },
  preview = function() ns.Places.Preview() end, api = "Places", onLogin = function() local d = AzerothMentor5DB and AzerothMentor5DB.m and AzerothMentor5DB.m.places; local u = AzerothMentor5DB and AzerothMentor5DB.ui and AzerothMentor5DB.ui.partyarrows; return (d and d.a_auto == true) or (u and u.wasOpen == true) or false end,
  events = { "MERCHANT_SHOW", "BANKFRAME_OPENED", "AUCTION_HOUSE_SHOW", "TAXIMAP_OPENED", "MAIL_SHOW" } })
mod("travel", "Travel", "world", { status = "on", group = "world", icon = "Interface\\Icons\\INV_Misc_Map_01", api = "Travel", onLogin = true, detect = { "NaowhForever", "ForeverTransport", "NauticusClassic" },
  actions = { { "Travel check", function() ns.TestWin.Copy(ns.Travel.Report()) end }, { "Forget ships", function() ns.Travel.Forget() end } }, preview = function() ns.Travel.Preview() end })
mod("mapicons", "Map icons", "world", { status = "on", group = "world", icon = "Interface\\Icons\\INV_Misc_Map02", onLogin = true, api = "MapIcons",
  actions = { { "Doubles", function() ns.MapIcons.Ask(true) end }, { "Map icons check", function() ns.TestWin.Copy(ns.MapIcons.Report()) end }, { "Flight map check", function() ns.TestWin.Copy(ns.FlightMap.Report()) end } }, preview = function() ns.MapIcons.Preview() end, events = { "SKILL_LINES_CHANGED" } })
-- helpers folder: enemy alerts, mail card, trainer card, fish log
mod("alerts", "Enemy alerts", "combat", { status = "on", group = "helpers", icon = "Interface\\Icons\\Ability_DualWield", detect = { "Spy", "Spy_Classic", "SpyClassic", "Spy_Forever", "SpyForever", "Spy_TBC" },
preview = function() ns.EnemyAlert.Preview() end,
  events = { "NAME_PLATE_UNIT_ADDED" }, api = "EnemyAlert",
  gate = function(_, unit) local A = ns.Api; return type(unit) == "string" and A.Yes(_G.UnitIsPlayer, unit) and A.Yes(_G.UnitCanAttack, "player", unit) end })
mod("mail", "Mail", "tools", { status = "on", group = "helpers", icon = "Interface\\Icons\\INV_Letter_15", detect = { "Postal" },
  actions = { { "Check for mail", function() ns.Mail.Check(true) end } }, preview = function() ns.Mail.Preview() end,
  events = { "UPDATE_PENDING_MAIL", "MAIL_SHOW", "MAIL_INBOX_UPDATE", "MAIL_CLOSED" }, api = "Mail", onLogin = true })
mod("bankmove", "Bank", "gear", { status = "on", group = "items", icon = "Interface\\Icons\\INV_Misc_Bag_10", detect = { "BankStack" }, api = "BankMove",
  actions = { { "Show the panel", function() ns.BankMove.Show() end }, { "Bank check", function() ns.TestWin.Copy(ns.BankMove.Report()) end } }, preview = function() ns.BankMove.Preview() end,
  events = { "BANKFRAME_OPENED", "BANKFRAME_CLOSED" } })
mod("trainer", "Trainer", "me", { status = "on", group = "helpers", icon = "Interface\\Icons\\INV_Misc_Book_09", detect = { "WhatsTraining", "TrainerTracker" },
  actions = { { "Show the card", function() ns.Trainer.Card(true) end }, { "Trainer window", function() ns.TrainerWin.Open(true) end }, { "Trainer check", function() ns.TestWin.Copy(ns.Trainer.Check()) end } }, preview = function() ns.Trainer.Preview() end,
  events = { "TRAINER_SHOW", "TRAINER_UPDATE", "TRAINER_CLOSED", "MERCHANT_SHOW" }, api = "Trainer", gate = function(ev) return ev ~= "MERCHANT_SHOW" or (_G.UnitClass and select(2, _G.UnitClass("player")) == "WARLOCK") end })
mod("fishing", "Fishing", "profs", { tips = { "object" }, status = "on", group = "helpers", icon = "Interface\\Icons\\Trade_Fishing", detect = { "FishingBuddy", "FishingKit", "FishingKit_Classic", "Angler", "ReelMaster", "ReelMasterTBC", "FishButton", "FishingAce", "FishingCastLure", "AvidAngler", "MasterCraft", "Mastercraft", "MasterCraft_Forever", "Mastercraft_Forever", "MasterCraftForever", "OneKeyFishing", "ForeverAngler", "Forever_Angler", "FishFry_Forever", "FishFryForever", "Fishmonger", "TheFishingLog", "QuickFish", "Luredon", "NamazuFishing", "ModernFishing" },
  actions = { { "Show the log", function() ns.FishLog.Card(true) end }, { "Fishing button", function() ns.FishButton.Show() end }, { "Fishing key", function() ns.FishGuide.KeyWindow() end }, { "Fishing guide", function() ns.FishGuide.Open() end }, { "Test sounds", function() ns.FishExtras.TestSounds() end }, { "Fishing check", function() ns.TestWin.Copy(ns.FishButton.Status()) end } }, preview = function() ns.FishLog.Preview() end,
  relevant = function() for _, id in ipairs({ 7620, 7731, 7732, 18248, 33095, 51294 }) do if ns.Api.SpellKnown(id) then return true end end return false end,
  events = { "LOOT_OPENED" }, api = "FishLog", onLogin = true, gate = function() return ns.Api.Safe(_G.IsFishingLoot) == true end })
mod("checks", "Checks and reminders", "combat", { status = "on", group = "helpers", icon = "Interface\\Icons\\INV_Misc_Note_01",
actions = { { "Preview", function() ns.Checks.Card(true) end }, { "Show Ready? bar", function() ns.Checks.Bar(true) end }, { "Show Stones card", function() ns.Checks.StonesCard(true) end } },
  events = { "PLAYER_ENTERING_WORLD", "READY_CHECK" }, api = "Checks", onLogin = function() return ns.Settings.Get("checks", "remind") ~= false end,   -- the setting is defined inside the file that has not loaded yet, so before it is ever saved it reads nil: only an explicit off stops the login load
 
  gate = function(ev) if ev ~= "PLAYER_ENTERING_WORLD" then return true end local i, t = ns.Api.Safe(_G.IsInInstance); return i == true and t == "party" end })
mod("pet", "Pet care", "combat", { status = "on", group = "helpers", icon = "Interface\\Icons\\Ability_Hunter_BeastCall", tips = { "unit", "item" },
  actions = { { "Open Feed macro", function() ns.PetWatch.Open() end }, { "Dungeon demon", function() ns.PetWatch.DungeonCard(true) end }, { "Demon pick check", function() ns.TestWin.Copy(ns.DemonPick.Report()) end }, { "Pet check", function() ns.TestWin.Copy(ns.PetWatch.Status()) end } }, preview = function() ns.PetWatch.Preview() end,
  relevant = function() local _, c = ns.Api.Safe(_G.UnitClass, "player"); return c == "HUNTER" or c == "WARLOCK" end, api = "PetWatch", onLogin = true })
mod("stones", "Stones", "combat", { status = "on", group = "helpers", icon = "Interface\\Icons\\INV_Stone_04", api = "Stones", onLogin = true, detect = { "Necrosis", "NecrosisClassic", "Necrosis-Classic", "NecrosisLK" },
  relevant = function() local _, c = ns.Api.Safe(_G.UnitClass, "player"); return c == "WARLOCK" end,
  actions = { { "Reset place", function() ns.Stones.ResetPlace() end }, { "Stones check", function() ns.TestWin.Copy(ns.Stones.Report()) end } }, preview = function() ns.Stones.Preview() end })
mod("gearstatus", "Gear status", "combat", { status = "on", group = "helpers", icon = "Interface\\Icons\\INV_Hammer_20", detect = { "Broker_DurabilityInfo", "DurabilityStatus", "ArmorDurability" },
  actions = { { "Show the card", function() ns.GearStatus.Card(true) end }, { "Show the colours", function() ns.GearStatus.Test() end }, { "Banner sample", function() ns.GearStatus.BannerSample() end }, { "Banner place", function() ns.GearStatus.BannerReset() end }, { "Gear status check", function() ns.TestWin.Copy(ns.GearStatus.Status()) end } }, preview = function() ns.GearStatus.Preview() end,
  events = { "UPDATE_INVENTORY_DURABILITY", "MERCHANT_SHOW", "MERCHANT_UPDATE", "PLAYER_REGEN_ENABLED", "ZONE_CHANGED", "ZONE_CHANGED_NEW_AREA" }, api = "GearStatus", onLogin = true })
mod("dungeonbar", "Dungeon boss bar", "combat", { status = "on", group = "helpers", icon = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01", detect = { "DungeonMaster", "Dungeon_Master", "DungeonProgress" },
actions = { { "Open bar", function() ns.DungeonBar.Reopen() end }, { "Reset kills", function() ns.DungeonBar.Reset() end }, { "Show an example", function() ns.DungeonBar.Test() end }, { "Dungeon card", function() ns.DungeonBar.Card(true) end }, { "Dungeon bar check", function() ns.TestWin.Copy(ns.DungeonBar.Status()) end } }, preview = function() ns.DungeonBar.Preview() end,
  events = { "PLAYER_ENTERING_WORLD" }, api = "DungeonBar",
  gate = function() local i, t = ns.Api.Safe(_G.IsInInstance); return (i == true and (t == "party" or t == "raid")) or (ns.DungeonBar ~= nil and ns.DungeonBar.Shown()) end })
mod("pvpzone", "PvP zone card", "world", { status = "on", group = "world", icon = "Interface\\Icons\\INV_BannerPVP_02", detect = { "PvPStatus", "ZonePVP", "PvPZoneAlert" },
actions = { { "PvP zone check", function() ns.TestWin.Copy(ns.PvPZone.Status()) end }, { "Show the card", function() ns.PvPZone.Show() end } }, preview = function() ns.PvPZone.Preview() end,
  api = "PvPZone", onLogin = true })
mod("addons", "Addon manager", "tools", { status = "on", group = "win", icon = "Interface\\Icons\\INV_Misc_Gear_01",
  actions = { { "Open Addon manager", function() ns.AddonMgr.Open() end }, { "Addon check", function() ns.TestWin.Copy(ns.AddonMgr.Status()) end } }, preview = function() ns.AddonMgr.Preview() end, api = "AddonMgr",
  onLogin = function() local d = AzerothMentor5DB.m; return ns.Settings.Get("addons", "autoApply") == true and d ~= nil and type(d.addonSpecs) == "table" and next(d.addonSpecs) ~= nil end })
mod("upgrades", "Upgrade log", "gear", { status = "on", group = "helpers", icon = "Interface\\Icons\\INV_Misc_Book_09", api = "Upgrades", onLogin = function() return true end,
  events = { "PLAYER_EQUIPMENT_CHANGED", "QUEST_TURNED_IN", "MERCHANT_SHOW", "MAIL_SHOW" },
  actions = { { "Upgrades this session", function() ns.Upgrades.Card(true) end }, { "Upgrade history", function() ns.Upgrades.History() end }, { "Upgrade check", function() ns.TestWin.Copy(ns.Upgrades.Status()) end } }, preview = function() ns.Upgrades.Preview() end })
mod("groupwins", "Group wins", "party", { status = "on", group = "helpers", icon = "Interface\\Buttons\\UI-GroupLoot-Dice-Up", api = "GroupWins", onLogin = function() return true end,
  events = { "CHAT_MSG_LOOT" }, detect = { "RollTracker", "RCLootCouncil" },
  actions = { { "Group wins this session", function() ns.GroupWins.Card(true) end }, { "Group win history", function() ns.GroupWins.History() end }, { "Group wins check", function() ns.TestWin.Copy(ns.GroupWins.Status()) end } }, preview = function() ns.GroupWins.Preview() end })
mod("chat", "Chat", "tools", { status = "on", group = "win", icon = "Interface\\Icons\\INV_Misc_Note_01", api = "Chat",
  actions = { { "Open Chat", function() ns.Chat.Open() end }, { "Chat check", function() ns.TestWin.Copy(ns.Chat.Status()) end } }, preview = function() ns.Chat.Preview() end })
mod("errorlog", "Error collector and problems", "tools", { status = "on", group = "errors", icon = "Interface\\Icons\\Spell_Shadow_AuraOfDarkness", api = "ErrorLog", onLogin = true,
  actions = { { "Open Addon problems", function() ns.Problems.Open() end }, { "Report", function() if ns.Sender.Shown() then ns.Sender.Open() else ns.Say("Report: coming soon.") end end }, { "Error check", function() ns.TestWin.Copy(ns.Problems.Report()) end } }, preview = function() ns.Problems.Preview() end })
mod("professions", "Professions", "profs", { status = "on", group = "profs", tips = { "item" }, icon = "Interface\\Icons\\Trade_Tailoring",
  actions = { { "Open Professions", function() ns.Professions.Open() end }, { "Professions check", function() ns.TestWin.Copy(ns.Professions.Status()) end }, { "Overlays check", function() ns.Load("profs"); ns.TestWin.Copy(ns.ProfOverlays.Report()) end } }, preview = function() ns.Professions.Preview() end, api = "Professions",
  events = { "MERCHANT_SHOW", "TRADE_SKILL_SHOW", "CRAFT_SHOW", "TRAINER_SHOW" }, gate = function(ev) return ev ~= "MERCHANT_SHOW" or ns.Professions ~= nil or next(ns.State.Professions()) ~= nil end })
mod("qol", "Quality of life", "tools", { status = "on", group = "helpers", icon = "Interface\\Icons\\INV_Misc_Coin_01",
  actions = { { "Quality-of-life check", function() ns.TestWin.Copy(ns.Qol.Status()) end } }, preview = function() ns.Qol.Preview() end, api = "Qol", onLogin = true })
mod("talents", "Talents", "me", { status = "on", group = "class", icon = "Interface\\Icons\\Ability_Marksmanship",
  actions = { { "Open Talents", function() ns.Talents.Open() end }, { "Talents check", function() ns.TestWin.Copy(ns.Talents.Status()) end }, { "Talent guide", function() ns.Talents.Guide() end }, { "Talent guide check", function() ns.TestWin.Copy(ns.Talents.GuideReport()) end } }, preview = function() ns.Talents.Preview() end, api = "Talents", events = { "PLAYER_LEVEL_UP", "CHARACTER_POINTS_CHANGED", "PLAYER_TALENT_UPDATE" }, hooks = { "ToggleTalentFrame", "TogglePlayerSpellsFrame" }, frames = { "PlayerSpellsFrame", "PlayerTalentFrame", "ClassTalentFrame", "TalentFrame" },
  onLogin = function() local m = AzerothMentor5DB and AzerothMentor5DB.m; if m and m.talents and (m.talents.auto == true) then return true end if m and m.talents and m.talents.card == false then return false end local un = _G.GetUnspentTalentPoints and tonumber((_G.GetUnspentTalentPoints())) or 0; return un > 0 end })
mod("nameplates", "Nameplates", "world", { status = "on", group = "world", icon = "Interface\\Icons\\INV_Misc_Coin_01",
  actions = { { "Plates", function() ns.PlateStyle.Setup() end }, { "Redraw the icons", function() ns.NpcIcons.Refresh() end }, { "Nameplate check", function() ns.TestWin.Copy(ns.NpcIcons.Status() .. "\n" .. ns.QuestMarks.Status()) end }, { "Drop icons check", function() ns.TestWin.Copy(ns.DropMarks.Status()) end }, { "Probe plates", function() ns.TestWin.Copy(ns.NpcIcons.Probe()) end }, { "Name marks check", function() ns.TestWin.Copy(ns.NameMarks.Status()) end }, { "Plates check", function() ns.TestWin.Copy(ns.PlateStyle.Status()) end }, { "Plates sample", function() ns.PlateStyle.Preview() end }, { "Name marks: plate texts", function() ns.NameMarks.Dump() end }, { "Turn off 4.6 name marks", function() ns.TestWin.Copy(ns.NameMarks.TurnOff46()) end } }, preview = function() ns.NpcIcons.Preview() end, api = "NpcIcons", onLogin = true })
mod("nextpress", "NextPress", "combat", { status = "on", group = "np", icon = "Interface\\Icons\\Ability_Marksmanship", detect = { "Hekili", "Rotation Assist" },
  actions = { { "Spec", function() ns.NextPress.Spec() end }, { "Show a sample", function() ns.NextPress.Preview() end }, { "Rotation editor", function() ns.NextPress.Editor() end }, { "NextPress check", function() ns.TestWin.Copy(ns.NextPress.Status()) end } },
  preview = function() ns.NextPress.Preview() end, api = "NextPress", onLogin = true })
mod("lab", "Rotation Lab", "combat", { status = "on", devOnly = "dev", group = "lab", icon = "Interface\\Icons\\INV_Misc_Spyglass_02", detect = { "Hekili" },
  actions = { { "Open the Lab", function() ns.Lab.Open() end }, { "Recording (fights, self-check)", function() ns.Lab.Command("rec") end }, { "Lab report", function() ns.TestWin.Copy(ns.Lab.Status()) end }, { "Rule check list", function() ns.Load("lab"); ns.RuleAudit.Show() end }, { "Rule check report", function() ns.Load("lab"); ns.TestWin.Copy(ns.RuleAudit.Report()) end }, { "Theory report", function() ns.Load("lab"); ns.TestWin.Copy(ns.Lab.Theory()) end }, { "Reference report", function() ns.Load("lab"); ns.TestWin.Copy(ns.Lab.Reference()) end }, { "Calibrate", function() ns.Load("lab"); ns.Lab.Calibrate() end }, { "Calibration report", function() ns.Load("lab"); ns.TestWin.Copy(ns.Lab.Calibration()) end } },
  preview = function() ns.Lab.Open() end, events = { "SPELLS_CHANGED", "PLAYER_LEVEL_UP" }, api = "Lab", onLogin = true })
mod("combat", "Combat recap", "combat", { status = "on", group = "combat", icon = "Interface\\Icons\\Ability_SteelMelee",
  actions = { { "Open Combat", function() ns.Combat.Open() end }, { "Compare", function() ns.Combat.Open("group") end }, { "Test recap card", function() ns.Combat.TestRecap() end }, { "Test killed-you alert", function() ns.Combat.TestNemesis() end }, { "Combat check", function() ns.TestWin.Copy(ns.Combat.Status()) end } },
  preview = function() ns.Combat.Preview() end, api = "Combat", onLogin = true })
mod("party", "Party", "tools", { status = "on", group = "helpers", icon = "Interface\\Icons\\Achievement_GuildPerk_EverybodysFriend",
  actions = { { "Open Party", function() ns.Party.Open() end }, { "Note on target", function() ns.Party.Notes.Open("target") end }, { "Party check", function() ns.TestWin.Copy(ns.Party.Status()) end } },
  preview = function() ns.Party.Preview() end, api = "Party", onLogin = true })
mod("keys", "Keys", "tools", { status = "on", group = "keys", icon = "Interface\\Icons\\INV_Misc_Key_03",
  actions = { { "Open Keys", function() ns.Keys.Open() end }, { "Key picture", function() ns.Keys.Board.Open() end }, { "Keys check", function() ns.TestWin.Copy(ns.Keys.Status()) end }, { "Extra copies report", function() ns.TestWin.Copy(ns.Keys.Write.DuplicatesText()) end }, { "Key planner log", function() ns.TestWin.Copy(ns.Keys.Write.LogText()) end }, { "Key picture report", function() ns.TestWin.Copy(ns.Keys.Board.Report()) end } },
  preview = function() ns.Keys.Preview() end, api = "Keys", onLogin = true })
mod("combattext", "Combat text", "combat", { status = "on", group = "combat", icon = "Interface\\Icons\\Ability_Warrior_Rampage", api = "CombatText",
  onLogin = function() local S = ns.Settings; return S and S.Get("combattext", "gOn") == true end,
  actions = { { "Combat text check", function() ns.TestWin.Copy(ns.CombatText.Status()) end } },
  preview = function() ns.CombatText.Preview() end })
mod("classguide", "My class", "me", { status = "on", group = "class", icon = "Interface\\Icons\\INV_Misc_Book_09", api = "ClassGuide",
  onLogin = function() local _, t = UnitClass("player"); return t == "WARLOCK" end,
  actions = { { "Open class guide", function() ns.ClassGuide.Open() end }, { "Class guide check", function() ns.TestWin.Copy(ns.ClassGuide.Status()) end } },
  preview = function() ns.ClassGuide.Preview() end })
mod("tames", "Beast notebook", "me", { status = "on", group = "class", icon = "Interface\\Icons\\Ability_Hunter_BeastTaming", tips = { "unit" }, api = "Tames", onLogin = function() local _, t = UnitClass("player"); return t == "HUNTER" end,
  relevant = function() local _, c = ns.Api.Safe(_G.UnitClass, "player"); return c == "HUNTER" end, detect = { "HunterTools", "Petopia" },
  actions = { { "Open beast notebook", function() ns.Tames.Open() end }, { "Beast check", function() ns.TestWin.Copy(ns.Tames.Report()) end } }, preview = function() ns.Tames.Preview() end })
mod("tipcursor", "Tooltip at the cursor", "qol", { status = "on", group = "helpers", icon = "Interface\\Icons\\INV_Misc_Eye_01", api = "TipCursor",
  onLogin = function() local S = ns.Settings; return S and S.Get("tipcursor", "mode") ~= "default" end,
  actions = { { "Tooltip check", function() ns.TestWin.Copy(ns.TipCursor.Status()) end } }, preview = function() ns.TipCursor.Preview() end })
mod("unittip", "Unit tips", "qol", { status = "on", group = "helpers", tips = { "unit" }, onLogin = function() local d = AzerothMentor5DB and AzerothMentor5DB.m and AzerothMentor5DB.m.unittip; return d and (((tonumber(d.fontsize) or 0) > 0) or (d.scale ~= nil and tonumber(d.scale) ~= 100) or (d.fontface ~= nil and d.fontface ~= "game")) or false end, api = "UnitTip", icon = "Interface\\Icons\\INV_Misc_Eye_02", detect = { "TipTac", "TipTacReforged", "TipTac_Reforged", "TipTacForever", "TipTacReborn", "TipTacClassic", "TipTacTalents" },
  actions = { { "Unit tip check", function() ns.TestWin.Copy(ns.UnitTip.Status()) end } }, preview = function() ns.UnitTip.Preview() end })
mod("manaalert", "Mana and health alert", "combat", { status = "on", group = "helpers", icon = "Interface\\Icons\\INV_Potion_76", api = "ManaAlert",
  onLogin = function() local S = ns.Settings; return S and S.Get("manaalert", "on") == true end,
  actions = { { "Reset its place", function() ns.ManaAlert.Reset() end }, { "Mana alert check", function() ns.TestWin.Copy(ns.ManaAlert.Status()) end } }, preview = function() ns.ManaAlert.Preview() end })
mod("manadrink", "Mana drink macro", "tools", { status = "on", group = "helpers", icon = "Interface\\Icons\\INV_Drink_18", api = "ManaDrink",
  onLogin = true,
  actions = { { "Make the macro", function() ns.ManaDrink.CreateMacro() end }, { "Mana drink check", function() ns.TestWin.Copy(ns.ManaDrink.Report()) end } }, preview = function() ns.ManaDrink.Preview() end })
mod("heal", "Health items", "combat", { status = "on", group = "helpers", icon = "Interface\\Icons\\INV_Stone_04", api = "Heal", onLogin = true,
  actions = { { "Priority and items", function() ns.Heal.Order() end }, { "Set key", function() ns.Heal.SetKey() end }, { "Middle mouse", function() ns.Heal.MiddleMouse() end }, { "Clear key", function() ns.Heal.ClearKey() end }, { "Reset place", function() ns.Heal.ResetPlace() end }, { "Health items check", function() ns.TestWin.Copy(ns.Heal.Report()) end } }, preview = function() ns.Heal.Preview() end })
mod("manaitems", "Mana items", "combat", { status = "on", group = "helpers", icon = "Interface\\Icons\\INV_Potion_76", api = "ManaItems", onLogin = true,
  actions = { { "Priority and items", function() ns.ManaItems.Order() end }, { "Set key", function() ns.ManaItems.SetKey() end }, { "Middle mouse", function() ns.ManaItems.MiddleMouse() end }, { "Clear key", function() ns.ManaItems.ClearKey() end }, { "Reset place", function() ns.ManaItems.ResetPlace() end }, { "Mana items check", function() ns.TestWin.Copy(ns.ManaItems.Report()) end } }, preview = function() ns.ManaItems.Preview() end })
mod("food", "Food", "combat", { status = "on", group = "helpers", icon = "Interface\\Icons\\INV_Misc_Food_15", api = "FoodItems", onLogin = true,
  actions = { { "Priority and items", function() ns.FoodItems.Order() end }, { "Set key", function() ns.FoodItems.SetKey() end }, { "Middle mouse", function() ns.FoodItems.MiddleMouse() end }, { "Clear key", function() ns.FoodItems.ClearKey() end }, { "Reset place", function() ns.FoodItems.ResetPlace() end }, { "Food check", function() ns.TestWin.Copy(ns.FoodItems.Report()) end } }, preview = function() ns.FoodItems.Preview() end })
mod("boosts", "Boosts from your bags", "combat", { status = "on", group = "extras", icon = "Interface\\Icons\\INV_Potion_93", api = "Boosts", onLogin = true,
  actions = { { "Boosts check", function() ns.TestWin.Copy(ns.Boosts.Report()) end } }, preview = function() ns.Boosts.Preview() end })
mod("prices", "Auction House scan", "items", { status = "on", group = "extras", icon = "Interface\\Icons\\INV_Misc_Coin_01", api = "Prices", onLogin = true,
  actions = { { "Prices check", function() ns.TestWin.Copy(ns.Prices.Report()) end } }, preview = function() ns.Prices.Preview() end })
mod("gold", "Gold", "items", { status = "on", group = "extras", icon = "Interface\\Icons\\INV_Misc_Coin_17", api = "Gold", onLogin = true,
  actions = { { "Open Gold", function() ns.Gold.Open() end }, { "Gold check", function() ns.TestWin.Copy(ns.Gold.Report()) end } }, preview = function() ns.Gold.Preview() end })
mod("auction", "Auction list", "items", { status = "on", group = "extras", icon = "Interface\\Icons\\INV_Misc_Coin_02", api = "Auction", events = { "AUCTION_HOUSE_SHOW" },
  actions = { { "Open Auction list", function() ns.Auction.Open() end }, { "Auction check", function() ns.TestWin.Copy(ns.Auction.Report()) end } }, preview = function() ns.Auction.Preview() end })
mod("stats", "Statistics", "combat", { status = "on", group = "extras", icon = "Interface\\Icons\\INV_Misc_Book_09", api = "Stats", onLogin = true,
  actions = { { "Open statistics", function() ns.Stats.Open() end }, { "Statistics check", function() ns.TestWin.Copy(ns.Stats.Report()) end } }, preview = function() ns.Stats.Preview() end })
mod("ledger", "Gold ledger", "items", { status = "on", group = "extras", icon = "Interface\\Icons\\INV_Misc_Coin_02", api = "Ledger", onLogin = true,
  actions = { { "Open ledger", function() ns.Ledger.Open() end }, { "Ask target", function() ns.Ledger.Command("target") end }, { "Ledger check", function() ns.TestWin.Copy(ns.Ledger.Report()) end } }, preview = function() ns.Ledger.Preview() end })
mod("improve", "Improve (fight review)", "combat", { status = "on", group = "extras", icon = "Interface\\Icons\\Spell_Holy_BlessingOfStrength", api = "Improve", onLogin = true,
  actions = { { "Open Improve", function() ns.Improve.Open() end }, { "Improve check", function() ns.TestWin.Copy(ns.Improve.Report()) end } }, preview = function() ns.Improve.Preview() end })
mod("coach", "Coach", "combat", { status = "on", group = "extras", icon = "Interface\\Icons\\Ability_Hunter_MarkedForDeath", api = "Coach", onLogin = true,
  actions = { { "Open Coach", function() ns.Coach.Open() end }, { "Coach check", function() ns.TestWin.Copy(ns.Coach.Report()) end } }, preview = function() ns.Coach.Preview() end })
mod("mobwhy", "Creature tooltips", "world", { status = "on", group = "extras", icon = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01", api = "MobWhy", onLogin = true, tips = { "unit" },
  actions = { { "Creature tooltip check", function() ns.TestWin.Copy(ns.MobWhy.Report()) end } }, preview = function() ns.MobWhy.Preview() end })
mod("worth", "Worth", "world", { status = "on", group = "extras", icon = "Interface\\Icons\\INV_Misc_Coin_02", api = "Worth", tips = { "unit", "object", "item" }, events = { "LOOT_OPENED", "CHAT_MSG_MONEY", "UNIT_SPELLCAST_SENT", "ZONE_CHANGED_NEW_AREA" },
  actions = { { "Open Worth", function() ns.Worth.Open() end }, { "Worth check", function() ns.TestWin.Copy(ns.Worth.Report()) end }, { "Here check", function() ns.TestWin.Copy(ns.Worth.HereReport()) end }, { "Pins check", function() ns.TestWin.Copy(ns.Worth.PinStatus()) end }, { "Item lines check", function() ns.TestWin.Copy(ns.FdbTips.Report()) end }, { "Clear Worth data", function() ns.Worth.Reset() end } }, preview = function() ns.Worth.Preview() end })
mod("journal", "Dungeon journal", "world", { status = "on", group = "extras", detect = { "DungeonJournal" }, icon = "Interface\\Icons\\INV_Misc_Book_06", api = "Journal", onLogin = true,
  actions = { { "Open dungeon journal", function() ns.Journal.Open() end }, { "Journal check", function() ns.TestWin.Copy(ns.Journal.Report()) end } }, preview = function() ns.Journal.Preview() end })
mod("adventure", "Adventure", "world", { status = "on", group = "extras", icon = "Interface\\Icons\\INV_Misc_Map_01", api = "Adventure", onLogin = false,
  actions = { { "Open Adventure", function() ns.Adventure.Open() end }, { "Adventure check", function() ns.TestWin.Copy(ns.Adventure.Report()) end } }, preview = function() ns.Adventure.Preview() end })
mod("disenchant", "Disenchant advice", "profs", { status = "on", group = "extras", icon = "Interface\\Icons\\Spell_Holy_RemoveCurse", api = "Disenchant", onLogin = true, tips = { "item" }, relevant = function() return ns.Disenchant and ns.Disenchant.IsEnchanter() end,
  actions = { { "Disenchant window", function() ns.DEWin.Toggle() end }, { "Disenchant check", function() ns.TestWin.Copy(ns.Disenchant.Summary()) end }, { "Mats check", function() ns.TestWin.Copy(ns.DEWin.MatsReport()) end } }, preview = function() ns.Disenchant.Preview() end })
mod("crafts", "Craftable now", "profs", { status = "on", group = "extras", icon = "Interface\\Icons\\INV_Misc_Gear_01", api = "Crafts", onLogin = true,
  actions = { { "Open Gather", function() ns.Crafts.OpenPlan() end }, { "Crafts check", function() ns.TestWin.Copy(ns.Crafts.Report()) end }, { "Gather check", function() ns.TestWin.Copy(ns.Crafts.PlanReport()) end } }, preview = function() ns.Crafts.Preview() end })
mod("profit", "Craft profit", "profs", { status = "on", group = "extras", icon = "Interface\\Icons\\INV_Misc_Coin_01", api = "Profit", onLogin = true,
  actions = { { "Profit check", function() ns.TestWin.Copy(ns.Profit.Report()) end } }, preview = function() ns.Profit.Preview() end })
mod("rarecard", "Rare card", "items", { status = "on", group = "extras", icon = "Interface\\Icons\\INV_Misc_Head_Dragon_01", api = "RareCard", onLogin = function() local S = ns.Settings; return S and S.Get("rarecard", "on") ~= false end,
  actions = { { "Rare card check", function() ns.TestWin.Copy(ns.RareCard.Report()) end } }, preview = function() ns.RareCard.Preview() end })
mod("ahadvisor", "Auction advisor", "items", { status = "on", group = "extras", icon = "Interface\\Icons\\INV_Misc_Coin_17", api = "AHAdvisor", onLogin = false, events = { "MAIL_INBOX_UPDATE" },
  actions = { { "Sold", function() ns.TestWin.Copy(ns.AHAdvisor.SoldText()) end }, { "Advisor check", function() ns.TestWin.Copy(ns.AHAdvisor.Report()) end } }, preview = function() ns.AHAdvisor.Preview() end })
mod("bestfor", "Supplies", "items", { status = "on", group = "extras", icon = "Interface\\Icons\\INV_Misc_Bag_08", api = "BestFor", onLogin = true, tips = { "item" },
  actions = { { "Open Supplies", function() ns.BestFor.Open() end }, { "Supplies check", function() ns.TestWin.Copy(ns.BestFor.Report()) end } }, preview = function() ns.BestFor.Preview() end })
mod("track", "Track materials", "items", { status = "on", group = "extras", icon = "Interface\\Icons\\INV_Misc_Spyglass_02", api = "Track", onLogin = true, tips = { "unit" },
  actions = { { "Open tracked materials", function() ns.Track.Open() end }, { "Track check", function() ns.TestWin.Copy(ns.Track.Report()) end } }, preview = function() ns.Track.Preview() end })
mod("tracking", "Tracking", "profs", { status = "on", group = "extras", icon = "Interface\\Icons\\Spell_Nature_Earthquake", api = "Tracking", onLogin = true,
  actions = { { "Tracking check", function() ns.TestWin.Copy(ns.Tracking.Report()) end } } })
mod("rolltrack", "Roll tracker", "party", { status = "on", group = "extras", icon = "Interface\\Buttons\\UI-GroupLoot-Dice-Up", api = "RollTrack", onLogin = true,
  detect = { "RollTracker", "Rollie", "RollFor", "RollTrackerClassic", "RCLootCouncil" },
  actions = { { "Show an example", function() ns.RollTrack.Example() end }, { "Roll check", function() ns.TestWin.Copy(ns.RollTrack.Report()) end } }, preview = function() ns.RollTrack.Preview() end })
mod("dropup", "Drops that would upgrade you", "items", { status = "on", group = "more", icon = "Interface\\Icons\\INV_Boots_05", api = "DropUp",
  actions = { { "Open the list", function() ns.DropUp.Open() end }, { "Drops check", function() ns.TestWin.Copy(ns.DropUp.Report()) end } }, preview = function() ns.DropUp.Preview() end })
mod("sleepbag", "Sleeping bag", "world", { status = "on", group = "helpers", icon = "Interface\\Icons\\INV_Misc_Bag_10", api = "SleepBag", onLogin = function() local S = ns.Settings; return S and S.Get("sleepbag", "on") ~= false end,
  actions = { { "Show a sample", function() ns.SleepBag.Sample() end }, { "Sleeping bag check", function() ns.TestWin.Copy(ns.SleepBag.Report()) end } }, preview = function() ns.SleepBag.Preview() end })
mod("gatherturn", "Gather turn", "tools", { status = "on", group = "helpers", icon = "Interface\\Icons\\Trade_Herbalism", api = "GatherTurn", onLogin = function() local S = ns.Settings; return S and S.Get("gatherturn", "card") ~= false end,
  actions = { { "Who gathers", function() ns.GatherTurn.Who() end }, { "Show a sample", function() ns.GatherTurn.Sample() end }, { "Gather turn check", function() ns.TestWin.Copy(ns.GatherTurn.Report()) end } }, preview = function() ns.GatherTurn.Preview() end })
mod("manacoach", "Mana coach", "tools", { status = "on", group = "helpers", icon = "Interface\\Icons\\INV_Drink_18", api = "ManaCoach", onLogin = function() local S = ns.Settings; return S and S.Get("manacoach", "card") ~= false end,
  actions = { { "Show a sample", function() ns.ManaCoach.Sample() end }, { "Mana coach check", function() ns.TestWin.Copy(ns.ManaCoach.Report()) end } }, preview = function() ns.ManaCoach.Preview() end })
mod("druid", "Druid", "combat", { status = "on", group = "helpers", icon = "Interface\\Icons\\Ability_Druid_CatForm", api = "Druid", onLogin = true, detect = { "DruidSuite", "CompactDruidBar" },
  relevant = function() local _, c = ns.Api.Safe(_G.UnitClass, "player"); return c == "DRUID" end,
  actions = { { "Show a sample", function() ns.Druid.Sample() end }, { "Reset place", function() ns.Druid.ResetPlace() end }, { "Druid check", function() ns.TestWin.Copy(ns.Druid.Report()) end } }, preview = function() ns.Druid.Preview() end })
mod("reagents", "Reagents", "tools", { status = "on", group = "helpers", icon = "Interface\\Icons\\INV_Jewelry_Talisman_06", api = "Reagents", onLogin = function() local S = ns.Settings; return S and S.Get("reagents", "card") ~= false end,
  actions = { { "Show a sample", function() ns.Reagents.Sample() end }, { "Reagents check", function() ns.TestWin.Copy(ns.Reagents.Report()) end } }, preview = function() ns.Reagents.Preview() end })
mod("eatbar", "Eat bar", "tools", { status = "on", group = "helpers", icon = "Interface\\Icons\\INV_Misc_Food_15", api = "EatBar", onLogin = function() local S = ns.Settings; return S and (S.Get("eatbar", "card") ~= false or S.Get("eatbar", "bar") ~= false) end,
  actions = { { "Show a sample", function() ns.EatBar.Sample() end }, { "Eat bar check", function() ns.TestWin.Copy(ns.EatBar.Report()) end } }, preview = function() ns.EatBar.Preview() end })
mod("mailmove", "Mail usual", "tools", { status = "on", group = "helpers", icon = "Interface\\Icons\\INV_Letter_15", detect = { "Postal" }, api = "MailMove",
  actions = { { "Show the window", function() ns.MailMove.Show() end }, { "Mail usual check", function() ns.TestWin.Copy(ns.MailMove.Report()) end } }, preview = function() ns.MailMove.Preview() end,
  events = { "MAIL_SHOW", "MAIL_CLOSED" } })
mod("smartalerts", "Smart alerts", "world", { status = "on", group = "helpers", icon = "Interface\\Icons\\Ability_Mount_Gryphon_01", api = "SmartAlerts", onLogin = function() local S = ns.Settings; return S and (S.Get("smartalerts", "flight") ~= false or S.Get("smartalerts", "rare") ~= false) end,
  actions = { { "Show a sample", function() ns.SmartAlerts.Sample() end }, { "Smart alerts check", function() ns.TestWin.Copy(ns.SmartAlerts.Report()) end } }, preview = function() ns.SmartAlerts.Preview() end })
mod("revive", "Revive", "world", { status = "on", group = "helpers", icon = "Interface\\Icons\\Spell_Holy_Resurrection", api = "Revive", onLogin = true, detect = { "SmartRes2", "CTRA" },
  actions = { { "Show a sample", function() ns.Revive.Sample() end }, { "Reset place", function() ns.Revive.ResetPlace() end }, { "Revive check", function() ns.TestWin.Copy(ns.Revive.Report()) end } }, preview = function() ns.Revive.Preview() end })
mod("partybuffs", "Party buffs", "world", { status = "on", group = "helpers", icon = "Interface\\Icons\\Spell_Holy_PrayerOfFortitude", api = "PartyBuffs", onLogin = function() local S = ns.Settings; return S and S.Get("partybuffs", "on") ~= false end,
  actions = { { "Show a sample", function() ns.PartyBuffs.Sample() end }, { "Buff place", function() ns.PartyBuffs.Quick.ResetPlace() end }, { "Party buffs check", function() ns.TestWin.Copy(ns.PartyBuffs.Report()) end } }, preview = function() ns.PartyBuffs.Preview() end })
mod("toasts", "Messages", "world", { status = "on", group = "helpers", icon = "Interface\\Icons\\INV_Misc_Note_01", api = "Toasts", onLogin = function() local S = ns.Settings; return S and S.Get("toasts", "on") ~= false end,
  actions = { { "Show a sample", function() ns.Toasts.Sample() end }, { "Messages check", function() ns.TestWin.Copy(ns.Toasts.Report()) end } }, preview = function() ns.Toasts.Preview() end })
mod("castwatch", "Cast tracker", "party", { status = "on", group = "helpers", icon = "Interface\\Icons\\Spell_Shadow_ShadowBolt", api = "CastWatch", onLogin = function() local S = ns.Settings; return S and S.Get("castwatch", "on") ~= false end,
  actions = { { "Show a sample", function() ns.CastWatch.Sample() end }, { "Open the tracker", function() ns.CastWatch.Show(true) end }, { "Cast tracker check", function() ns.TestWin.Copy(ns.CastWatch.Status()) end } }, preview = function() ns.CastWatch.Preview() end })
mod("dothint", "DoTs", "combat", { status = "on", group = "helpers", icon = "Interface\\Icons\\Spell_Shadow_AbominationExplosion", api = "DotHint",
  relevant = function() local _, c = ns.Api.Safe(_G.UnitClass, "player"); return c ~= nil and c ~= "PALADIN" end,
  onLogin = function() local S = ns.Settings; return S and (S.Get("dothint", "on") == true or S.Get("dothint", "dies") ~= false) end,
  actions = { { "Show a sample", function() ns.DotHint.Sample() end }, { "Dot next check", function() ns.TestWin.Copy(ns.DotHint.Status()) end } }, preview = function() ns.DotHint.Preview() end })
mod("history", "History", "tools", { status = "on", group = "helpers", icon = "Interface\\Icons\\INV_Misc_Book_09", api = "History", onLogin = true,
  actions = { { "Open History", function() ns.History.Open() end }, { "History check", function() ns.TestWin.Copy(ns.History.Status()) end } }, preview = function() ns.History.Open() end })
mod("gamemenu", "Esc menu button", "tools", { status = "on", group = "helpers", icon = "Interface\\Icons\\INV_Misc_Gear_01", api = "GameMenu", onLogin = true,
  actions = { { "Esc menu check", function() ns.TestWin.Copy(ns.GameMenu.Status()) end } }, preview = function() ns.GameMenu.Preview() end })
mod("itemtip", "Item tips", "tools", { status = "on", group = "items", tips = { "item", "spell" }, icon = "Interface\\Icons\\INV_Misc_Note_05", detect = { "PrettyTooltip" }, api = "ItemTip",
  actions = { { "Item tips check", function() ns.TestWin.Copy(ns.ItemTip.Report()) end } }, preview = function() ns.ItemTip.Preview() end })
mod("mood", "Mood", "tools", { status = "on", group = "helpers", icon = "Interface\\Icons\\Spell_Nature_Sentinal", detect = { "PanoramaForever", "ForeverBright", "NightLight" }, api = "Mood", onLogin = function()
  local G = ns.Settings and ns.Settings.Get; local d = AzerothMentor5DB and AzerothMentor5DB.m and AzerothMentor5DB.m.mood; if not G then return false end
  if d and d.up then return true end
  for _, k in ipairs({ "world", "inside" }) do local v = G("mood", k); if v ~= nil and v ~= "none" then return true end end
  for _, k in ipairs({ "edges", "brightNight", "brightIn" }) do if (tonumber(G("mood", k)) or 1) > 0 then return true end end      -- not loaded yet reads as nothing: they start on
  return false end,
  actions = { { "Mood check", function() ns.TestWin.Copy(ns.Mood.Report()) end } }, preview = function() ns.Mood.Preview() end })
mod("sparkle", "Beacon", "profs", { status = "on", group = "helpers", icon = "Interface\\Icons\\INV_Enchant_ShardGlimmeringLarge", detect = { "NodeSight", "ForeverLootSparkles" }, api = "Sparkle", onLogin = function() local d = AzerothMentor5DB and AzerothMentor5DB.m and AzerothMentor5DB.m.sparkle; return (ns.Settings and ns.Settings.Get("sparkle", "on") ~= false) or (d and d.saved ~= nil) or false end,
  actions = { { "Beacon check", function() ns.TestWin.Copy(ns.Sparkle.Report()) end } }, preview = function() ns.Sparkle.Preview() end })
mod("frames", "Frames", "tools", { status = "on", group = "helpers", icon = "Interface\\Icons\\INV_Misc_Spyglass_01", detect = { "MoveAny", "BlizzMove" }, api = "Frames", onLogin = true,
  actions = { { "Unlock", function() ns.Frames.Unlock() end }, { "Reset frames", function() ns.Frames.ResetAll() end }, { "Frames check", function() ns.TestWin.Copy(ns.Frames.Report()) end } }, preview = function() ns.Frames.Preview() end })
mod("macroranks", "Macro ranks", "tools", { status = "on", group = "helpers", icon = "Interface\\Icons\\INV_Misc_Note_01", api = "MacroRanks", onLogin = true,
  actions = { { "Check macros now", function() ns.MacroRanks.Update(true) end }, { "Fix bars now", function() ns.MacroRanks.Bars(true, true) end }, { "Macro ranks check", function() ns.TestWin.Copy(ns.MacroRanks.Status()) end } }, preview = function() ns.MacroRanks.Preview() end })
mod("setup", "Setup guide", "learn", { status = "on", group = "tools", icon = "Interface\\Icons\\INV_Misc_Book_09", api = "Setup",
  actions = { { "Open setup", function() ns.Setup.Open() end }, { "Setup check", function() ns.TestWin.Copy(ns.Setup.Report()) end } }, preview = function() ns.Setup.Preview() end })
mod("tour", "Tour", "learn", { status = "on", group = "tools", icon = "Interface\\Icons\\INV_Misc_Spyglass_02", api = "Tour",
  actions = { { "Start the tour", function() ns.Tour.Start() end }, { "Tour check", function() ns.TestWin.Copy(ns.Tour.Report()) end } }, preview = function() ns.Tour.Preview() end })
mod("gems", "Did you know?", "learn", { status = "on", group = "extras", icon = "Interface\\Icons\\INV_Misc_Gem_Variety_01", api = "Gems", onLogin = true,
  actions = { { "Show one now", function() ns.Gems.OfferNow() end }, { "Lessons list", function() ns.Load("extras"); ns.Lessons.Open() end }, { "Did you know check", function() ns.TestWin.Copy(ns.Gems.Report()) end } }, preview = function() ns.Gems.Preview() end })
mod("showcase", "Feature showcase", "learn", { status = "on", group = "extras", icon = "Interface\\Icons\\INV_Misc_Gem_Variety_01", api = "Showcase", onLogin = true,
  actions = { { "Open the showcase", function() ns.Showcase.Open() end }, { "Showcase check", function() ns.TestWin.Copy(ns.Showcase.Report()) end } }, preview = function() ns.Showcase.Open() end })
mod("guides", "Learn guides", "learn", { status = "on", group = "extras", icon = "Interface\\Icons\\INV_Misc_Book_09", api = "Guides",
  actions = { { "Open the guides", function() ns.Load("extras"); ns.Guides.Open() end }, { "Guides check", function() ns.TestWin.Copy(ns.Guides.Report()) end } }, preview = function() ns.Guides.Preview() end })
mod("glossary", "Glossary", "learn", { status = "on", group = "extras", icon = "Interface\\Icons\\INV_Misc_Book_11", api = "Gloss",
  actions = { { "Open the Glossary", function() ns.Load("extras"); ns.Gloss.Open() end }, { "Glossary check", function() ns.TestWin.Copy(ns.Gloss.Report()) end } }, preview = function() ns.Gloss.Preview() end })
mod("autoask", "Things Mentor does by itself", "tools", { status = "on", group = "extras", icon = "Interface\\Icons\\INV_Misc_Gear_01", api = "AutoAsk", onLogin = true,
  actions = { { "Open the list", function() ns.AutoAsk.Open() end }, { "Automatic actions check", function() ns.TestWin.Copy(ns.AutoAsk.Report()) end } }, preview = function() ns.AutoAsk.Preview() end })
mod("old46", "Old 4.6 notice", "me", { status = "on", hidden = true, group = "helpers", icon = "Interface\\Icons\\INV_Misc_Book_09", api = "Old46",
  onLogin = function()      -- 4.6's own code is running: its /mn command exists (the stub has none), or the AzerothMentor folder is loaded and is not the stub. Works with or without C_AddOns.
    if rawget(_G, "SLASH_MENTORNEXT1") then return true end
    if not ns.Api.AddonLoaded("AzerothMentor") then return false end
    local f = (_G.C_AddOns and _G.C_AddOns.GetAddOnMetadata) or _G.GetAddOnMetadata
    local ok, v = pcall(f or function() end, "AzerothMentor", "Version")
    return not (ok and v == "4.6-stub")
  end,
  actions = { { "Show the card", function() ns.Old46.Card(true) end } } })
mod("remind", "Reminders", "tools", { status = "on", group = "helpers", icon = "Interface\\Icons\\INV_Misc_PocketWatch_01", api = "Remind",
  onLogin = function() local d = AzerothMentor5DB and AzerothMentor5DB.remind; return d ~= nil and #d > 0 end,
  actions = { { "Open Reminders", function() ns.Remind.Open() end }, { "Reminders check", function() ns.TestWin.Copy(ns.Remind.Report()) end } } })
mod("smallhelp", "Small helpers", "qol", { status = "on", group = "extras", icon = "Interface\\Icons\\INV_Misc_Spyglass_03", api = "SmallHelp", onLogin = true,
  actions = { { "Small helpers check", function() ns.TestWin.Copy(ns.SmallHelp.Report()) end } }, preview = function() ns.SmallHelp.Preview() end })
mod("custom", "My reminders", "me", { status = "on", group = "more", icon = "Interface\\Icons\\INV_Misc_PocketWatch_01", api = "Custom",
  actions = { { "Open My reminders", function() ns.Custom.Open() end }, { "My reminders check", function() ns.TestWin.Copy(ns.Custom.Report()) end } }, preview = function() ns.Custom.Preview() end })
mod("collector", "Data and stats", "tools", { status = "on", devOnly = true, group = "tools", icon = "Interface\\Icons\\INV_Misc_Note_01", api = "Collector",
  onLogin = function() return ns.FeatureOn("collector") end,
  actions = { { "Collector report", function() ns.TestWin.Copy(ns.Collector.Report()) end } }, preview = function() ns.Collector.Preview() end })
mod("reports", "Bug reports", "tools", { status = "on", devOnly = true, group = "tools", onLogin = function() local d = AzerothMentor5DB; return d and d.m and d.m.reports and d.m.reports.icon == true end, icon = "Interface\\Icons\\INV_Misc_Note_06", api = "Reports",
  actions = { { "Report with screenshot", function() ns.Reports.Snip() end }, { "Saved reports", function() ns.Reports.Open() end } }, preview = function() ns.Reports.Preview() end })
mod("gfx", "Graphics monitor", "tools", { status = "on", devOnly = true, group = "tools", icon = "Interface\\Icons\\INV_Misc_Gear_01", api = "Gfx",
  onLogin = function() local d = AzerothMentor5DB and AzerothMentor5DB.m and AzerothMentor5DB.m.gfx; return d and d.pending ~= nil end,
  actions = { { "Open the graphics monitor", function() ns.Gfx.Open() end }, { "Graphics report", function() ns.TestWin.Copy(ns.Gfx.Report()) end } }, preview = function() ns.Gfx.Preview() end })
mod("launcher", "Launcher ring", "tools", { status = "on", group = "more", icon = "Interface\\Icons\\INV_Misc_Map_01", api = "Launcher",
  actions = { { "Show the ring", function() ns.Launcher.Open() end }, { "Launcher check", function() ns.TestWin.Copy(ns.Launcher.Report()) end } }, preview = function() ns.Launcher.Preview() end })
mod("profiles", "Profiles", "tools", { status = "on", group = "more", icon = "Interface\\Icons\\INV_Misc_Book_09", api = "Profiles",
  actions = { { "Open Profiles", function() ns.Profiles.Open() end }, { "Profiles check", function() ns.TestWin.Copy(ns.Profiles.Report()) end } }, preview = function() ns.Profiles.Preview() end })
mod("legacy", "Camping and Legacy", "learn", { status = "on", group = "tools", icon = "Interface\\Icons\\Spell_Fire_Fire", api = "Legacy",
  actions = { { "Open Camping and Legacy", function() ns.Legacy.Open() end }, { "Pick Legacy perks", function() ns.Legacy.Open("pick") end }, { "Camping guide", function() ns.Legacy.Open("start") end }, { "Campfire tutorial", function() ns.Legacy.Open("fire") end }, { "Camping and Legacy check", function() ns.TestWin.Copy(ns.Legacy.Report()) end } }, preview = function() ns.Legacy.Preview() end })
mod("account", "Account items", "items", { status = "on", group = "extras", icon = "Interface\\Icons\\INV_Misc_Bag_10_Blue", api = "Inv", onLogin = true, tips = { "item" },
  actions = { { "Open Account items", function() ns.Inv.Open() end }, { "Mail check", function() ns.TestWin.Copy(ns.MailAlts.Report()) end }, { "Mail alert", function() ns.MailAlts.Alert(true) end }, { "Account items check", function() ns.TestWin.Copy(ns.Inv.Report()) end } }, preview = function() ns.Inv.Preview() end })
mod("wanted", "Wanted", "items", { status = "on", group = "extras", icon = "Interface\\Icons\\INV_Letter_15", api = "Wanted", onLogin = true, tips = { "item" },
  actions = { { "Open Wanted", function() ns.Wanted.Open() end }, { "Show the card", function() ns.Wanted.Card(true) end }, { "Wanted check", function() ns.TestWin.Copy(ns.Wanted.Report()) end } }, preview = function() ns.Wanted.Preview() end })
mod("altview", "Alts overview", "me", { status = "on", group = "extras", icon = "Interface\\Icons\\Achievement_GuildPerk_EverybodysFriend", api = "AltsView", onLogin = true,
  actions = { { "Alts overview check", function() ns.TestWin.Copy(ns.AltsView.Report()) end } }, preview = function() ns.AltsView.Preview() end })
mod("thanks", "Thanks", "learn", { status = "on", group = "extras", icon = "Interface\\Icons\\INV_ValentinesCandy", api = "Thanks",
  actions = { { "Open Thanks", function() ns.Load("extras"); ns.Thanks.Open() end }, { "Thanks list", function() ns.TestWin.Copy(ns.Thanks.Report()) end } }, preview = function() ns.Thanks.Preview() end })
mod("sellwhere", "Sell where", "gear", { status = "on", group = "extras", tips = { "item" }, icon = "Interface\\Icons\\INV_Misc_Coin_02", api = "SellWhere",
  actions = { { "Sell where check", function() ns.TestWin.Copy(ns.SellWhere.Report()) end } }, preview = function() ns.SellWhere.Preview() end })
mod("profplan", "Planner", "profs", { status = "on", group = "profs", icon = "Interface\\Icons\\INV_Misc_Note_01", api = "ProfPlan",
  actions = { { "Open Planner", function() ns.ProfPlan.Open() end }, { "Planner check", function() ns.TestWin.Copy(ns.ProfPlan.Report()) end }, { "Legacy check", function() ns.TestWin.Copy(ns.ProfLegacy.Report()) end }, { "Route check", function() ns.Professions.Have(); ns.TestWin.Copy(ns.ProfRoute.Report()) end } }, preview = function() ns.ProfPlan.Preview() end })
mod("levelup", "Level up", "me", { status = "on", group = "helpers", icon = "Interface\\Icons\\Spell_Holy_SurgeOfLight", events = { "PLAYER_LEVEL_UP" }, api = "LevelUp",
  actions = { { "Show the card", function() ns.LevelUp.Show(true) end }, { "Level up check", function() ns.TestWin.Copy(ns.LevelUp.Report()) end } }, preview = function() ns.LevelUp.Preview() end })
ns.Mark("Core/Modules")

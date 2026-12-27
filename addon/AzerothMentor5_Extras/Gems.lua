-- Did you know? (ported from the 4.6 Gems): a short list of useful things people often never find. One dock card, at most one new one a day, only for modules that are on and apply to
-- your character and level. "Show me" opens the feature; "Not now" hides that one for 14 days. Nothing runs after the card is shown; the check happens once, a while after login.
-- Differs from 4.6: it is a dock card (5.0 has no Home page of cards), and the list is the 5.0 features.
local ns = AzerothMentor5NS
local G = {}
ns.Gems = G
local S, A, M = ns.Settings, ns.Api, ns.Modules
local I = "Interface\\Icons\\"
local HIDE_DAYS = 14
local function lvl() local P = ns.State and ns.State.Player and ns.State.Player() or {}; return tonumber(P.level) or 1 end
local function open(mod, fn) return function() if M.Load(mod) then local api = ns[M.Get(mod).api or ""]; if api and api[fn or "Open"] then api[fn or "Open"]() else ns.Shell.OpenModule(mod) end else ns.Shell.OpenModule(mod) end end end
local function altCount() local n = 0; for _ in pairs(AzerothMentor5DB.alts or {}) do n = n + 1 end return n end
local function fishing() local p = ns.State.Professions(); return p and p.Fishing ~= nil end
-- id, module that must be on, title, text, icon, ok(), show()
G.LIST = {
  { id = "bestfor", mod = "bestfor", title = "What is worth carrying?", text = "Supplies lists the best food, drink, potions, bandages and ammo for your level, and the biggest bags worth getting.", icon = I .. "INV_Potion_62", button = "Open Best for you", show = open("bestfor") },
  { id = "boosts", mod = "boosts", title = "Mentor can remind you to use your boosts", text = "If you carry food, elixirs, flasks or scrolls, a card tells you when one would help.", icon = I .. "INV_Potion_32", button = "Open the options", show = function() ns.Shell.OpenModule("boosts") end },
  { id = "dropup", mod = "dropup", title = "Drops that would upgrade you", text = "Which dungeon boss drops something that beats what you wear, and where.", icon = I .. "INV_Misc_Bone_HumanSkull_01", button = "Open the drops window", show = open("dropup"), ok = function() return lvl() >= 10 end },
  { id = "journal", mod = "journal", title = "Dungeon journal", text = "Every dungeon with its bosses and what they can drop. It opens on the dungeon you are standing in.", icon = I .. "INV_Misc_Book_06", button = "Open the journal", show = open("journal"), ok = function() return lvl() >= 12 end },
  { id = "improve", mod = "improve", title = "How well did you fight?", text = "After a fight Improve scores your use of big buttons, damage over time and buffs, and says what to do better.", icon = I .. "Spell_Holy_BlessingOfStrength", button = "Open Improve", show = open("improve") },
  { id = "coach", mod = "coach", title = "Coach", text = "What to press in order, which big buttons are ready, how your resource works, and who to hit first.", icon = I .. "Ability_Hunter_MarkedForDeath", button = "Open Coach", show = open("coach") },
  { id = "stats", mod = "stats", title = "Your fight statistics", text = "Records, streaks, damage per ability and the creatures that beat you, plus this session's experience and gold per hour.", icon = I .. "INV_Misc_Book_09", button = "Open statistics", show = open("stats"), ok = function() return lvl() >= 5 end },
  { id = "prices", mod = "prices", title = "Mentor can scan the Auction House", text = "With no price addon installed, a scan button on the Auction House window records every price and keeps the last 8 scans.", icon = I .. "INV_Misc_Coin_01", button = "Open the options", show = function() ns.Shell.OpenModule("prices") end, ok = function() return not ns.Prices or not ns.Prices.HasOther() end },
  { id = "track", mod = "track", title = "Track a material", text = "Pick an item up and Track it: the creatures that drop it get a line with the drop chance on their tooltip.", icon = I .. "INV_Misc_Spyglass_02", button = "Open tracked materials", show = open("track") },
  { id = "account", mod = "bestfor", title = "Your other characters", text = "Mentor remembers your other characters' gear and bags, so a tooltip can say which of them could use an item.", icon = I .. "INV_Misc_Bag_08", button = "Open Best for you", show = open("bestfor"), ok = function() return altCount() >= 2 end },
  { id = "fishing", mod = "fishing", title = "Fishing in one button", text = "Mentor shows where to fish for your skill and sets a one-key cast while your pole is equipped.", icon = I .. "Trade_Fishing", button = "Open Fishing", show = function() ns.Shell.OpenModule("fishing") end, ok = fishing },
  { id = "places", mod = "places", title = "An arrow to where you need to go", text = "Pick a place (a trainer, a flight master, an inn) and Mentor points an arrow at it.", icon = I .. "INV_Misc_Map_01", button = "Open Places", show = function() ns.Places.Window(true) end },
}
local function today() return math.floor((_G.time and _G.time() or 0) / 86400) end
local function st()
  AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local h = AzerothMentor5DB.m.gems
  if type(h) ~= "table" then h = {}; AzerothMentor5DB.m.gems = h end
  h.hide = type(h.hide) == "table" and h.hide or {}; h.seen = type(h.seen) == "table" and h.seen or {}
  return h
end
local function usable(g, h)
  if (h.hide[g.id] or 0) > today() or not M.IsOn(g.mod) then return false end
  if g.ok then local ok, r = pcall(g.ok); if not (ok and r) then return false end end
  return true
end
-- the gem to offer today (at most one new one a day), or nil
function G.Pick()
  local h = st(); if not S.Get("gems", "on") then return nil end
  local t = today()
  if h.day == t then return nil end
  for _, g in ipairs(G.LIST) do if not h.seen[g.id] and usable(g, h) then h.seen[g.id] = t; h.day = t; return g end end
  local any; for _, g in ipairs(G.LIST) do if h.seen[g.id] then any = true end end
  if any then h.seen = {} end   -- seen them all: start over tomorrow
  return nil
end
function G.NotNow(g) st().hide[g.id] = today() + HIDE_DAYS; ns.Dock.Hide("gem") end
-- the tip card reads like the feature tile: its short name, a one-word label; the sentence about it is in the tooltip
local TILE = { bestfor = { "Supplies", "Items" }, boosts = { "Boosts", "Buffs" }, dropup = { "Upgrade drops", "Drops" }, journal = { "Dungeon journal", "Dungeons" }, improve = { "Improve", "Review" }, coach = { "Coach", "Advice" },
  stats = { "Statistics", "Numbers" }, prices = { "Auction scan", "Prices" }, track = { "Track materials", "Drops" }, account = { "Account items", "Alts" }, fishing = { "Fishing", "Log" }, places = { "Places", "Find" } }
function G.Offer(force)
  if not M.IsOn("gems") or A.InCombat() then return end
  local g
  if force then local h = st(); for _, x in ipairs(G.LIST) do if usable(x, h) then g = x; break end end else g = G.Pick() end
  if not g then if force and ns.Say then ns.Say("Nothing new to show right now.") end return end
  ns.Dock.Show("gem", { force = force, title = "Tip", icon = g.icon, w = 320, rows = { { type = "line", text = (TILE[g.id] or {})[1] or g.title }, { type = "line", text = (TILE[g.id] or {})[2] or "Feature" } },
    tip = g.title .. ". " .. g.text .. " Right-click to snooze it.", buttons = { { "Open", function() local ok = pcall(g.show); if not ok and ns.Say then ns.Say("That is not available here.") end ns.Dock.Hide("gem") end }, { "Later", function() G.NotNow(g) end } } })
end
function G.OfferNow() G.Offer(true) end
function G.Report() local h = st(); local seen = 0; for _ in pairs(h.seen) do seen = seen + 1 end local ok = 0; for _, g in ipairs(G.LIST) do if usable(g, h) then ok = ok + 1 end end
  return ("Did you know | module %s | %d tips, %d would apply now, %d shown so far | last offered day %s (today %s)"):format(M.StatusText("gems"), #G.LIST, ok, seen, tostring(h.day), tostring(today())) .. (ns.Lessons and ("\n" .. ns.Lessons.Report()) or "") end
function G.Preview() ns.Preview.Show("gems", "Did you know preview", function(p) p:Box(0, 0, 300, 60, .09, .09, .12, .96); p:Text(8, 6, "Tip", 1, .82, .3); p:Text(8, 26, "Supplies", .9, .9, .9); p:Text(8, 42, "Items", .6, .6, .65) end) end
S.Define("gems", { { key = "on", default = true, kind = "check", label = "Show a \"Did you know?\" card now and then", tip = "A few useful features Mentor can show you, one new one a day at most. Not now hides one for 14 days." },
  { key = "lessons", default = "sometimes", kind = "choice", label = "Lessons", tip = "How often lessons pop up. Short lessons when something first comes up (a quest, full bags, low durability, a dungeon). Often, Sometimes, Rarely, or Off.", choices = { { "often", "Often" }, { "sometimes", "Sometimes" }, { "rarely", "Rarely" }, { "off", "Off" } }, tab = "Lessons" },
  { key = "h_talents", default = true, kind = "check", label = "Step: talents", tip = "Home steps: talent points to spend. A line in Home > Next steps when you have unspent talent points.", tab = "Home steps" },
  { key = "h_quest", default = true, kind = "check", label = "Step: quest", tip = "Home steps: a class quest near your level. A line in Home > Next steps for the class quest (a pet, a mount, a stance) that is due around your level.", tab = "Home steps" },
  { key = "h_zone", default = true, kind = "check", label = "Step: zone", tip = "Home steps: the zone to quest in. A line in Home > Next steps with the zone you are in, or a zone that suits your level (Classic data; Forever may differ).", tab = "Home steps" },
  { key = "h_dungeon", default = true, kind = "check", label = "Step: dungeon", tip = "Home steps: a dungeon you can run. A line in Home > Next steps with a dungeon whose level range includes you (Classic levels; Forever may differ).", tab = "Home steps" } })
ns.Ev.Login("gems", function() ns.Sched.After(45, function() pcall(G.Offer) end) end)
ns.Mark("Extras/Gems")

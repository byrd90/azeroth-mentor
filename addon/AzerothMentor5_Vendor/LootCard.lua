-- LootCard: a card with what you looted last (items and gold) and where it came from. Reads your own loot lines in chat; nothing is sent anywhere.
local ns = AzerothMentor5NS
local L = {}
ns.LootCard = L
local S, A = ns.Settings, ns.Api
local KEEP = 40
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.lootData or {}; AzerothMentor5DB.m.lootData = d; d.log = d.log or {}; d.copper = d.copper or 0; return d end
local function pat(g, fallback)
  g = type(g) == "string" and g or fallback
  g = g:gsub("([%^%$%(%)%.%[%]%*%+%-%?])", "%%%1"):gsub("%%s", "(.+)"):gsub("%%d", "(%%d+)")
  return "^" .. g
end
local P
local function patterns()
  if P then return P end
  P = { { pat(_G.LOOT_ITEM_SELF_MULTIPLE, "You receive loot: %sx%d."), true }, { pat(_G.LOOT_ITEM_SELF, "You receive loot: %s."), false },
    { pat(_G.LOOT_ITEM_PUSHED_SELF_MULTIPLE, "You receive item: %sx%d."), true }, { pat(_G.LOOT_ITEM_PUSHED_SELF, "You receive item: %s."), false } }
  return P
end
function L.Parse(msg)
  if type(msg) ~= "string" then return nil end
  for _, p in ipairs(patterns()) do
    local a, b = msg:match(p[1])
    if a then return a, p[2] and tonumber(b) or 1 end
  end
end
function L.Source()
  local g = _G.GetLootSourceInfo and A.Safe(_G.GetLootSourceInfo, 1)
  if type(g) == "string" and g:find("^Item") then return "An item you opened" end
  local t = _G.UnitName and A.Safe(_G.UnitName, "target")
  return type(t) == "string" and t or "Looted"
end
local src, srcAt = nil, 0
local function now() return _G.GetTime and _G.GetTime() or 0 end
function L.Add(e)
  local d = db(); e.t = (_G.time and _G.time()) or 0
  table.insert(d.log, 1, e); while #d.log > KEEP do table.remove(d.log) end
  L.Card()
end
function L.Card(force)
  if not ns.Modules.IsOn("loot") or (not force and not S.Get("loot", "card")) then return end
  local rows = {}
  for i, e in ipairs(db().log) do
    if i > 6 then break end
    rows[#rows + 1] = { type = e.copper and "gold" or "item", text = e.copper and ("%s: %s"):format(e.from or "Gold", A.Money(e.copper, "colour")) or (function()
      local word, hex
      if ns.LootWin and ns.LootWin.Note then word, hex = ns.LootWin.Note(e.link) end
      return ("%s%s%s  |cff9a9a9a%s|r"):format(e.link or "?", (e.count or 1) > 1 and (" x" .. e.count) or "", (word and hex) and ("  |cff" .. hex .. word .. "|r") or "", e.from or "")
    end)() }
  end
  if #rows == 0 then rows[1] = { type = "none", text = "Nothing looted yet this session." } end
  ns.Dock.Show("lootcard", { nobadge = true, stack = true, title = "Loot", icon = "Interface\\Icons\\INV_Misc_Bag_07", w = 330, rows = rows,
    tip = "Your last items and gold, and where they came from.", lineTypes = { { key = "item", label = "Items" }, { key = "gold", label = "Gold" } } })
end
-- ---------- left behind: the pop-up lives in LootWin.lua ----------
function L.LeftCard(force) if ns.Modules.IsOn("loot") then ns.LootWin.Show() end end
function L.Test() ns.LootWin.Example() end
function L.OnEvent(e, msg)
  if e == "LOOT_OPENED" then src, srcAt = L.Source(), now(); if ns.Modules.IsOn("loot") then ns.LootWin.OnOpened() end return end
  if e == "CHAT_MSG_LOOT" then
    pcall(function() local hl, hw = L.HowFrom(msg); if hl and hw then local id = A.ItemFast(hl); if id then L.NoteHow(id, hw) end end end)
    local link, n = L.Parse(msg); if not link then return end
    if ns.LootWin then ns.LootWin.OnLooted(link) end
    L.Add({ link = link, count = n, from = (src and now() - srcAt <= 4) and src or "Received" })
  elseif e == "CHAT_MSG_MONEY" then
    local g = msg:match("(%d+) Gold") or 0; local s = msg:match("(%d+) Silver") or 0; local c = msg:match("(%d+) Copper") or 0
    local copper = tonumber(g) * 10000 + tonumber(s) * 100 + tonumber(c)
    if copper > 0 and ns.LootWin then ns.LootWin.OnMoney(copper, msg:find("share") ~= nil) end
    if copper > 0 then db().copper = db().copper + copper; L.Add({ copper = copper, from = (src and now() - srcAt <= 4) and src or "Gold" }) end
  end
end
-- ---------- how an item was received (Won on Need, Looted, Crafted ...): one word on the item tooltip ----------
-- Chat tells it: "You have selected Need for: [item]" then "You won: [item]"; "You receive loot" is a drop; "You receive item" is a reward, trade, mail or purchase; "You create" is a craft.
local HOW, HP
local KEEPHOW = 300
local function howPatterns()
  if HP then return HP end
  HP = { won = pat(_G.LOOT_ROLL_YOU_WON, "You won: %s"), made = pat(_G.LOOT_ITEM_CREATED_SELF, "You create: %s"),
    sel = { { pat(_G.LOOT_ROLL_NEED_SELF, "You have selected Need for: %s"), "Need" }, { pat(_G.LOOT_ROLL_GREED_SELF, "You have selected Greed for: %s"), "Greed" },
      { pat(_G.LOOT_ROLL_DISENCHANT_SELF, "You have selected Disenchant for: %s"), "Disenchant" }, { pat(_G.LOOT_ROLL_TRANSMOG_SELF, "You have selected Transmog for: %s"), "Transmog" } } }
  return HP
end
local function howStore() local d = db(); d.how = d.how or {}; return d.how end
local picked = {}      -- itemId -> Need/Greed/... while a roll is open
function L.NoteHow(id, word)
  if not id or not word then return end
  local h = howStore(); local now = (_G.time and _G.time()) or 0
  local old = h[id]
  if old and old.w:find("^Won") and (word == "Looted" or word == "Received") and now - (old.t or 0) <= 5 then return end      -- a roll win that also prints a loot line keeps its word
  h[id] = { w = word, t = now }
  local n = 0; for _ in pairs(h) do n = n + 1 end
  if n > KEEPHOW then   -- drop the oldest quarter
    local list = {}; for k, v in pairs(h) do list[#list + 1] = { k, v.t or 0 } end
    table.sort(list, function(a, b) return a[2] < b[2] end)
    for i = 1, math.floor(KEEPHOW / 4) do h[list[i][1]] = nil end
  end
end
function L.HowFrom(msg)      -- the word for one chat line (and remembers a roll choice); returns itemLink, word
  if type(msg) ~= "string" then return end
  local p = howPatterns()
  for _, s in ipairs(p.sel) do
    local link = msg:match(s[1])
    if link then local id = A.ItemFast(link); if id then picked[id] = s[2] end return end
  end
  local link = msg:match(p.won)
  if link then local id = A.ItemFast(link); local c = id and picked[id]; if id then picked[id] = nil end return link, c and ("Won on " .. c) or "Won" end
  link = msg:match(p.made); if link then return link, "Crafted" end
  for i, q in ipairs(patterns()) do
    local a = msg:match(q[1])
    if a then return a, i >= 3 and "Received" or "Looted" end      -- 1-2 are drops, 3-4 are items pushed to you (reward, trade, mail, purchase)
  end
end
function L.HowWord(id) local h = id and howStore()[id]; return h and h.w or nil end
ns.Tips.Add("item", "lootHow", function(tt, data, out)
  if S.Get("loot", "howTip") == false or not data or not data.link then return end
  local id = A.ItemFast(data.link); local w = L.HowWord(id); if not w then return end
  if S.Get("loot", "howDetect") ~= false and tt and (ns.Tips.Shows(w, tt) or ns.Tips.Shows("won on", tt)) then return end      -- another addon (Warchive ...) already says it
  ns.Tips.Line(out, w, nil, 1, .82, .3)      -- one word, once ("Received   Received" said it twice)
end, 40)
function L.Session() return db().copper end
S.Define("loot", {
  { key = "howTip", default = true, kind = "check", label = "Received line", tip = "Received line on item tooltips. On an item tooltip: how you got it (Won on Need, Won on Greed, Looted, Received or Crafted), from your own loot lines in chat. Only for items you got while Mentor was running.", tab = "Tooltips" },
  { key = "howDetect", default = true, kind = "check", label = "Detect", tip = "Skip when another addon says it. Stay quiet when the tooltip already says how you got the item (for example Warchive's Won on Need), so it is not shown twice.", tab = "Tooltips" },
  { key = "card", default = true, kind = "check", label = "Last loot card", tip = "A card with what you looted last. Right-click to snooze.", tab = "Card" },
  { key = "left", default = true, kind = "check", label = "Left behind", tip = "Left-behind loot pop-up. When you close a loot window with items still in it, a card shows what you left and why (full bags, or not picked up). Quest items first. It never loots anything for you.", tab = "Left behind" },
  { key = "items", default = true, kind = "check", label = "Mentor loot", tip = "Loot from Mentor's window. While a loot window is open, Mentor lists what is in it. Click a row to loot that item, or press Loot all. Mentor takes only what you click. It does not turn off the game's own loot window or another addon's loot window: if another addon already shows an Items card, use one of them.", tab = "Items card" },
  { key = "replace", default = false, kind = "check", label = "Replace loot", tip = "Replace the game's loot window. Hides the game's own loot window while Mentor's window is on, so only one shows. Mentor's rows do the looting (click a row, or Loot all). It takes effect at the next loot. Off: both show.", tab = "Items card" },
  { key = "note", default = true, kind = "check", label = "Notes", tip = "One-word note on each item. A short word beside each item in the window: Upgrade, Same, Worse, Later, Can't use, Quest or Junk, from Mentor's gear comparison.", tab = "Items card" },
  { key = "value", default = true, kind = "check", label = "Vendor value", tip = "Vendor value on each item. What a vendor pays for the item (the whole stack), like 2g 1c, beside the note. Nothing shows for items that cannot be sold.", tab = "Items card" },
  { key = "tipcmp", default = true, kind = "check", label = "Compare", tip = "Hover: stats and what you gain or lose. Hover an item row: its stats on one line (+20 Stamina, +10 Intellect), then what you would gain or lose if it replaced what you wear. Hold Shift for the game's full item tooltip.", tab = "Items card" },
  { key = "rolls", default = false, kind = "check", label = "Rolls", tip = "Show rolls in this window. Off by default so a roll shows only in the roll card. While on, and Mentor's roll window is rolling for items, this window opens with a Rolling now section: the item, your note, your choice, what the group chose and the winner. It stays open while a roll is on.", tab = "Rolls" },
  { key = "rollcmd", default = true, kind = "check", label = "/roll results", tip = "Show /roll results in this window. The latest /roll round (highest first) is listed here too. Which players count is set in the Roll tracker page (Only my group).", tab = "Rolls" },
  { key = "combine", default = true, kind = "check", label = "Combine", tip = "Same window as the left-behind list. On: what is in the loot window now sits above the left-behind rows in one window. Off: it opens its own small Items window.", tab = "Items card" },
  { key = "show", default = "left", kind = "choice", choices = { { "left", "Only what I left" }, { "quest", "Only quest items" }, { "last", "Just looted + left" }, { "all", "History + left" } }, label = "Show", tip = "Left-behind window shows. What the left-behind window lists: only what you left in the loot window, only quest items you left, or also the loot you just took, or your recent loot history.", tab = "Pop-up" },
  { key = "when", default = "left", kind = "choice", choices = { { "left", "When I leave something" }, { "quest", "When I leave a quest item" }, { "always", "Every time I loot" }, { "never", "Never" } }, label = "Pops up", tip = "When the window opens by itself. 'Never' keeps it for the Left behind action only.", tab = "Pop-up" },
  { key = "trip", default = true, kind = "check", label = "Latest kills", tip = "Only the latest kills. Rows from earlier kills drop off when a new fight starts after you looted. Off: they stay until they expire (5 minutes) or you change zone.", tab = "Pop-up" },
  { key = "stay", default = true, kind = "check", label = "Stay open", tip = "Stay open after looting. With the Items card on, the window does not vanish the moment the loot window closes: it keeps showing what you took until the close timer runs out. With the timer off it stays until you close it.", tab = "Pop-up" },
  { key = "zoneStay", default = false, kind = "check", label = "Until zone change", tip = "Keep until I change zone. Everything you loot collects in one growing list and the card stays open for it (no close timer) until you travel to a new zone, then it clears and closes. The Clear button empties it sooner. Off: the card follows the close timer below.", tab = "Pop-up" },
  { key = "close", default = true, kind = "check", label = "Close by itself", tip = "Close the window after the time below. The timer restarts when something new is left behind and waits while the mouse is over the window. Off: it stays until you close it.", tab = "Pop-up" },
  { key = "closeSecs", default = 10, kind = "slider", min = 1, max = 120, step = 1, label = "Close after", tip = "Close after (seconds). How long the window stays open before it closes by itself.", tab = "Pop-up" },
  { key = "blink", default = true, kind = "check", label = "Quest blink", tip = "Blink for a quest item. The loot card blinks with an orange frame while a quest item is left behind, so you do not miss it.", tab = "Pop-up", preview = true },
  { key = "keepQuest", default = true, kind = "check", label = "Keep quests", tip = "Never close with a quest item listed. A left-behind quest item keeps the pop-up open even when it closes by itself.", tab = "Pop-up" },
})
ns.Mark("Vendor/LootCard")

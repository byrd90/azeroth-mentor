-- Things Mentor can do by itself (ported from the 4.6 AutoAsk): the automatic actions, explained in plain words, with an On/Off for each. A small card offers the list once (a while
-- after login); the same list opens from the module's actions. Nothing here changes a value unless you press a switch.
-- Differs from 4.6: the list is the 5.0 automatic actions. Not in it yet: fixing rotation rules that cannot work and swapping spell ranks on your bars (5.0 does not have those).
local ns = AzerothMentor5NS
local AA = {}
ns.AutoAsk = AA
local S, A, M, W = ns.Settings, ns.Api, ns.Modules, ns.Window
-- title, what it does, module (must be on), get(), set(on)
local function chk(mod, key, title, what) return { id = mod .. "." .. key, mod = mod, title = title, what = what, get = function() return S.Get(mod, key) == true end, set = function(on) S.Set(mod, key, on) end } end
-- Other addons that do the same job (ported from the 4.6 Detect: where an addon's own settings can be read, a job it has switched OFF is not counted)
-- DOING = the addon does it now; CAN = the addon is installed but its own switch for this is off (or cannot be read)
local function loaded(n) return A.AddonLoaded(n) == true end
local function ellesmere(key, offIfFalse)
  if not loaded("EllesmereUIQoL") then return nil end
  local db = _G.EllesmereUIDB
  if type(db) ~= "table" then return true end
  if offIfFalse then return db[key] ~= false end
  return db[key] and true or false
end
local POLE_DEFAULT = { sellJunk = true, autoRepair = true, fastLoot = true, skipGossip = true }
local function polestar(key)
  if not loaded("Polestar") then return nil end
  local db = _G.PolestarDB
  local q = type(db) == "table" and type(db.settings) == "table" and db.settings.qol
  local v = type(q) == "table" and q[key] or nil
  if v ~= nil then return v and true or false end
  local d = POLE_DEFAULT[key] or false
  if d and loaded("EllesmereUIQoL") and key ~= "skipGossip" then d = false end
  return d
end
local function polestarBehavior(key)
  if not loaded("Polestar") then return nil end
  local db = _G.PolestarDB
  local b = type(db) == "table" and type(db.settings) == "table" and db.settings.behavior
  local v = type(b) == "table" and b[key] or nil
  if v == nil then return true end
  return v and true or false
end
local function present(n) return function() return loaded(n) end end
local DET = {
  repair = { { "EllesmereUIQoL", "EllesmereUIQoL", function() return ellesmere("autoRepair", true) end }, { "Polestar", "Polestar", function() return polestar("autoRepair") end },
    { "ElvUI", "ElvUI", present("ElvUI") }, { "Leatrix_Plus", "Leatrix Plus", present("Leatrix_Plus") } },
  sell = { { "EllesmereUIQoL", "EllesmereUIQoL", function() return ellesmere("autoSellJunk", true) end }, { "Polestar", "Polestar", function() return polestar("sellJunk") end },
    { "Scrap", "Scrap", present("Scrap") }, { "Vendor", "Vendor", present("Vendor") }, { "SellGreys", "SellGreys", present("SellGreys") },
    { "Peddler", "Peddler", present("Peddler") }, { "ElvUI", "ElvUI", present("ElvUI") }, { "Leatrix_Plus", "Leatrix Plus", present("Leatrix_Plus") } },
  quest = { { "Polestar", "Polestar", function() return polestarBehavior("autoAccept") or polestarBehavior("autoTurnin") end },
    { "Leatrix_Plus", "Leatrix Plus", present("Leatrix_Plus") }, { "QuickQuest", "QuickQuest", present("QuickQuest") } },
  invite = { { "Leatrix_Plus", "Leatrix Plus", function() local db = _G.LeaPlusDB; return loaded("Leatrix_Plus") and type(db) == "table" and db.AcceptPartyFriends == "On" end },
    { "ElvUI", "ElvUI", function() local E = _G.ElvUI and _G.ElvUI[1]; return loaded("ElvUI") and type(E) == "table" and type(E.global) == "table" and type(E.global.general) == "table" and E.global.general.AutoAcceptInvite == true end } },
}
-- the addons doing the job now, and the ones installed that could (not doing it now)
function AA.Others(feature)
  local doing, can = {}, {}
  for _, e in ipairs(DET[feature] or {}) do
    if loaded(e[1]) then
      local ok, on = pcall(e[3])
      if ok and on then doing[#doing + 1] = e[2] else can[#can + 1] = e[2] end
    end
  end
  return doing, can
end
AA.LIST = {
  { id = "sparkle.on", mod = "sparkle", title = "Beacon rings", what = "Turns the game's Interact key setting on while you travel. Off puts yours back.",
    get = function() return S.Get("sparkle", "on") ~= false end, set = function(on) S.Set("sparkle", "on", on and true or false) end, short = true },
  { id = "tracking.swap", mod = "tracking", title = "Swap Find Herbs and Find Minerals", what = "With both professions, Mentor changes between the two while you travel. Not in a fight.",
    get = function() return S.Get("tracking", "swap") ~= false end, set = function(on) S.Set("tracking", "swap", on and true or false) end, short = true },
  chk("talents", "auto", "Learn my talents", "When you have an unspent talent point and are out of combat, Mentor learns the next talent of your build. It never resets or refunds a talent."),
  chk("gear", "party", "Tell my party about upgrades", "When a roll item is an upgrade for you, Mentor says so in party chat. One line, in a normal party only."),
  chk("macroranks", "auto", "Update spell ranks in my macros", "When you learn a new rank of a spell, Mentor changes the old rank in your macros to the new one. Not in a fight."),
  chk("manadrink", "auto", "Keep the mana drink macro up to date", "When your bags change, out of combat, Mentor rewrites the Mentor Mana macro to use the best drink you carry."),
  chk("qol", "sell", "Sell grey junk at vendors", "When you open a vendor, Mentor sells your grey (junk) items and says what it sold. Hold Shift to skip. Off by default."),
  chk("qol", "repair", "Repair my gear at vendors", "When you open a vendor that repairs, Mentor repairs everything with your own gold. Hold Shift to skip. Off by default."),
  chk("qol", "invite", "Accept party invites from friends", "When a friend invites you and you are not in a group, Mentor accepts. Everyone else gets the normal invite. Off by default."),
  chk("qol", "quests", "Accept and turn in quests", "Mentor accepts quests and turns them in when there is no reward to choose. If you must choose, it stops and tells you. Off by default."),
  { id = "items.autoSell", mod = "items", title = "Sell gray items when a vendor opens (Bags)", what = "The bag module's own switch for the same thing: sells gray items the moment a vendor window opens. Off by default.",
    get = function() return S.Get("items", "autoSell") == "junk" end, set = function(on) S.Set("items", "autoSell", on and "junk" or "off") end },
}
local FEAT = { ["qol.sell"] = "sell", ["qol.repair"] = "repair", ["qol.invite"] = "invite", ["qol.quests"] = "quest", ["items.autoSell"] = "sell" }
function AA.Shown() local out = {}; for _, r in ipairs(AA.LIST) do if M.IsOn(r.mod) then out[#out + 1] = r end end return out end
local function root() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local s = AzerothMentor5DB.m.autoAsk; if type(s) ~= "table" then s = {}; AzerothMentor5DB.m.autoAsk = s end return s end
local win
local function paint()
  local f = win; if not f then return end
  local list = AA.Shown()
  for i = 1, #f.rows do f.rows[i]:Hide() end
  local y = 0
  for i, r in ipairs(list) do
    local row = f.rows[i]
    if not row then
      row = CreateFrame("Frame", nil, f.body); row:SetSize(560, 52)
      row.b = W.Button(row, "", nil, 300, 22); row.b.noIcon = true; row.b.alignLeft = 8; row.b:SetPoint("TOPLEFT", 0, 0)
      row.mark = row:CreateTexture(nil, "OVERLAY"); row.mark:SetSize(16, 16); row.mark:SetPoint("LEFT", row.b, "RIGHT", 8, 0)
      row.who = W.text(row, "GameFontHighlightSmall", "text"); row.who:SetPoint("LEFT", row.mark, "RIGHT", 6, 0); row.who:SetWidth(230); row.who:SetJustifyH("LEFT"); row.who:SetWordWrap(false)
      row.t = W.text(row, "GameFontDisableSmall", "text"); row.t:SetPoint("TOPLEFT", 2, -26); row.t:SetWidth(552); row.t:SetJustifyH("LEFT"); row.t:SetWordWrap(true)
      f.rows[i] = row
    end
    row:ClearAllPoints(); row:SetPoint("TOPLEFT", 0, -y); y = y + (r.short and 44 or 56)
    row:Show(); row.b:SetLabel(r.get() and ("|cff5be37fON|r   " .. r.title) or ("|cff8c919bOFF   " .. r.title .. "|r")); row.b:SetColor(r.get() and { .16, .38, .2 } or nil)
    row.b:SetScript("OnClick", function() r.set(not r.get()); paint() end)
    row.b:SetScript("OnEnter", function(s) if GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); GameTooltip:SetText(r.title); GameTooltip:AddLine(r.what, .8, .85, .95, true); GameTooltip:Show() end end)
    row.b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    row.t:SetText(r.what)
    -- another addon doing this job already (green check), or installed and able to (blue i)
    local doing, can = {}, {}
    if FEAT[r.id] then doing, can = AA.Others(FEAT[r.id]) end
    if #doing > 0 then
      row.mark:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready"); row.mark:Show(); row.who:SetTextColor(.5, .9, .5); row.who:SetText("Already done by " .. table.concat(doing, ", "))
    elseif #can > 0 then
      row.mark:SetTexture("Interface\\Common\\help-i"); row.mark:Show(); row.who:SetTextColor(.55, .75, 1); row.who:SetText("Installed and can do this: " .. table.concat(can, ", "))
    else row.mark:Hide(); row.who:SetText("") end
    row.who.tipTitle = nil
  end
  f.none:SetShown(#list == 0)
end
function AA.Open()
  if not M.IsOn("autoask") then return end
  if not win then
    win = W.New({ key = "autoask", title = "Things Mentor can do by itself", w = 600, h = 80 + 9 * 56 + 2 * 44 + 30 })
    win.rows = {}
    win.none = W.text(win.body, "GameFontDisableSmall", "text"); win.none:SetPoint("TOPLEFT", 0, 0); win.none:SetText("None of the modules that act by themselves are on.")
    win.legend = W.text(win.body, "GameFontDisableSmall", "text"); win.legend:SetPoint("BOTTOMLEFT", 184, 2); win.legend:SetWidth(372); win.legend:SetJustifyH("LEFT"); win.legend:SetWordWrap(true); win.legend:SetText("|cff80e680Green check|r: another addon already does this.   |cff8cbfffBlue i|r: one is installed and could.")
    win.done = W.Button(win.body, "I have read this", function() root().done = true; ns.Dock.Hide("autoask"); win:Hide() end, 170, 24); win.done:SetPoint("BOTTOMLEFT", 0, 0)
    win:HookScript("OnShow", paint)
  end
  win:Show(); win:Raise(); paint()
end
-- first run: the setup guide is offered once before anything else (this card), then the list below follows on a later login
local function offerSetup()
  AzerothMentor5DB.m = AzerothMentor5DB.m or {}
  local su = AzerothMentor5DB.m.setup; if type(su) ~= "table" then su = { step = 1, draft = {} }; AzerothMentor5DB.m.setup = su end
  if su.done or su.offered or not M.IsOn("setup") then return false end
  ns.Dock.Hold()
  su.offered = true
  ns.Dock.Show("setupoffer", { title = "Welcome", icon = "Interface\\Icons\\INV_Misc_Book_09", w = 340,
    rows = { { type = "line", text = "A short guide goes through Mentor one area at a time." }, { type = "line", text = "Nothing changes until you press Save at the end." } },
    tip = "Run it again any time with /am5 setup. Right-click to snooze this card.",
    buttons = { { "Start setup", function() ns.Dock.Hide("setupoffer"); if ns.Load("tools") and ns.Setup then ns.Setup.Open() end end }, { "Not now", function() ns.Dock.Hide("setupoffer"); ns.Dock.ReleaseHold() end } } })
  return true
end
function AA.Offer()
  if offerSetup() then return end
  local s = root()
  if s.done or (s.later or 0) >= 3 or not M.IsOn("autoask") or A.InCombat() then return end
  local n, on = 0, 0
  for _, r in ipairs(AA.Shown()) do n = n + 1; if r.get() then on = on + 1 end end
  if n == 0 then return end
  ns.Dock.Show("autoask", { title = "Automatic", icon = "Interface\\Icons\\INV_Misc_Gear_01", w = 340,
    rows = { { type = "line", text = ("%d of %d helpers are on right now (talents, party chat, macro ranks, selling junk, repairs, quests)."):format(on, n) }, { type = "line", text = "See what each one does and switch any of them on or off." } },
    tip = "The automatic actions. Right-click to snooze this card.",
    buttons = { { "Review them", function() ns.Dock.Hide("autoask"); AA.Open() end }, { "Keep as they are", function() s.done = true; ns.Dock.Hide("autoask") end }, { "Later", function() s.later = (s.later or 0) + 1; ns.Dock.Hide("autoask") end } } })
end
function AA.Report() local n, on = 0, 0; for _, r in ipairs(AA.Shown()) do n = n + 1; if r.get() then on = on + 1 end end local s = root()
  return ("Things Mentor does by itself | module %s | %d listed, %d on | read %s | asked later %d times"):format(M.StatusText("autoask"), n, on, tostring(s.done == true), s.later or 0) end
function AA.Preview()   -- live: every automatic action Mentor lists right now, with its real switch
  ns.Preview.Show("autoask", "Do by itself preview", function(p)
    local list = AA.Shown(); local n = #list
    p:Box(0, 0, 330, 12 + math.max(1, n) * 18, .09, .09, .12, .96)
    if n == 0 then p:Text(8, 6, "None of the modules that act by themselves are on.", .65, .65, .7, 310) end
    for i, r in ipairs(list) do
      local on = r.get()
      p:Text(8, 6 + (i - 1) * 18, (on and "ON   " or "OFF   ") .. tostring(r.title), on and .5 or .65, on and .95 or .65, on and .6 or .7, 314)
    end
  end)
end
ns.Ev.Login("autoask", function() ns.Sched.After(30, function() pcall(AA.Offer) end) end)
ns.Mark("Extras/AutoAsk")

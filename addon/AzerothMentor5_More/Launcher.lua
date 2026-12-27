-- Launcher (ported from the 4.6 Launcher, read from the real 4.6 code): a ring of buttons that opens around the AM button of the dock (hold Shift and hover it, or just hover it,
-- or /am5 ring, or a key) and opens Mentor windows and the game's own windows without a key of your own. Opening a game window is skipped in combat.
-- Nothing runs until the ring is opened; while it is open one short check closes it when the mouse has gone away. Not ported: the 4.6 "debug ring" of switches
-- (the Debug menu has those) and the 4.6 action-bar buttons.
local ns = AzerothMentor5NS
local L = {}
ns.Launcher = L
local S, A = ns.Settings, ns.Api
local function try(name, ...) local f = _G[name]; if type(f) == "function" then return pcall(f, ...) end end
local function fnOn(...) local n = { ... }; return function() for _, k in ipairs(n) do if type(_G[k]) == "function" then return true end end return false end end
local function callFirst(list) return function() for _, c in ipairs(list) do local f = _G[c[1]]; if type(f) == "function" then if pcall(f, c[2], c[3]) then return end end end end end
local function modOn(k) return function() return ns.Modules.Get(k) ~= nil and ns.Modules.IsOn(k) end end
local function page(k) return function() if ns.Shell and ns.Shell.OpenModule then ns.Shell.OpenModule(k) end end end
local I = "Interface\\Icons\\"
-- id, label, icon, action, available?, group
L.ENTRIES = {
  { "mentor", "Azeroth Mentor", I .. "INV_Misc_Book_09", function() ns.Shell.Toggle() end, function() return ns.Shell ~= nil end, "Mentor" },
  { "professions", "Mentor: Professions", I .. "Trade_Tailoring", function() ns.Professions.Toggle() end, modOn("professions"), "Mentor" },
  { "items", "Mentor: Items and bags", I .. "INV_Misc_Bag_08", page("items"), modOn("items"), "Mentor" },
  { "fishing", "Mentor: Fishing", I .. "Trade_Fishing", page("fishing"), modOn("fishing"), "Mentor" },
  { "talents", "Mentor: Talents", I .. "Ability_Marksmanship", function() ns.Talents.Open() end, modOn("talents"), "Mentor" },
  { "places", "Mentor: Places", I .. "INV_Misc_Map_01", function() ns.Places.Window(true) end, modOn("places"), "Mentor" },
  { "party", "Mentor: Party", I .. "INV_Misc_GroupLooking", function() ns.Party.Open() end, modOn("party"), "Mentor" },
  { "character", "Character", I .. "INV_Misc_Head_Human_01", callFirst({ { "ToggleCharacter", "PaperDollFrame" } }), fnOn("ToggleCharacter"), "Game" },
  { "spellbook", "Spellbook", I .. "INV_Misc_Book_09", callFirst({ { "ToggleSpellBook", "spell" }, { "ToggleSpellBook", 0 } }), fnOn("ToggleSpellBook"), "Game" },
  { "talentsgame", "Talents (game)", I .. "Ability_Marksmanship", callFirst({ { "ToggleTalentFrame" }, { "ToggleTalentGroupFrame" } }), fnOn("ToggleTalentFrame", "ToggleTalentGroupFrame"), "Game" },
  { "profbook", "Professions (game)", I .. "INV_Misc_Note_01", function()
      if type(_G.ToggleProfessionsBook) == "function" then pcall(_G.ToggleProfessionsBook) elseif type(_G.ToggleSpellBook) == "function" then pcall(_G.ToggleSpellBook, "professions") end
    end, fnOn("ToggleProfessionsBook", "ToggleSpellBook"), "Game" },
  { "quests", "Quest log", I .. "INV_Misc_Note_02", callFirst({ { "ToggleQuestLog" } }), fnOn("ToggleQuestLog"), "Game" },
  { "map", "World map", I .. "INV_Misc_Map_02", callFirst({ { "ToggleWorldMap" } }), fnOn("ToggleWorldMap"), "Game" },
  { "social", "Friends", I .. "INV_Letter_15", callFirst({ { "ToggleFriendsFrame" } }), fnOn("ToggleFriendsFrame"), "Game" },
  { "achievements", "Achievements", I .. "Achievement_Quests_Completed_08", callFirst({ { "ToggleAchievementFrame" } }), fnOn("ToggleAchievementFrame"), "Game" },
  { "collections", "Collections", I .. "INV_Misc_Toy_07", callFirst({ { "ToggleCollectionsJournal" } }), fnOn("ToggleCollectionsJournal"), "Game" },
  { "finder", "Group finder", I .. "INV_Misc_Spyglass_02", callFirst({ { "ToggleLFDParentFrame" }, { "PVEFrame_ToggleFrame" } }), fnOn("ToggleLFDParentFrame", "PVEFrame_ToggleFrame"), "Game" },
  { "guild", "Guild", I .. "INV_Shirt_GuildTabard_01", callFirst({ { "ToggleGuildFrame" } }), fnOn("ToggleGuildFrame"), "Game" },
  { "bags", "All bags", I .. "INV_Misc_Bag_10", callFirst({ { "ToggleAllBags" } }), fnOn("ToggleAllBags"), "Game" },
}
local function entry(id) for _, e in ipairs(L.ENTRIES) do if e[1] == id then return e end end end
local checks = {}
for _, e in ipairs(L.ENTRIES) do checks[#checks + 1] = { key = "e_" .. e[1], default = true, kind = "check", label = e[2], tip = e[6] == "Mentor" and "A Mentor window in the ring." or "A game window in the ring (not opened in combat).", tab = "Entries" } end
table.insert(checks, 1, { key = "trigger", default = "shift", kind = "choice", label = "Open the ring", tip = "Shift + hover or just hover on the AM button of the dock, or /am5 ring, or a key (Key Bindings > AddOns > Azeroth Mentor 5).", choices = { { "shift", "Hold Shift and hover" }, { "hover", "Hover" }, { "off", "Off (key or /am5 ring only)" } }, tab = "Ring" })
S.Define("launcher", checks)
-- entries that are switched on and exist in this game
function L.Active()
  local out = {}
  for _, e in ipairs(L.ENTRIES) do
    local ok, av = pcall(e[5])
    if ok and av and S.Get("launcher", "e_" .. e[1]) ~= false then out[#out + 1] = e end
  end
  return out
end
local ATLAS = { spellbook = "UI-HUD-MicroMenu-SpellbookAbilities-Up", talentsgame = "UI-HUD-MicroMenu-PlayerSpec-Up", quests = "UI-HUD-MicroMenu-Questlog-Up",
  achievements = "UI-HUD-MicroMenu-Achievements-Up", collections = "UI-HUD-MicroMenu-Collections-Up", finder = "UI-HUD-MicroMenu-GroupFinder-Up",
  guild = "UI-HUD-MicroMenu-GuildCommunities-Up", profbook = "UI-HUD-MicroMenu-Professions-Up" }
function L.PaintIcon(tex, e)
  tex:SetTexCoord(.07, .93, .07, .93)
  if e[1] == "character" and _G.SetPortraitTexture then if pcall(_G.SetPortraitTexture, tex, "player") then tex:SetTexCoord(0, 1, 0, 1); return end end
  local a = ATLAS[e[1]]
  if a and _G.C_Texture and _G.C_Texture.GetAtlasInfo and _G.C_Texture.GetAtlasInfo(a) and tex.SetAtlas then if pcall(tex.SetAtlas, tex, a, false) then return end end
  tex:SetTexture(e[3])
end
local ring
local function makeButton()
  local b = CreateFrame("Button", nil, ring); b:SetSize(36, 36); b:RegisterForClicks("LeftButtonUp")
  b.edge = ns.Window.fill(b, "BACKGROUND", "line"); b.edge:SetAllPoints()
  b.bg = ns.Window.fill(b, "BORDER", "panel", .95); b.bg:SetPoint("TOPLEFT", 1, -1); b.bg:SetPoint("BOTTOMRIGHT", -1, 1)
  b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetSize(28, 28); b.icon:SetPoint("CENTER")
  b.hl = b:CreateTexture(nil, "HIGHLIGHT"); b.hl:SetAllPoints(); b.hl:SetColorTexture(1, 1, 1, .15)
  b:SetScript("OnClick", function(s)
    local e = s.entry; if not e then return end
    if e[7] then pcall(e[4]); L.Repaint(); return end   -- a switch: flip it and keep the ring open
    L.Close()
    if e[6] == "Game" and A.Safe(_G.InCombatLockdown) then if ns.Say then ns.Say("Game windows cannot be opened from here in combat.") end return end
    local ok, err = pcall(e[4]); if not ok then ns.Err("launcher " .. e[1], err) end
  end)
  b:SetScript("OnEnter", function(s)
    if not (s.entry and _G.GameTooltip) then return end
    GameTooltip:SetOwner(s, "ANCHOR_TOP"); GameTooltip:AddLine(s.entry[2], 1, 1, 1)
    GameTooltip:AddLine(s.entry[7] and "Click to switch on or off (green border = on). The ring stays open." or s.entry[6] == "Mentor" and "Opens a Mentor window." or "Opens the game window (no key needed).", .7, .7, .7, true); GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() if _G.GameTooltip then GameTooltip:Hide() end end)
  return b
end
-- while the ring is open: stay while the mouse is near it, close after a short pause when it leaves (this check exists only while the ring is shown)
local function watch()
  if not (ring and ring:IsShown()) then L.Close(); return end
  local cx, cy = ring:GetCenter(); local mx, my = nil, nil; if _G.GetCursorPosition then mx, my = _G.GetCursorPosition() end
  local sc = tonumber(ring:GetEffectiveScale())
  if not (cx and mx and sc and sc > 0) then return end
  local dx, dy = mx / sc - cx, my / sc - cy
  local r = (ring.radius or 70) + 40
  if dx * dx + dy * dy <= r * r then ring.away = 0 else ring.away = (ring.away or 0) + 0.1; if ring.away > 0.5 then L.Close() end end
end
function L.Close() if ring then ring:Hide() end ns.Sched.Stop("launcher") end
-- switch entries (a 7th field that says on or off): the border is green when on, grey when off
function L.Repaint()
  if not ring then return end
  for _, b in ipairs(ring.btns) do
    local e = b.entry
    if b:IsShown() and e and e[7] then
      local on = false; pcall(function() on = e[7]() end)
      if on then b.edge:SetColorTexture(.2, .9, .4, 1) else b.edge:SetColorTexture(.3, .32, .4, 1) end
      b.icon:SetDesaturated(not on); b.icon:SetAlpha(on and 1 or .55)
    elseif b:IsShown() then
      b.icon:SetDesaturated(false); b.icon:SetAlpha(1)
      b.edge:SetColorTexture(ns.Theme.C("line"))
    end
  end
end
-- the debug ring: Shift + hover on the bug icon or the reload button; the entries are the debug switches
function L.OpenDebug(anchor)
  if S.Get("launcher", "trigger") == "off" or not ns.Modules.IsOn("launcher") then return end
  if not (ns.Load("tools") and ns.Debug and ns.Debug.Switches) then return end
  local list = {}
  for _, sw in ipairs(ns.Debug.Switches()) do
    local get, set = sw[3], sw[4]
    list[#list + 1] = { "dbg:" .. sw[1], sw[1], sw[2], function() set(not get()) end, function() return true end, "Debug", get }
  end
  -- the Rotation Lab's own options, when the lab is on (4.6 listed them in this ring too)
  if ns.Modules.IsOn("lab") and ns.Load("lab") and ns.L4 and ns.L4.DamageLab and ns.L4.DamageLab.OPTIONS then
    local DL = ns.L4.DamageLab
    for _, o in ipairs(DL.OPTIONS) do
      if o[1] ~= "enabled" then local key = o[1]; list[#list + 1] = { "lab:" .. key, "Lab: " .. o[2], "Interface\\Icons\\Spell_Nature_WispSplode", function() DL.SetOpt(key, not DL.OptOn(key)) end, function() return true end, "Debug", function() return DL.OptOn(key) end } end
    end
  end
  if #list > 0 then L.Open(anchor, list) end
end
-- open the ring centred on `anchor` (a frame) or, with none, on the mouse
function L.Open(anchor, custom)
  local list = custom or L.Active(); local n = #list
  if n == 0 then return false end
  if not ring then
    ring = CreateFrame("Frame", "AM5Ring", UIParent); ring:SetSize(2, 2); ring:SetFrameStrata("DIALOG"); ring:Hide(); ring.btns = {}
  end
  local radius = math.max(48, 26 + n * 6)
  ring.radius = radius; ring.away = 0
  ring:ClearAllPoints()
  if anchor and anchor.GetCenter and anchor:GetCenter() then
    local x, y = anchor:GetCenter(); local s = (tonumber(anchor:GetEffectiveScale()) or 1) / (tonumber(UIParent:GetEffectiveScale()) or 1)
    ring:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x * s, y * s)
  else
    local mx, my = 0, 0; if _G.GetCursorPosition then mx, my = _G.GetCursorPosition() end
    local s = tonumber(UIParent:GetEffectiveScale()) or 1
    ring:SetPoint("CENTER", UIParent, "BOTTOMLEFT", mx / s, my / s)
  end
  for i = 1, math.max(n, #ring.btns) do
    local e, b = list[i], ring.btns[i]
    if e then
      if not b then b = makeButton(); ring.btns[i] = b end
      b.entry = e; L.PaintIcon(b.icon, e)
      local a = math.rad(90 - (i - 1) * 360 / n)
      b:ClearAllPoints(); b:SetPoint("CENTER", ring, "CENTER", math.cos(a) * radius, math.sin(a) * radius); b:Show()
    elseif b then b:Hide() end
  end
  ring:Show()
  L.Repaint()
  ns.Sched.Every("launcher", 0.1, watch)
  return true
end
function L.Toggle(anchor) if ring and ring:IsShown() then L.Close() else L.Open(anchor) end end
function L.Trigger(anchor)   -- called by the dock's AM button when the mouse enters it
  local t = S.Get("launcher", "trigger")
  if t == "off" or not ns.Modules.IsOn("launcher") then return end
  L.anchor = anchor
  if not L.modWatch then   -- Shift pressed while the mouse is already on the button opens the ring too (listens from the first hover on)
    L.modWatch = true
    ns.Ev.On("MODIFIER_STATE_CHANGED", "launcher", function()
      local a = L.anchor
      if a and S.Get("launcher", "trigger") == "shift" and ns.Modules.IsOn("launcher") and _G.IsShiftKeyDown and _G.IsShiftKeyDown() and not (ring and ring:IsShown()) and a.IsMouseOver and a:IsMouseOver() then L.Open(a) end
    end)
  end
  if t == "hover" or (_G.IsShiftKeyDown and _G.IsShiftKeyDown()) then L.Open(anchor) end
end
function L.Report()
  local n = #L.Active()
  return ("Launcher: %s | ring entries %d of %d | open with %s | ring %s"):format(ns.Modules.IsOn("launcher") and "on" or "off", n, #L.ENTRIES, tostring(S.Get("launcher", "trigger")), (ring and ring:IsShown()) and "showing" or "closed")
end
function L.Preview()
  ns.Preview.Show("launcher", "Launcher ring preview", function(p)
    p:Box(0, 0, 200, 120, .09, .09, .12, .96)
    local list = L.Active(); local n = math.min(#list, 8); if n == 0 then p:Text(10, 50, "No entries are on.", 1, 1, 1); return end
    for i = 1, n do local a = math.rad(90 - (i - 1) * 360 / n); p:Icon(100 + math.cos(a) * 42 - 11, 60 - math.sin(a) * 42 - 11, 22, list[i][3]) end
  end)
end
ns.Mark("More/Launcher")

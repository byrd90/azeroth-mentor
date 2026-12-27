-- Frames (5.0.686): the game's own windows and messages, where you want them. Three parts, each with its own switch:
--   Drag: take a game window (Esc menu, options, character, merchant, mail, quest, auction house ...) by its title bar or an empty spot and drop it anywhere. Ctrl + mouse wheel on the title bar changes its size,
--     Shift + right-click puts it back. It remembers.
--   Stay: opening one window no longer closes another. Only the listed windows; the spellbook, guild and map windows are left alone because the game's own buttons in them would stop working.
--   Unlock: the pieces Edit Mode does not offer (error text, zone name, raid warnings, loot rolls, popups ...) show a box you can drag, size with the wheel, fade with Alt + wheel, or hide.
-- Nothing runs in the background: a window is looked at when it opens. In a fight a window the game protects is never touched. Stands back while MoveAny or BlizzMove is on.
local ns = AzerothMentor5NS
local F = {}
ns.Frames = F
local S, A, W = ns.Settings, ns.Api, ns.Window
local function get(k) return S.Get("frames", k) end
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.frames or {}; AzerothMentor5DB.m.frames = d; d.pos = d.pos or {}; return d end
local WINDOWS = { "CharacterFrame", "MerchantFrame", "MailFrame", "OpenMailFrame", "GossipFrame", "QuestFrame", "QuestLogFrame", "QuestLogPopupDetailFrame", "FriendsFrame", "TradeFrame", "BankFrame", "AuctionHouseFrame", "AuctionFrame", "TradeSkillFrame",
  "CraftFrame", "ProfessionsFrame", "ClassTrainerFrame", "InspectFrame", "ItemTextFrame", "PetStableFrame", "StableFrame", "TabardFrame", "GuildRegistrarFrame", "PetitionFrame", "DressUpFrame", "TaxiFrame", "FlightMapFrame", "PVEFrame", "PVPUIFrame", "LFGParentFrame",
  "MacroFrame", "AddonList", "HelpFrame", "EncounterJournal", "CollectionsJournal", "PlayerTalentFrame", "ClassTalentFrame", "PlayerSpellsFrame", "SpellBookFrame", "ItemSocketingFrame", "GuildBankFrame", "BattlefieldFrame", "LootFrame", "WorldMapFrame", "CommunitiesFrame",
  -- 5.0.703
  "GameMenuFrame", "SettingsPanel", "CalendarFrame", "ChatConfigFrame", "ChannelFrame", "ContainerFrameCombinedBags", "SocialUIFrame", "LegacySystemFrame", "TransmogFrame", "WardrobeFrame", "QuickKeybindFrame", "KeyBindingFrame", "TimeManagerFrame", "StopwatchFrame",
  "AchievementFrame", "GroupLootHistoryFrame", "ProfessionsBookFrame", "QuestLogDetailFrame", "ShardTransferImminentFrame", "PVPFrame", "PVPParentFrame", "WorldStateScoreFrame", "InterfaceOptionsFrame", "VideoOptionsFrame" }
-- these keep the game's own handling: their buttons cast spells or manage the guild, and must not be opened by addon code
local NOSTAY = { PlayerSpellsFrame = true, SpellBookFrame = true, ClassTalentFrame = true, PlayerTalentFrame = true, CommunitiesFrame = true, WorldMapFrame = true, MacroFrame = true, HelpFrame = true, FlightMapFrame = true, TaxiFrame = true,
  GameMenuFrame = true, SettingsPanel = true, QuickKeybindFrame = true, KeyBindingFrame = true, ChatConfigFrame = true, ChannelFrame = true, SocialUIFrame = true, LegacySystemFrame = true, ContainerFrameCombinedBags = true, InterfaceOptionsFrame = true, VideoOptionsFrame = true }
local PIECES = { { "GameMenuFrame", "Esc menu", true }, { "UIErrorsFrame", "Errors" }, { "ZoneTextFrame", "Zone" }, { "RaidWarningFrame", "Raid warning" }, { "RaidBossEmoteFrame", "Boss emote" }, { "GroupLootContainer", "Loot rolls" }, { "BNToastFrame", "Friend toast" }, { "MirrorTimerContainer", "Breath" }, { "MirrorTimer1", "Breath" },
  { "TicketStatusFrame", "Ticket" }, { "ReadyCheckFrame", "Ready check" }, { "StaticPopup1", "Popup" }, { "QuestTimerFrame", "Quest timer" }, { "EventToastManagerFrame", "Event toast" }, { "AlertFrame", "Alerts" }, { "LevelUpDisplay", "Level up" } }
local hooked, busy, movers, board = {}, {}, {}, nil

function F.Other()
  if not get("defer") or not ns.Modules.DetectOn("frames") then return nil end      -- either Detect switch off: Mentor does it itself
  local on = (_G.C_AddOns and _G.C_AddOns.IsAddOnLoaded) or _G.IsAddOnLoaded
  for _, n in ipairs({ "MoveAny", "BlizzMove" }) do if on and A.Safe(on, n) == true then return n end end
  return nil
end
local function active() return ns.Modules.IsOn("frames") and not F.Other() end
local function locked(f) return A.InCombat() and A.Yes(f.IsProtected, f) end

-- ---------- place and size ----------
local function put(name)
  local f, p = _G[name], db().pos[name]; if not (f and p) or busy[name] or not active() or locked(f) then return end
  busy[name] = true
  pcall(function()
    if p.s then f:SetScale(p.s) end
    if p.x then f:ClearAllPoints(); f:SetPoint("CENTER", _G.UIParent, "BOTTOMLEFT", p.x / (f:GetScale() or 1), p.y / (f:GetScale() or 1)) end      -- the middle of the frame, in screen units, so its size never shifts its place
    if p.a then f:SetAlpha(p.a) end
    if p.hide then f:SetAlpha(0) end
  end)
  busy[name] = nil
end
local function keep(name)
  local f = _G[name]; local x, y = f:GetCenter(); x, y = A.Num(x), A.Num(y); if not (x and y) then return end
  local s = A.Num(f:GetScale()) or 1; local p = db().pos[name] or {}; db().pos[name] = p; p.x, p.y = math.floor(x * s + .5), math.floor(y * s + .5)
end
function F.Reset(name)
  db().pos[name] = nil; local f = _G[name]; if not f or locked(f) then return end
  busy[name] = true; pcall(f.SetScale, f, 1); pcall(f.SetAlpha, f, 1); busy[name] = nil
  local h = hooked[name]; if type(h) == "table" and h[1] then busy[name] = true; pcall(function() f:ClearAllPoints(); f:SetPoint(unpack(h, 1, 5)) end); busy[name] = nil end
end
function F.ResetAll() local l = {}; for n in pairs(db().pos) do l[#l + 1] = n end for _, n in ipairs(l) do F.Reset(n) end end
local function size(name, d)
  local f = _G[name]; if locked(f) then return end
  local p = db().pos[name]; if not (p and p.x) then keep(name); p = db().pos[name]; if not p then return end end
  p.s = math.max(.5, math.min(2, math.floor(((A.Num(f:GetScale()) or 1) + d * .05) * 100 + .5) / 100)); put(name)
end

-- ---------- the game's windows ----------
local function bar(f)      -- the part you grab: the title bar where the window has one, else the window itself
  for _, k in ipairs({ "TitleContainer", "TitleRegion", "Header", "TitleBar" }) do local t = f[k]; if type(t) == "table" and t.HookScript and t.EnableMouse then return t end end
  return f
end
local function hook(name)
  local f = _G[name]; if hooked[name] or type(f) ~= "table" or not f.HookScript or locked(f) then return end
  if f.IsForbidden and A.Yes(f.IsForbidden, f) then return end
  local p, rel, rp, x, y = A.Safe(f.GetPoint, f, 1); hooked[name] = { p, rel, rp, x, y }
  local g, dragging = bar(f), false
  -- the title bar, and any empty spot of the window itself (5.0.703: a skin can hide or replace the title bar, and the Esc menu hardly has one). Buttons and lists in the window keep their own clicks.
  local function grab(t, wheel)
    t:EnableMouse(true); t:RegisterForDrag("LeftButton")
    t:HookScript("OnDragStart", function() if active() and get("drag") and not locked(f) then busy[name] = true; f:StartMoving(); dragging = true end end)
    t:HookScript("OnDragStop", function() if dragging then dragging = false; f:StopMovingOrSizing(); if f.SetUserPlaced then pcall(f.SetUserPlaced, f, false) end busy[name] = nil; keep(name); put(name) end end)
    if wheel then t:EnableMouseWheel(true); t:HookScript("OnMouseWheel", function(_, d) if active() and get("drag") and A.Yes(_G.IsControlKeyDown) then size(name, d) end end) end
    t:HookScript("OnMouseUp", function(_, b) if b == "RightButton" and A.Yes(_G.IsShiftKeyDown) and active() then F.Reset(name) end end)
  end
  pcall(function() f:SetMovable(true); f:SetClampedToScreen(true) end)
  pcall(grab, f, name == "GameMenuFrame"); if g ~= f then pcall(grab, g, true) end
  pcall(function()
    f:HookScript("OnHide", function() if dragging then dragging = false; pcall(f.StopMovingOrSizing, f); busy[name] = nil end end)      -- closed with Esc in the middle of a drag
    f:HookScript("OnShow", function() put(name) end)
    if _G.hooksecurefunc then hooksecurefunc(f, "SetPoint", function() if db().pos[name] and not busy[name] then put(name) end end) end
  end)
  put(name)
end
local stayed = {}
local function stay()
  local want = active() and get("stay") == true
  for _, name in ipairs(WINDOWS) do
    local f = _G[name]
    if type(f) == "table" and f.SetAttribute and not NOSTAY[name] and not locked(f) then
      if want and not stayed[name] and type(_G.UIPanelWindows) == "table" and _G.UIPanelWindows[name] then
        stayed[name] = true; pcall(f.SetAttribute, f, "UIPanelLayout-defined", true); pcall(f.SetAttribute, f, "UIPanelLayout-area", false)      -- this window alone is no longer one of the panels that push each other out
        local have; for _, n in ipairs(_G.UISpecialFrames or {}) do if n == name then have = true end end
        if _G.UISpecialFrames and not have then table.insert(_G.UISpecialFrames, name) end      -- so Esc still closes it
        if not db().pos[name] then F.Cascade(name) end
      elseif not want and stayed[name] then stayed[name] = nil; pcall(f.SetAttribute, f, "UIPanelLayout-defined", nil) end
    end
  end
end
local nth = 0
function F.Cascade(name)      -- a window that never had a place of its own gets one, each a little beside the last
  local f = _G[name]; if not f then return end
  f:HookScript("OnShow", function()
    if not stayed[name] or db().pos[name] or locked(f) then return end
    busy[name] = true; pcall(function() f:ClearAllPoints(); f:SetPoint("TOPLEFT", _G.UIParent, "TOPLEFT", 16 + (nth % 4) * 360, -116 - (nth % 3) * 14) end); busy[name] = nil; nth = nth + 1
  end)
end
function F.Scan()
  if not active() then return end
  if get("drag") or get("stay") then for _, n in ipairs(WINDOWS) do if _G[n] and not hooked[n] then hook(n) end end end
  stay()
  for _, e in ipairs(PIECES) do if db().pos[e[1]] and _G[e[1]] and not hooked[e[1]] then F.Piece(e[1]) end end
end

-- ---------- the pieces: boxes to drag ----------
function F.Piece(name)
  local f = _G[name]; if hooked[name] or type(f) ~= "table" or not f.HookScript then return end
  local p, rel, rp, x, y = A.Safe(f.GetPoint, f, 1); hooked[name] = { p, rel, rp, x, y }
  pcall(f.HookScript, f, "OnShow", function() put(name) end)
  if _G.hooksecurefunc then pcall(hooksecurefunc, f, "SetPoint", function() if db().pos[name] and not busy[name] then put(name) end end) end
  put(name)
end
local function paintMover(m)
  local p = db().pos[m.name]
  local r, g, b = ns.Theme.C(p and p.hide and "bad" or p and "good" or "accent"); m.bg:SetColorTexture(r, g, b, .28); m.ed:SetColorTexture(r, g, b, .9)
  m.t:SetText(m.label .. (p and p.hide and "  (hidden)" or "") .. (p and p.s and p.s ~= 1 and ("  %d%%"):format(p.s * 100) or "") .. (p and p.a and p.a < 1 and ("  %d%% seen"):format(p.a * 100) or ""))
end
local function mover(e)
  local f = _G[e[1]]; if type(f) ~= "table" or not f.GetCenter then return nil end
  F.Piece(e[1])
  local m = CreateFrame("Button", nil, _G.UIParent); m.name, m.label, m.nohide = e[1], e[2], e[3]; m:SetFrameStrata("FULLSCREEN_DIALOG"); m:SetClampedToScreen(true); m:SetMovable(true); m:RegisterForDrag("LeftButton"); m:RegisterForClicks("RightButtonUp"); m:EnableMouseWheel(true)
  m.ed = m:CreateTexture(nil, "BACKGROUND"); m.ed:SetPoint("TOPLEFT"); m.ed:SetPoint("TOPRIGHT"); m.ed:SetHeight(2); m.bg = m:CreateTexture(nil, "BACKGROUND"); m.bg:SetAllPoints()
  m.t = W.text(m, "GameFontHighlightSmall", "text"); m.t:SetPoint("CENTER")
  local w, h = A.Num(f:GetWidth()) or 0, A.Num(f:GetHeight()) or 0; m:SetSize(math.max(120, math.min(w, 420)), math.max(26, math.min(h, 90)))
  local x, y = f:GetCenter(); x, y = A.Num(x), A.Num(y); local s = A.Num(f:GetScale()) or 1; local p = db().pos[e[1]]
  if p and p.x then m:SetPoint("CENTER", _G.UIParent, "BOTTOMLEFT", p.x, p.y) elseif x and y then m:SetPoint("CENTER", _G.UIParent, "BOTTOMLEFT", x * s, y * s) else m:SetPoint("CENTER", _G.UIParent, "CENTER", 0, 120 - #movers * 34) end
  m:SetScript("OnDragStart", function(q) q:StartMoving() end)
  m:SetScript("OnDragStop", function(q) q:StopMovingOrSizing(); local cx, cy = q:GetCenter(); local z = db().pos[q.name] or {}; db().pos[q.name] = z; z.x, z.y = math.floor(cx + .5), math.floor(cy + .5); put(q.name); paintMover(q) end)
  m:SetScript("OnMouseWheel", function(q, d)
    local z = db().pos[q.name] or {}; db().pos[q.name] = z
    if A.Yes(_G.IsAltKeyDown) then z.a = math.max(.1, math.min(1, math.floor(((z.a or 1) + d * .1) * 10 + .5) / 10)); z.hide = nil else z.s = math.max(.5, math.min(2, math.floor(((z.s or 1) + d * .05) * 100 + .5) / 100)) end
    put(q.name); paintMover(q)
  end)
  m:SetScript("OnClick", function(q)
    if A.Yes(_G.IsShiftKeyDown) then F.Reset(q.name) elseif q.nohide then return else local z = db().pos[q.name] or {}; db().pos[q.name] = z; z.hide = (not z.hide) or nil; if not z.hide then pcall(_G[q.name].SetAlpha, _G[q.name], z.a or 1) end put(q.name) end
    paintMover(q)
  end)
  W.Tip(m, e[2], "Drag to move. Mouse wheel: size. Alt + wheel: see-through. " .. (e[3] and "" or "Right-click: hide or show. ") .. "Shift + right-click: put it back.", "ANCHOR_TOP")
  paintMover(m); m:Show(); return m
end
function F.Lock() for _, m in ipairs(movers) do m:Hide() end movers = {}; if board then board:Hide() end ns.Ev.Off("PLAYER_REGEN_DISABLED", "framesunlock") end
function F.Unlock()
  if A.InCombat() then if ns.Say then ns.Say("Not in combat.") end return end
  if F.Other() then if ns.Say then ns.Say(F.Other() .. " moves the game's frames already, so Mentor stays out of it.") end return end
  F.Lock(); for _, e in ipairs(PIECES) do local m = mover(e); if m then movers[#movers + 1] = m end end
  if not board then
    board = CreateFrame("Frame", nil, _G.UIParent); board:SetFrameStrata("FULLSCREEN_DIALOG"); board:SetSize(330, 78); board:SetPoint("TOP", 0, -60); board:EnableMouse(true)
    board.bg = W.fill(board, "BACKGROUND", "bg", .96, "card"); board.bg:SetAllPoints()
    board.t = W.text(board, "GameFontHighlightSmall", "text"); board.t:SetPoint("TOP", 0, -10); board.t:SetText("Drag the boxes. Wheel: size. Right-click: hide.\nGame windows: open one and drag it."); board.t:SetJustifyH("CENTER")
    local d = W.Button(board, "Done", F.Lock, 80, 22); d.primary = true; d:SetPoint("BOTTOMRIGHT", board, "BOTTOM", -4, 8)
    local r = W.Button(board, "Reset", function() F.ResetAll(); F.Unlock() end, 80, 22); r:SetPoint("BOTTOMLEFT", board, "BOTTOM", 4, 8); W.Tip(r, "Reset", "Everything Mentor moved goes back to the game's own place, windows too.", "ANCHOR_BOTTOM")
  end
  board:Show(); ns.Ev.On("PLAYER_REGEN_DISABLED", "framesunlock", F.Lock)
end

local on = false
function F.Apply()
  if active() and not on then on = true; ns.Ev.On("ADDON_LOADED", "frames", function() ns.Ev.Coalesce("frames", .3, F.Scan) end); ns.Ev.On("PLAYER_REGEN_ENABLED", "frames", function() ns.Ev.Coalesce("frames", .3, F.Scan) end)
  elseif not active() and on then on = false; ns.Ev.Off("ADDON_LOADED", "frames"); ns.Ev.Off("PLAYER_REGEN_ENABLED", "frames") end
  if active() then F.Scan() else stay() end
end
function F.OnLogin() ns.Sched.After(2, F.Apply) end
function F.Report()
  local h, st, mv = {}, {}, {}; for n in pairs(hooked) do h[#h + 1] = n end for n in pairs(stayed) do st[#st + 1] = n end
  for n, p in pairs(db().pos) do mv[#mv + 1] = ("%s %s,%s size %s%s"):format(n, tostring(p.x), tostring(p.y), tostring(p.s or 1), p.hide and " hidden" or "") end
  table.sort(h); table.sort(st); table.sort(mv)
  return ("Frames check\nactive %s, other addon %s, drag %s, stay %s\nwatched (%d): %s\nstay open (%d): %s\nmoved (%d): %s"):format(tostring(active()), tostring(F.Other()), tostring(get("drag")), tostring(get("stay")), #h, table.concat(h, ", "), #st, table.concat(st, ", "), #mv, #mv > 0 and table.concat(mv, "; ") or "nothing")
end
function F.Preview() F.Unlock() end
S.Define("frames", {
  { key = "drag", default = true, kind = "check", label = "Drag", tip = "Drag the game's windows, the Esc menu and Options too, by their title bar or any empty spot. They remember their place. Ctrl + mouse wheel on the title bar: size. Shift + right-click: put it back.", tab = "Windows" },
  { key = "stay", default = true, kind = "check", label = "Stay", tip = "Opening one game window no longer closes another. Esc still closes them. Spellbook, talents, guild and map keep the game's own way, because their buttons would stop working.", tab = "Windows" },
  { key = "defer", default = true, kind = "check", label = "Detect", tip = "While MoveAny or BlizzMove is on, Mentor leaves the game's windows to it.", tab = "Windows" },
})
S.OnChange("frames", "frames", F.Apply)
ns.Mark("Helpers/Frames")

-- FishPanel: the one fishing window (the 4.6 layout): skill line and bar, just caught, what bites here, lures, three number tiles, the catch list with
-- Auction House / vendor / total columns, one totals line, and Cast / Lure / Put-my-weapons-back buttons in the header.
-- It draws only when a catch is made, the pole or the lure changes, or you press a button; nothing runs in between.
local ns = AzerothMentor5NS
local P = {}
ns.FishPanel = P
local S, A, W = ns.Settings, ns.Api, ns.Window
local WIDTH, MAXROWS, RH = 384, 8, 19
local CW = WIDTH - 16
local win
local ICON = { g = "|TInterface\\MoneyFrame\\UI-GoldIcon:12:12:2:0|t", s = "|TInterface\\MoneyFrame\\UI-SilverIcon:12:12:2:0|t", c = "|TInterface\\MoneyFrame\\UI-CopperIcon:12:12:2:0|t" }
local function coins(c)
  c = math.floor(tonumber(c) or 0)
  if c <= 0 then return "0" .. ICON.c end
  local g, sv, cc = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
  local out = {}
  if g > 0 then out[#out + 1] = g .. ICON.g end
  if sv > 0 then out[#out + 1] = sv .. ICON.s end
  if cc > 0 or #out == 0 then out[#out + 1] = cc .. ICON.c end
  return table.concat(out, " ")
end
P.Coins = coins
local function clock(sec) if sec < 60 then return sec .. "s" end if sec < 3600 then return math.floor(sec / 60) .. "m" end return ("%dh %dm"):format(math.floor(sec / 3600), math.floor(sec % 3600 / 60)) end
local function rank(sk)
  if not sk then return "Fishing" end
  if sk < 75 then return "Apprentice" elseif sk < 150 then return "Journeyman" elseif sk < 225 then return "Expert" elseif sk < 300 then return "Artisan" end
  return "Master"
end
local function tip(fr, title, body, anchor)
  W.Tip(fr, title, body, anchor or "ANCHOR_TOP")
end
local function chip(parent, size, icon)
  local b = CreateFrame("Button", nil, parent); b:SetSize(size, size)
  b.bg = W.fill(b, "BACKGROUND", "inset"); b.bg:SetAllPoints()
  b.ic = b:CreateTexture(nil, "ARTWORK"); b.ic:SetPoint("TOPLEFT", 2, -2); b.ic:SetPoint("BOTTOMRIGHT", -2, 2); b.ic:SetTexCoord(.07, .93, .07, .93); b.ic:SetTexture(icon)
  b.n = b:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall"); b.n:SetPoint("BOTTOMRIGHT", -1, 1)
  b.sel = W.fill(b, "OVERLAY", "accent", 0); b.sel:SetAllPoints()
  return b
end
local function secure(parent, name, icon)
  local ok, b = pcall(CreateFrame, "Button", name, parent, "SecureActionButtonTemplate")
  if not ok then return nil end
  b:SetSize(22, 22); b:RegisterForClicks("AnyUp", "AnyDown"); b:SetAttribute("type", "macro"); b:SetAttribute("macrotext", "/stopmacro")
  b.bg = W.fill(b, "BACKGROUND", "accent", .5); b.bg:SetPoint("TOPLEFT", -1, 1); b.bg:SetPoint("BOTTOMRIGHT", 1, -1)
  b.ic = b:CreateTexture(nil, "ARTWORK"); b.ic:SetAllPoints(); b.ic:SetTexCoord(.07, .93, .07, .93); b.ic:SetTexture(icon)
  b.n = b:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall"); b.n:SetPoint("BOTTOMRIGHT", -1, 1)
  return b
end
local function make()
  local f = W.New({ key = "fishpanel", title = "Fishing", w = WIDTH, h = 330, noesc = true })      -- Esc leaves it open (the options can turn Esc-closes back on)
  -- the panel holds secure buttons: the game refuses Hide() in combat (and logs "blocked"), so a hide asked for in combat waits until combat ends
  local rawHide = f.Hide
  f.close:HookScript("OnClick", function() P.closed = true end)
  f:HookScript("OnHide", function() if ns.FishButton and ns.FishButton.PanelBtn then ns.FishButton.PanelBtn() end end)
  f:HookScript("OnShow", function() if ns.FishButton and ns.FishButton.PanelBtn then ns.FishButton.PanelBtn() end end)
  f.Hide = function(self) if A.InCombat() then P.pendingHide = true else P.pendingHide = nil; rawHide(self) end end
  ns.Ev.On("PLAYER_REGEN_ENABLED", "fishpanelhide", function() if P.pendingHide then P.pendingHide = nil; if win and win:IsShown() then pcall(rawHide, win) end end end)
  local b = f.body
  f.body:ClearAllPoints(); f.body:SetPoint("TOPLEFT", 8, -32); f.body:SetPoint("BOTTOMRIGHT", -8, 8)
  -- header buttons (secure: they cast, put on a lure, put your weapons back; they change only out of combat)
  f.cast = secure(f.head, "AM5FishPanelCast", "Interface\\Icons\\Trade_Fishing")
  f.lureB = secure(f.head, "AM5FishPanelLure", "Interface\\Icons\\INV_Misc_Orb_03")
  f.gearB = secure(f.head, "AM5FishPanelGear", "Interface\\Icons\\INV_Sword_04")
  for i, x in ipairs({ f.cast, f.lureB, f.gearB }) do x:SetPoint("RIGHT", f.head, "RIGHT", -150 + (i - 1) * 26, 0) end
  tip(f.cast, "Cast", "Casts your line. While the line is out press your fishing key to reel in. Change the key: Fishing page, Set fishing key.", "ANCHOR_BOTTOM")
  f.keyB = W.Button(f.head, "Key", function() ns.FishGuide.KeyWindow() end, 34, 18); f.keyB:SetPoint("RIGHT", f.head, "RIGHT", -178, 0)
  tip(f.keyB, "Fishing key", "Change the key that casts and reels in, or go back to the default (the game's Interact key).", "ANCHOR_BOTTOM")
  f.clock = W.text(f.head, "GameFontHighlightSmall", "dim"); f.clock:SetPoint("LEFT", f.title, "RIGHT", 8, 0)
  -- skill line and bar
  f.rank = W.text(b, "GameFontNormal", "text"); f.rank:SetPoint("TOPLEFT", 0, 0); f.rank:SetJustifyH("LEFT")
  f.gain = W.text(b, "GameFontHighlightSmall", "text"); f.gain:SetPoint("TOPRIGHT", 0, -2); f.gain:SetTextColor(.35, .85, .45)
  -- 5.0.841 look: a light behind the skill line, and rims in the quality's colour around the fish
  f.headWash = b:CreateTexture(nil, "BACKGROUND", nil, 1); f.headWash:SetPoint("TOPLEFT", -6, 5); f.headWash:SetSize(CW * .75, 31)
  ns.Theme.Watch(f.headWash, function(t) local r, g, c = ns.Theme.C("accent"); W.Grad(t, "H", r, g, c, .28, r, g, c, 0) end)
  f.barBg = W.fill(b, "ARTWORK", "inset"); f.barBg:SetPoint("TOPLEFT", 0, -18); f.barBg:SetSize(CW, 7)
  -- 5.0.794 look: a fuller skill bar that brightens toward its end, with a bright tip
  f.barFill = b:CreateTexture(nil, "OVERLAY"); f.barFill:SetPoint("TOPLEFT", 0, -18); f.barFill:SetSize(6, 7)
  f.barTip = b:CreateTexture(nil, "OVERLAY", nil, 2); f.barTip:SetSize(2, 9); f.barTip:SetPoint("LEFT", f.barFill, "RIGHT", -1, 0); f.barTip:SetColorTexture(1, 1, 1, .85)
  -- just caught
  f.just = CreateFrame("Frame", nil, b); f.just:SetSize(CW, 38); f.just:SetPoint("TOPLEFT", 0, -28); f.just:EnableMouse(true)
  f.just.bg = W.fill(f.just, "BACKGROUND", "inset"); f.just.bg:SetAllPoints()
  f.just.wash = f.just:CreateTexture(nil, "BACKGROUND", nil, 2); f.just.wash:SetPoint("TOPLEFT"); f.just.wash:SetPoint("BOTTOMLEFT"); f.just.wash:SetWidth(CW * .6)      -- a glow in the colour of the catch's quality, fading right
  f.just.edge = f.just:CreateTexture(nil, "ARTWORK", nil, 1); f.just.edge:SetPoint("TOPLEFT"); f.just.edge:SetPoint("BOTTOMLEFT"); f.just.edge:SetWidth(3)
  f.just.lab = W.text(f.just, "GameFontDisableSmall", "dim"); f.just.lab:SetPoint("TOPRIGHT", -6, -4); f.just.lab:SetText("JUST CAUGHT")
  f.just.ic = f.just:CreateTexture(nil, "ARTWORK"); f.just.ic:SetSize(28, 28); f.just.ic:SetPoint("LEFT", 8, 0); f.just.ic:SetTexCoord(.07, .93, .07, .93)
  f.just.rim = f.just:CreateTexture(nil, "BORDER"); f.just.rim:SetPoint("TOPLEFT", f.just.ic, "TOPLEFT", -1, 1); f.just.rim:SetPoint("BOTTOMRIGHT", f.just.ic, "BOTTOMRIGHT", 1, -1)
  f.just.name = W.text(f.just, "GameFontNormal", "text"); f.just.name:SetPoint("TOPLEFT", f.just.ic, "TOPRIGHT", 7, 0); f.just.name:SetWidth(CW - 120); f.just.name:SetJustifyH("LEFT"); f.just.name:SetWordWrap(false)
  f.just.sub = W.text(f.just, "GameFontHighlightSmall", "dim"); f.just.sub:SetPoint("BOTTOMLEFT", f.just.ic, "BOTTOMRIGHT", 7, 0); f.just.sub:SetJustifyH("LEFT")
  f.just:SetScript("OnEnter", function(s) if GameTooltip and s.link then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); pcall(GameTooltip.SetHyperlink, GameTooltip, s.link); GameTooltip:Show() end end)
  f.just:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  f.here = W.text(b, "GameFontHighlightSmall", "dim"); f.here:SetPoint("TOPLEFT", 0, -70); f.here:SetWidth(CW); f.here:SetJustifyH("LEFT"); f.here:SetWordWrap(false)
  -- 5.0.815 everything that can be caught in this zone: one strip per kind of water. What is under it sits on its own frame, which moves down by the height of the strips
  f.strips = {}
  f.low = CreateFrame("Frame", nil, b); f.low:SetPoint("TOPLEFT", 0, 0); f.low:SetSize(CW, 10); b = f.low
  -- lures
  f.lureLab = W.text(b, "GameFontDisableSmall", "dim"); f.lureLab:SetPoint("TOPLEFT", 0, -90); f.lureLab:SetText("LURE")
  f.lures = {}
  for i = 1, 4 do
    local c = chip(b, 20, "Interface\\Icons\\INV_Misc_Orb_03"); c:SetPoint("TOPLEFT", 34 + (i - 1) * 24, -86)
    c:SetScript("OnClick", function(s) if s.id and ns.FishButton then ns.FishButton.SetLure(s.id) end end)
    c:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    f.lures[i] = c
  end
  f.skip = chip(b, 20, "Interface\\Icons\\Spell_ChargeNegative")
  f.skip:SetScript("OnClick", function() if ns.FishButton then ns.FishButton.Skip(not ns.FishButton.Skipping()) end end)
  tip(f.skip, "Skip the lure", "Mentor will not put a lure on for you: Cast goes straight to casting. Click again to go back to automatic.")
  -- three number tiles
  local names = { "Catches", "Value", "Per hour" }
  local tips = { "Fish and other things caught from the water this session.", "What this session's catches are worth: the Auction House price when one is known, otherwise the vendor price.", "Value per hour of fishing. Shown after the first minute." }
  f.cells = {}
  local tw = (CW - 8) / 3
  for i = 1, 3 do
    local c = CreateFrame("Frame", nil, b); c:SetSize(tw, 36); c:SetPoint("TOPLEFT", (i - 1) * (tw + 4), -108); c:EnableMouse(true)
    c.bg = W.fill(c, "BACKGROUND", "inset"); c.bg:SetAllPoints()
    local tc = ({ { .45, .72, 1 }, { 1, .82, .3 }, { .38, .85, .42 } })[i]      -- catches blue, value gold, per hour green
    c.top = c:CreateTexture(nil, "ARTWORK"); c.top:SetPoint("TOPLEFT"); c.top:SetPoint("TOPRIGHT"); c.top:SetHeight(2); c.top:SetColorTexture(tc[1], tc[2], tc[3], .95)
    c.glow = c:CreateTexture(nil, "BACKGROUND", nil, 2); c.glow:SetPoint("TOPLEFT", 0, -2); c.glow:SetPoint("TOPRIGHT", 0, -2); c.glow:SetHeight(16); W.Grad(c.glow, "V", tc[1], tc[2], tc[3], 0, tc[1], tc[2], tc[3], .16)
    c.val = W.text(c, "GameFontNormal", "text"); c.val:SetPoint("TOP", 0, -3); c.val:SetWidth(tw - 2); c.val:SetWordWrap(false)
    c.lab = W.text(c, "GameFontDisableSmall", "dim"); c.lab:SetPoint("BOTTOM", 0, 3); c.lab:SetHeight(11); c.lab:SetText(names[i])
    tip(c, names[i], tips[i])
    f.cells[i] = c
  end
  -- column heads and the catch list
  f.heads = {}
  for i, hd in ipairs({ { "AH", "Auction House", "The Auction House price of one, from Auctionator or TSM when either is loaded. '-' when no price is known." }, { "V", "Vendor", "What one sells for to a vendor." }, { "Total", "Total", "Worth of all of them: the Auction House price when known, otherwise the vendor price." } }) do
    local h = CreateFrame("Frame", nil, b); h:SetSize(i == 3 and 66 or 54, 12); h:EnableMouse(true)
    h.t = W.text(h, "GameFontDisableSmall", "dim"); h.t:SetAllPoints(); h.t:SetJustifyH("RIGHT"); h.t:SetText(hd[1])
    h:SetPoint("TOPRIGHT", b, "TOPLEFT", CW - (i == 1 and 128 or i == 2 and 70 or 2), -145)
    tip(h, hd[2], hd[3])
    f.heads[i] = h
  end
  f.rows = {}
  for i = 1, MAXROWS do
    local r = CreateFrame("Frame", nil, b); r:SetSize(CW, RH - 1); r:SetPoint("TOPLEFT", 0, -158 - (i - 1) * RH); r:EnableMouse(true)
    r.zebra = W.fill(r, "BACKGROUND", "inset", (i % 2 == 0) and .6 or 0); r.zebra:SetAllPoints()
    r.meter = r:CreateTexture(nil, "BACKGROUND", nil, 2); r.meter:SetPoint("TOPLEFT", 0, -1); r.meter:SetPoint("BOTTOMLEFT", 0, 1); r.meter:SetWidth(1); W.Grad(r.meter, "H", 1, .82, .3, .26, 1, .82, .3, .05)      -- how much of the session's value this catch is
    r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(16, 16); r.icon:SetPoint("LEFT", 2, 0); r.icon:SetTexCoord(.07, .93, .07, .93)
    r.rim = r:CreateTexture(nil, "BORDER"); r.rim:SetPoint("TOPLEFT", r.icon, "TOPLEFT", -1, 1); r.rim:SetPoint("BOTTOMRIGHT", r.icon, "BOTTOMRIGHT", 1, -1)
    r.qty = r:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall"); r.qty:SetPoint("BOTTOMRIGHT", r.icon, "BOTTOMRIGHT", 3, -2)
    r.name = W.text(r, "GameFontHighlightSmall", "text"); r.name:SetPoint("LEFT", r.icon, "RIGHT", 5, 0); r.name:SetWidth(CW - 200); r.name:SetJustifyH("LEFT"); r.name:SetWordWrap(false)
    r.ah = W.text(r, "GameFontHighlightSmall", "dim"); r.ah:SetPoint("RIGHT", -128, 0); r.ah:SetWidth(54); r.ah:SetJustifyH("RIGHT")
    r.v = W.text(r, "GameFontHighlightSmall", "dim"); r.v:SetPoint("RIGHT", -70, 0); r.v:SetWidth(54); r.v:SetJustifyH("RIGHT")
    r.total = W.text(r, "GameFontHighlightSmall", "text"); r.total:SetPoint("RIGHT", -2, 0); r.total:SetWidth(66); r.total:SetJustifyH("RIGHT")
    r:SetScript("OnEnter", function(s) if GameTooltip and s.link then GameTooltip:SetOwner(s, "ANCHOR_LEFT"); pcall(GameTooltip.SetHyperlink, GameTooltip, s.link); GameTooltip:Show() end end)
    r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    f.rows[i] = r
  end
  f.none = W.text(b, "GameFontHighlightSmall", "dim"); f.none:SetText("Nothing caught yet.")
  f.foot = W.fill(b, "BACKGROUND", "inset"); f.foot:SetSize(CW, 24)
  f.footGlow = b:CreateTexture(nil, "BACKGROUND", nil, 2); f.footGlow:SetSize(CW * .7, 24); W.Grad(f.footGlow, "H", 1, .82, .3, .22, 1, .82, .3, 0)
  f.footEdge = b:CreateTexture(nil, "ARTWORK", nil, 1); f.footEdge:SetSize(3, 24); f.footEdge:SetColorTexture(1, .82, .3, .95)
  f.allLab = W.text(b, "GameFontNormal", "accent"); f.allLab:SetText("All combined")
  f.allVal = W.text(b, "GameFontNormal", "text")
  f.life = W.text(b, "GameFontHighlightSmall", "dim"); f.life:SetJustifyH("LEFT")
  f.newB = W.Button(b, "New session", function() if ns.FishLog then ns.FishLog.Reset() end end, 90, 18)
  tip(f.newB, "New session", "Starts a fresh count (catches, value, skill points). A new one also starts by itself after an hour without a catch. 'All sessions' keeps adding up for this character.")
  win = f; return f
end
local STRIP, TILE = 34, 30
local function strip(f, i)
  local s = f.strips[i]; if s then return s end
  s = CreateFrame("Frame", nil, f.body); s:SetSize(CW, STRIP - 2); s.bg = W.fill(s, "BACKGROUND", "inset"); s.bg:SetAllPoints()
  s.wash = s:CreateTexture(nil, "BACKGROUND", nil, 2); s.wash:SetPoint("TOPLEFT"); s.wash:SetPoint("BOTTOMLEFT"); s.wash:SetWidth(CW * .6)
  s.edge = s:CreateTexture(nil, "ARTWORK", nil, 1); s.edge:SetPoint("TOPLEFT"); s.edge:SetPoint("BOTTOMLEFT"); s.edge:SetWidth(3)
  s.a = W.text(s, "GameFontNormalSmall", "text"); s.a:SetPoint("TOPLEFT", 10, -2); s.a:SetWidth(84); s.a:SetJustifyH("LEFT"); s.a:SetWordWrap(false)
  s.b = W.text(s, "GameFontDisableSmall", "dim"); s.b:SetPoint("BOTTOMLEFT", 10, 2); s.b:SetWidth(84); s.b:SetJustifyH("LEFT"); s.b:SetWordWrap(false)
  s.t = {}; f.strips[i] = s; return s
end
local function tile(s, k)
  local t = s.t[k]; if t then return t end
  t = CreateFrame("Button", nil, s); t:SetSize(TILE, TILE - 2); t:SetPoint("LEFT", 98 + (k - 1) * (TILE + 8), 0)
  t.ic = t:CreateTexture(nil, "ARTWORK"); t.ic:SetAllPoints(); t.ic:SetTexCoord(.07, .93, .1, .9)
  t.rim = t:CreateTexture(nil, "BORDER"); t.rim:SetPoint("TOPLEFT", -1, 1); t.rim:SetPoint("BOTTOMRIGHT", 1, -1); t.rim:SetColorTexture(.35, .42, .55, .8)
  t.sh = t:CreateTexture(nil, "ARTWORK", nil, 3); t.sh:SetPoint("BOTTOMLEFT"); t.sh:SetPoint("BOTTOMRIGHT"); t.sh:SetHeight(14); W.Grad(t.sh, "V", 0, 0, 0, .9, 0, 0, 0, 0)
  t.n = t:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall"); t.n:SetPoint("BOTTOM", 1, 1)
  t.got = t:CreateTexture(nil, "OVERLAY"); t.got:SetSize(5, 5); t.got:SetPoint("TOPRIGHT", -1, -1); t.got:SetColorTexture(.35, .9, .45, 1)
  t:SetScript("OnEnter", function(x)
    local GT = _G.GameTooltip; if not GT then return end
    GT:SetOwner(x, "ANCHOR_RIGHT"); if not (x.id and pcall(GT.SetHyperlink, GT, "item:" .. x.id)) then GT:SetText(x.nm or "?", 1, 1, 1) end
    GT:AddLine(" ")
    if x.pct then GT:AddLine(("%s: about %d%% of catches"):format(x.water, x.pct), .55, .8, 1, true) else GT:AddLine("From a pool, or a rare catch", .55, .8, 1, true) end
    if x.count > 0 then GT:AddLine(("You caught %d in this zone (%d%% of %d)"):format(x.count, math.floor(x.count / math.max(1, x.all) * 100 + .5), x.all), .35, .9, .45, true) else GT:AddLine("You have not caught one in this zone yet", .7, .7, .75, true) end
    GT:Show()
  end)
  t:SetScript("OnLeave", function() if _G.GameTooltip then _G.GameTooltip:Hide() end end)
  s.t[k] = t; return t
end
local ids
-- -> the height the strips take
local function zoneFish(f, sk)
  local G, FL = ns.FishGuide, ns.FishLog; local n = 0
  local zone, sub = FL.Zone(), A.Str(A.Safe(_G.GetSubZoneText)); local j = FL.Session().just
  local list = S.Get("fishing", "zoneFish") ~= false and G and G.Waters and G.Waters(zone, sub, j and j.zone == zone and j.sub == sub and j.name or nil) or nil
  local mineC, all = FL.ZoneCaught()
  if list then
    local seen, more = {}, {}
    for _, w in ipairs(list) do for _, x in ipairs(w.fish) do seen[G.NAMES[x.id] or ""] = true end end
    if not ids then ids = {}; for id, nm in pairs(G.NAMES) do ids[nm] = id end end
    for nm, c in pairs(mineC) do if not seen[nm] and ids[nm] then more[#more + 1] = { id = ids[nm], c = c } end end
    table.sort(more, function(a, b) if a.c ~= b.c then return a.c > b.c end return a.id < b.id end)
    table.sort(list, function(a, b) return (a.here and 1 or 0) > (b.here and 1 or 0) end)
    if #more > 0 then list[#list + 1] = { label = "Also caught", fish = more, own = true } end
    for _, w in ipairs(list) do
      n = n + 1; local s = strip(f, n); s:ClearAllPoints(); s:SetPoint("TOPLEFT", 0, -88 - (n - 1) * STRIP)
      local r, g, b = .45, .5, .6; if w.here then r, g, b = .3, .75, 1 elseif w.own then r, g, b = .35, .85, .45 end
      s.edge:SetColorTexture(r, g, b, .95); W.Grad(s.wash, "H", r, g, b, w.here and .28 or .1, r, g, b, 0)
      s.a:SetText(w.label); local low = w.skill and sk and sk < w.skill
      s.b:SetText(w.own and "by you" or low and ("needs " .. w.skill) or w.here and #list > 1 and "you are here" or ("skill " .. w.skill)); if low then s.b:SetTextColor(1, .45, .35) else s.b:SetTextColor(ns.Theme.C("dim")) end
      for k = 1, 7 do
        local x = w.fish[k]
        if x then
          local t = tile(s, k); local nm = G.NAMES[x.id]; t.id, t.nm, t.pct, t.water, t.count, t.all = x.id, nm, x.pct, w.label, mineC[nm] or 0, all
          t.ic:SetTexture((ns.Api.Old.GetItemIcon and A.Safe(ns.Api.Old.GetItemIcon, x.id)) or "Interface\\Icons\\INV_Misc_Fish_02"); t.n:SetText(x.pct and (x.pct .. "%") or ("x" .. x.c)); t.got:SetShown(t.count > 0 and not w.own); if t.count > 0 then t.rim:SetColorTexture(.35, .9, .45, .9) else t.rim:SetColorTexture(.35, .42, .55, .8) end; t:SetAlpha((w.here or w.own) and 1 or .6); t:Show()
        elseif s.t[k] then s.t[k]:Hide() end
      end
      s:Show()
    end
  end
  for i = n + 1, #f.strips do f.strips[i]:Hide() end
  return n > 0 and n * STRIP + 2 or 0
end
-- a new area: the strips follow (only while the window is open)
ns.Ev.On("ZONE_CHANGED", "fishzone", function() if win and win:IsShown() then P.Paint() end end)
ns.Ev.On("ZONE_CHANGED_NEW_AREA", "fishzone", function() if win and win:IsShown() then P.Paint() end end)
local function wanted()
  local FB = ns.FishButton; if not (FB and FB.Knows()) then return false end
  return FB.Pole() or P.force
end
function P.Paint(force)
  if force then P.force = true end
  -- the panel holds secure buttons (cast, lure, weapons), so the game does not let it be shown, hidden or resized in combat: it is repainted when combat ends (the fishing button does that)
  if A.InCombat() then return end
  if not force and (S.Get("fishing", "panel") == false or not ns.Modules.IsOn("fishing") or not S.Get("fishing", "log")) then if win then win:Hide() end return end
  if not wanted() then if win then win:Hide() end return end
  local FB, FL = ns.FishButton, ns.FishLog
  if not FL then return end
  -- closed with the x: it stays closed (a catch, a bag change or a gear change does not open it again); the Show the log action or taking the pole out again brings it back
  local pole = FB.Pole()
  if force or (pole and not P.hadPole) then P.closed = nil end
  P.hadPole = pole
  if P.closed then if win then win:Hide() end return end
  local f = win or make()
  local sess = FL.Session()
  local total, rows, el, per, count = FL.Totals()
  local sk = tonumber(FB.Skill())
  local mx = sk and ((sk <= 75 and 75) or (sk <= 150 and 150) or (sk <= 225 and 225) or (sk <= 300 and 300) or 375)
  if sk and not sess.skill0 then sess.skill0 = sk end
  local combat = A.InCombat()
  if f.cast and not combat then
    f.cast:SetAttribute("macrotext", FB.CastMacro())
    local l = FB.Wanted(sk)
    f.lureB.ic:SetTexture(l and ((ns.Api.Old.GetItemIcon and A.Safe(ns.Api.Old.GetItemIcon, l[1])) or "Interface\\Icons\\INV_Misc_Orb_03") or "Interface\\Icons\\INV_Misc_Orb_03")
    f.lureB:SetAttribute("macrotext", l and ("/use item:" .. l[1] .. "\n/use 16") or "/stopmacro"); f.lureB.ic:SetDesaturated(l == nil); f.lureB:SetAlpha(l and 1 or .45)
    tip(f.lureB, "Put on a lure", l and (l[2] .. " (+" .. l[3] .. " skill)") or "No lure in your bags that your skill allows.", "ANCHOR_BOTTOM")
    local mac = FB.RestoreMacro()
    f.gearB:SetAttribute("macrotext", mac or "/stopmacro"); f.gearB:SetAlpha(mac and 1 or .45); f.gearB.ic:SetDesaturated(mac == nil)
    tip(f.gearB, "Put my weapons back", mac and "Equips what you held before the pole went on." or "Nothing to put back yet.", "ANCHOR_BOTTOM")
  end
  f.clock:SetText(sess.t0 and clock(el) or "")
  f.rank:SetText(("%s  |cffffffff%s|r%s"):format(rank(sk), sk and tostring(sk) or "?", mx and (" / " .. mx) or ""))
  local gain = (sk and sess.skill0) and (sk - sess.skill0) or 0
  f.gain:SetText(gain > 0 and ("+" .. gain .. " skill") or "")
  f.barFill:SetWidth(math.max(5, CW * ((mx and mx > 0 and sk) and math.min(1, sk / mx) or 0)))
  do local ar, ag, ab = ns.Theme.C("accent"); W.Grad(f.barFill, "H", ar * .55, ag * .55, ab * .55, 1, ar, ag, ab, 1) end
  local j = sess.just
  if j then
    local i = j.link and A.ItemInfo(j.link); local q = i and i.quality or 1
    local col = (ns.Api.Old.GetItemQualityColor and select(5, pcall(ns.Api.Old.GetItemQualityColor, q))) or "ffffffff"
    f.just.ic:SetTexture(j.icon or "Interface\\Icons\\INV_Misc_QuestionMark"); f.just.ic:SetDesaturated(false); f.just.ic:SetAlpha(1); f.just.ic:Show(); f.just.lab:Show(); f.just.link = j.link
    do local qc = _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[q]; local qr, qg, qb = .62, .66, .74; if type(qc) == "table" and q ~= 1 then qr, qg, qb = qc.r or qr, qc.g or qg, qc.b or qb end
      f.just.rim:SetColorTexture(qr, qg, qb, .9); f.just.rim:Show(); f.just.edge:SetColorTexture(qr, qg, qb, .95); f.just.edge:Show(); W.Grad(f.just.wash, "H", qr, qg, qb, .2, qr, qg, qb, 0); f.just.wash:Show() end
    f.just.name:SetText(("|c%s%s|r%s"):format(col, j.name, (j.qty or 1) > 1 and (" x" .. j.qty) or ""))
    f.just.sub:SetText((j.first and "|cffffd24dfirst catch!|r  " or "") .. (((j.ah or 0) > 0) and ("AH " .. coins(j.ah) .. "  ") or "") .. (((j.sell or 0) > 0) and ("V " .. coins(j.sell)) or "V -"))
  else f.just.ic:SetTexture("Interface\\Icons\\Trade_Fishing"); f.just.ic:SetDesaturated(true); f.just.ic:SetAlpha(.5); f.just.ic:Show(); f.just.rim:Hide(); f.just.lab:Hide(); f.just.edge:Hide(); f.just.wash:Hide(); f.just.link = nil; f.just.name:SetText("|cff9aa3b0Nothing caught yet|r"); f.just.sub:SetText("Your next catch shows here") end
  local dy = zoneFish(f, sk); f.low:ClearAllPoints(); f.low:SetPoint("TOPLEFT", 0, -dy)
  do local items, n = FL.ZoneCaught(); local bn, bc; for nm, c in pairs(items) do if not bc or c > bc then bn, bc = nm, c end end      -- the zone's name, and what you caught most of there
    if dy > 0 then f.here:SetText(("|cffe8eaf0%s|r%s"):format(FL.Zone() or "?", bc and ("   your catches: %s %d%% of %d"):format(bn, math.floor(bc / n * 100 + .5), n) or "")) else f.here:SetText(FL.Here()) end end
  local lures, want = FB.LureList(), FB.Wanted(sk)
  for i, c in ipairs(f.lures) do
    local l = lures[i]
    if l then
      c.id = l.id; c.ic:SetTexture(l.icon); c.n:SetText(tostring(l.n)); c.ic:SetDesaturated(not l.ok); c.sel:SetAlpha((want and want[1] == l.id and not FB.Skipping()) and .35 or 0); c:Show()
      tip(c, l.name, ("+%d skill, needs %d%s. Click to use this one."):format(l.bonus, l.needs, l.ok and "" or " (too high for you yet)"))
    else c:Hide() end
  end
  f.skip:ClearAllPoints(); f.skip:SetPoint("TOPLEFT", 34 + math.min(#lures, 4) * 24, -86); f.skip:SetAlpha(FB.Skipping() and 1 or .55); f.skip:SetShown(#lures > 0)
  if not f.noLure then f.noLure = W.text(f.body, "GameFontHighlightSmall", "dim"); f.noLure:SetPoint("LEFT", f.lureLab, "RIGHT", 8, 0); f.noLure:SetText("none in your bags") end
  f.noLure:SetShown(#lures == 0)
  f.cells[1].val:SetText(tostring(count or 0)); f.cells[2].val:SetText(coins(total)); f.cells[3].val:SetText(per and coins(per) or "-")
  local bestW, anyAH = 0, false; for _, d in ipairs(rows) do if (d.worth or 0) > bestW then bestW = d.worth end if (d.ah or 0) > 0 then anyAH = true end end      -- no Auction House price on any row: the AH column stays empty instead of a column of dashes
  local best = 0; for _, d in ipairs(rows) do if d.e.n > best then best = d.e.n end end
  local shown = 0
  for i, r in ipairs(f.rows) do
    local d = rows[i]
    if d then
      shown = shown + 1
      local info = d.e.link and A.ItemInfo(d.e.link); local col = (ns.Api.Old.GetItemQualityColor and select(5, pcall(ns.Api.Old.GetItemQualityColor, info and info.quality or 1))) or "ffffffff"
      r.icon:SetTexture(d.e.icon or "Interface\\Icons\\INV_Misc_QuestionMark"); r.qty:SetText(""); do local qc = _G.ITEM_QUALITY_COLORS and info and (info.quality or 1) ~= 1 and _G.ITEM_QUALITY_COLORS[info.quality]; if qc then r.rim:SetColorTexture(qc.r or .6, qc.g or .6, qc.b or .6, .9) else r.rim:SetColorTexture(.45, .5, .6, .7) end end
      r.name:SetText(("|c%s%s|r%s"):format(col, d.e.name, d.e.n > 1 and ("  |cff8c919bx" .. d.e.n .. "|r") or ""))      -- 5.0.797: the count sits after the name (it used to hang over the icon's corner)
      r.ah:SetText(d.ah > 0 and coins(d.ah) or (anyAH and "-" or "")); r.v:SetText(d.one > 0 and coins(d.one) or "-"); r.total:SetText(d.worth > 0 and coins(d.worth) or "-")
      r.meter:SetWidth(math.max(1, (CW - 2) * ((bestW > 0) and math.min(1, (d.worth or 0) / bestW) or 0))); r.meter:SetShown(bestW > 0 and (d.worth or 0) > 0)
      r.link = d.e.link; r:Show()
    else r:Hide() end
  end
  local y = 158 + shown * RH + 3      -- 5.0.390: nothing caught = no empty list line (the Just caught box already says it)
  f.none:ClearAllPoints(); f.none:SetPoint("TOPLEFT", 4, -160); f.none:SetShown(false)
  for i, h in ipairs(f.heads) do h:SetShown(shown > 0 and (i ~= 1 or anyAH)) end      -- 5.0.389: no AH / V / Total column heads over an empty list
  f.foot:ClearAllPoints(); f.foot:SetPoint("TOPLEFT", 0, -y); f.footGlow:ClearAllPoints(); f.footGlow:SetPoint("TOPLEFT", 0, -y); f.footEdge:ClearAllPoints(); f.footEdge:SetPoint("TOPLEFT", 0, -y)
  f.allLab:ClearAllPoints(); f.allLab:SetPoint("TOPLEFT", 10, -(y + 5)); f.allVal:ClearAllPoints(); f.allVal:SetPoint("LEFT", f.allLab, "RIGHT", 8, 0); f.allVal:SetText(coins(total))
  local life, all = FL.Life(); life, all = life or {}, all or {}
  f.life:ClearAllPoints(); f.life:SetPoint("TOPLEFT", 4, -(y + 30)); f.life:SetWidth(CW - 8); f.life:SetWordWrap(false); f.life:SetText(("All sessions: %d catches  "):format(tonumber(life.n) or 0) .. coins(life.worth or 0) .. ((tonumber(all.n) or 0) > (tonumber(life.n) or 0) and ("   |cff8c919bAll characters: %d|r"):format(all.n) or ""))
  f.newB:ClearAllPoints(); f.newB:SetPoint("TOPRIGHT", -3, -(y + 3))      -- on the All combined strip, so the totals line below has the whole width
  f.fullH = 32 + y + 50 + dy
  f:SetHeight(f.fullH)
  f:Show()
end
function P.Shown() return win ~= nil and win:IsShown() end
function P.Open() P.closed = nil; P.Paint(true) end
function P.Hide() P.force = nil; if win then win:Hide() end end
function P.Status() return ("fishing panel: %s, shown %s, Fishing known %s, pole equipped %s"):format(S.Get("fishing", "panel") ~= false and "on" or "off", tostring(win and win:IsShown() or false), tostring(ns.FishButton and ns.FishButton.Knows() or false), tostring(ns.FishButton and ns.FishButton.Pole() or false)) end
function P.Preview()
  ns.Preview.Show("fishing", "Fishing panel preview", function(p)
    p:Box(0, 0, 330, 150, .09, .09, .12, .96); p:Icon(6, 6, 22, "Interface\\Icons\\Trade_Fishing"); p:Text(34, 6, "Fishing   1h 21m", 1, 1, 1)
    p:Text(8, 34, "Journeyman 75 / 75        +18 skill", .9, .9, .95, 310); p:Text(8, 54, "Just caught: Raw Longjaw Mud Snapper", .8, .8, .85, 310)
    p:Text(8, 74, "57 catches    7s 12c value    5s 22c per hour", .7, .7, .75, 310); p:Text(8, 100, "Here: Raw Longjaw Mud Snapper 68%", .7, .7, .75, 310)
  end)
end
ns.Mark("Helpers/FishPanel")

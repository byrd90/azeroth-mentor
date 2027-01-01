-- Core/Dock: the movable dock: bug report and Lab test (Dev mode). Right-click the grip to hide it; /am5 dock brings it back.
local _, ns = ...
local K = {}
ns.Dock = K
ns.Feature("lab", { label = "Rotation Lab test", ready = false, note = "placeholder until the Lab is ported" })

function K.BugReport()
  local L = { "Azeroth Mentor 5 bug report  " .. tostring(ns.version) .. "  " .. ns.Game.label, "" }
  L[#L + 1] = ns.Debug.Header()
  L[#L + 1] = "== What I was doing / what went wrong (type here) =="; L[#L + 1] = ""; L[#L + 1] = ""
  L[#L + 1] = ns.Dev.Report(); L[#L + 1] = ""
  L[#L + 1] = "== Test marks =="; L[#L + 1] = ns.TestWin.Export()
  ns.TestWin.Copy(table.concat(L, "\n"))
end

function K.LabTest()
  local f = K.lab
  if not f then
    f = ns.Window.New({ key = "lab", title = "Rotation Lab test", w = 360, h = 150 })
    f.msg = ns.Window.text(f.body, "GameFontHighlight", "text"); f.msg:SetPoint("TOPLEFT", 0, 0); f.msg:SetWidth(340); f.msg:SetJustifyH("LEFT")
    f.msg:SetText("Coming soon. The Lab (recordings, statistics, rule audit, spell watch) moves in from 4.6 when its test marks are in. Until then mark what works in the test windows.")
    f.t = ns.Window.Button(f.body, "Open Lab test marks", function() ns.TestWin.Show("lab") end, 150, 22); f.t:SetPoint("BOTTOMLEFT", 0, 0)
    K.lab = f
  end
  f:Show(); f:Raise()
end

-- ---------- cards: one call gives a card its window options, tooltip, Minimal, line on/off and right-click snooze ----------
--   ns.Dock.Show("bags", { icon = path, title = "Bags", rows = { { type = "free", text = "12 slots free" } }, buttons = { { "Review", fn } }, cast = { label = "Summon Imp", spell = "Summon Imp" }, tip = "what it is", lineTypes = { { key = "free", label = "Free slots" } } })
ns.Settings.Define("dock", { { key = "mousenav", default = true, kind = "check", label = "Mouse 4 / 5", tip = "Mouse button 4 goes Back and button 5 goes Forward in the Mentor window, only while the pointer is over it (it takes those two buttons from the game for that time and gives them back when you move away). Not used in combat." }, { key = "chattile", default = true, kind = "check", label = "Chat tile", tip = "A tile on the dock that opens and closes the Claude chat. It appears once you have used the chat, and shows a ! when an answer is waiting.", section = "Dock" }, { key = "labtile", default = false, kind = "check", label = "Rotation Lab tile", tip = "A Rotation Lab tile on the dock (recording state, lab session card). Off by default; the Lab still opens from the menu.", section = "Dock" }, { key = "cardtips", default = false, kind = "check", label = "Card tooltips", tip = "A tooltip when you point at an open card (what it is, right-click to snooze). Off: cards stay clear of tooltips; dock icons keep theirs.", section = "Dock" }, { key = "hide46", default = true, kind = "check", label = "Hide the Azeroth Mentor 4.6 dock and cards", tip = "When 4.6 is installed too, its dock and cards would double what this dock shows. On: they stay hidden (4.6 itself is not changed).", section = "Dock" }, { key = "split", default = false, kind = "check", label = "Docks", tip = "Off: one dock holds every card, except the ones you move yourself. On: cards are sorted over Combat, Bags, World and the Mentor dock. Move any card: Shift+right-click its icon." },
  { key = "menu", default = true, kind = "check", label = "Menu", tip = "Right-click menu on dock icons. It shows the places that go with a card (repair, trainer, vendor and so on) with an arrow to the nearest one, and Snooze. On the Mentor icon it lists every place. Off: right-click snoozes right away.", section = "Dock" }, { key = "snoozeMins", default = 30, kind = "slider", min = 5, max = 240, step = 5, label = "Snooze", tip = "Snooze a card for (minutes). Right-click any card or its dock icon to snooze it.", section = "Dock" } })
local function plainTip(t) return tostring(t or "") end   -- colour codes are fine in a game tooltip
local function tipLine(t, icon)    -- a tooltip line keeps its colour codes; an item link becomes its [Name]; the line's icon goes in front
  if t ~= nil and ns.Api and ns.Api.IsSecret and ns.Api.IsSecret(t) then t = "?" end   -- a secret string cannot be searched or joined
  local okc, cleaned = pcall(function() return (tostring(t or ""):gsub("|H.-|h(.-)|h", "%1"):gsub("|T.-|t", "")) end)
  t = okc and cleaned or "?"
  if icon and icon ~= "" then t = "|T" .. tostring(icon) .. ":14:14:0:0:64:64:5:59:5:59|t " .. t end
  return t
end
local cards, order = {}, {}
local NODOCK = { setupoffer = true, lesson = true }
local function snoozeDb() local c = ns.Window.cfg("dock"); c.snooze = c.snooze or {}; return c.snooze end
function K.IsSnoozed(key) local t = snoozeDb()[key]; return type(t) == "number" and t > (time and time() or 0) end
-- what could not be done to a card in a fight, done when it is over: a spec to draw, or false to close it
local combatQ, combatHooked = {}, false
local function hookQueue()
  if combatHooked or not (ns.Ev and ns.Ev.On) then return end
  combatHooked = true
  ns.Ev.On("PLAYER_REGEN_ENABLED", "dockq", function()
    local q = combatQ; combatQ = {}
    for k, sp in pairs(q) do if sp then pcall(K.Show, k, sp) else local c = cards[k]; if c and c.win then pcall(c.win.Hide, c.win) end pcall(K.Layout) end end
  end)
end
-- 5.0.739: a card with a cast button is protected in a fight; closing it then was refused by the game and written down as an error each time. It closes when the fight ends.
local function hideWin(key, c)
  if not (c and c.win) then return end
  if not c.win:IsShown() then combatQ[key] = nil; return end      -- 5.0.753: already closed: the game refuses Hide() on a protected card in a fight even then, and wrote down every try
  if ns.Api.InCombat() and c.win.IsProtected and select(1, ns.Api.Safe(c.win.IsProtected, c.win)) then combatQ[key] = false; hookQueue(); return end
  combatQ[key] = nil; c.win:Hide()
end
function K.Snooze(key, mins)
  mins = mins or ns.Settings.Get("dock", "snoozeMins")
  snoozeDb()[key] = (time and time() or 0) + mins * 60
  hideWin(key, cards[key])
  K.Layout()
end
function K.IsOff(key) local c = ns.Window.cfg("card_" .. key); return c and c.off == true end
function K.OffCount() local n = 0; for _, key in ipairs(order) do if K.IsOff(key) then n = n + 1 end end return n end
function K.AllOn() for _, key in ipairs(order) do local c = ns.Window.cfg("card_" .. key); c.off = nil end K.Layout() end
function K.Unsnooze(key) snoozeDb()[key] = nil; K.Layout() end
local function fill(c)
  local spec, f = c.spec, c.win
  if f.SetFrameStrata then f:SetFrameStrata(spec.below and "LOW" or (ns.Window.forceTop or "HIGH")) end      -- 5.0.335: spec.below = the card sits under the game's own windows (the Stones icons were drawn over the talent window)
  local key = "card_" .. c.key
  if f.icon then if spec.icon then f.icon:SetTexture(spec.icon); f.icon:SetTexCoord(.08, .92, .08, .92); f.icon:Show() else f.icon:Hide() end end
  local tn = spec.tint
  if f.icon then if tn then f.icon:SetVertexColor(tn[1], tn[2], tn[3]) else f.icon:SetVertexColor(1, 1, 1) end end
  if f.chip then if tn then f.chip:SetColorTexture(tn[1], tn[2], tn[3], .35) else local r, g, b = ns.Theme.C("accent"); f.chip:SetColorTexture(r, g, b, .22) end end
  if f.hwash then local hc = tn or { ns.Theme.C("accent") }; ns.Window.Grad(f.hwash, "H", hc[1], hc[2], hc[3], .38, hc[1], hc[2], hc[3], 0); if f.hglow.SetVertexColor then f.hglow:SetVertexColor(hc[1], hc[2], hc[3], .75) end end
  if f.badgeTxt then if spec.badge then f.badgeTxt:SetText(tostring(spec.badge)); if tn then f.badgeTxt:SetTextColor(tn[1], tn[2], tn[3]) else f.badgeTxt:SetTextColor(1, .82, .3) end f.badgeTxt:Show() else f.badgeTxt:Hide() end end
  if f.badgeTxt and f.badgeBg then      -- Prism (3C): the count sits on a small tinted pill in the accent colour
    local on = spec.badge ~= nil and ns.Theme.Prism() ~= nil
    if on then local ar, ag, ab = ns.Theme.C("accent"); local pr, pg, pb = ns.Theme.C("head"); f.badgeBg:SetColorTexture(pr + (ar - pr) * .22, pg + (ag - pg) * .22, pb + (ab - pb) * .22, 1); f.badgeTxt:SetTextColor(ar, ag, ab)
      f.badgeBg:SetSize(math.max(18, math.ceil(tonumber(f.badgeTxt:GetStringWidth()) or 8) + 10), 18); f.badgeBg:Show() else f.badgeBg:Hide() end
  end
  f.title:SetText(spec.title or c.key)
  f.lineTypes = spec.lineTypes
  -- spec.fit: the card is as wide as its longest line (and its title and buttons), no wider, so nothing sits in an empty gap. The window's own Auto-fit option switches it off.
  local wRow = spec.w or 260
  if spec.fit and ns.Window.cfg(key).autofit ~= false then
    if not f.measure then f.measure = f.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); f.measure:SetWordWrap(false); f.measure:Hide() end
    local mx = 0
    for _, r in ipairs(spec.rows or {}) do
      if not r.type or ns.Window.LineOn(key, r.type) then
        f.measure:SetWidth(0); f.measure:SetText(r.text or "")
        local w = (tonumber(f.measure:GetStringWidth()) or 0) + (r.icon and 22 or 0) + 36 + (r.use and 46 or 0)
        if w > mx then mx = w end
      end
    end
    local tw = (tonumber(f.title:GetStringWidth()) or 40) + 44 + (spec.badge and 30 or 0) + (spec.headBtn and 30 or 0) + ((ns.DebugUI and ns.DebugUI()) and 26 or 0) + 80   -- 5.0.529: the note button of Debug mode (the ? beside the cogwheel) takes room too
    local bw = 0; for _, b in ipairs(spec.buttons or {}) do bw = bw + math.max(64, #tostring(b[1]) * 7 + 26) + 4 end
    wRow = math.max(200, math.min(560, math.ceil(math.max(mx, tw, bw + 12))))
    c.fitWidth = wRow
  else c.fitWidth = nil end
  -- spec.tiles = { { icon, col = { r, g, b } border, count, tip = { title, line, ... } }, ... }: a row of icon tiles like the dock, each with a coloured border (the Warlock stones card)
  local tilesH = 0
  local tl = {}; for _, t in ipairs(spec.tiles or {}) do if not t.type or ns.Window.LineOn(key, t.type) then tl[#tl + 1] = t end end      -- a tile follows the card's line switches too
  if #tl > 0 then
    f.tiles = f.tiles or {}
    local sz, gap = spec.tileSize or 40, 6
    for i, t in ipairs(tl) do
      local b = f.tiles[i]
      if not b then
        b = CreateFrame("Frame", nil, f.body); b:EnableMouse(true)
        b.edge = b:CreateTexture(nil, "BACKGROUND"); b.edge:SetAllPoints()
        b.bg = b:CreateTexture(nil, "BORDER"); b.bg:SetPoint("TOPLEFT", 2, -2); b.bg:SetPoint("BOTTOMRIGHT", -2, 2); b.bg:SetColorTexture(.07, .07, .09, 1)
        b.ico = b:CreateTexture(nil, "ARTWORK"); b.ico:SetPoint("TOPLEFT", 4, -4); b.ico:SetPoint("BOTTOMRIGHT", -4, 4); b.ico:SetTexCoord(.07, .93, .07, .93)
        b.cnt = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal"); b.cnt:SetPoint("BOTTOMRIGHT", -4, 4)
        b:SetScript("OnEnter", function(x) if GameTooltip and x.tipLines then GameTooltip:SetOwner(x, "ANCHOR_RIGHT"); for j, l in ipairs(x.tipLines) do if j == 1 then GameTooltip:SetText(l) else GameTooltip:AddLine(l, .9, .9, .9, true) end end GameTooltip:Show() end end)
        b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        f.tiles[i] = b
      end
      b:SetSize(sz, sz); b:ClearAllPoints(); b:SetPoint("TOPLEFT", (i - 1) * (sz + gap), 0)
      local col = t.col or { .35, .35, .4 }; b.edge:SetColorTexture(col[1], col[2], col[3], 1)
      b.ico:SetTexture(t.icon); b.cnt:SetText(t.count ~= nil and tostring(t.count) or ""); b.tipLines = t.tip; b:Show()
    end
    for i = #tl + 1, #f.tiles do f.tiles[i]:Hide() end
    tilesH = sz + 8
    c.tileW = #tl * (sz + gap) - gap + 16      -- 5.0.661: a card of icons is as wide as its icons now, not as wide as it was the first time it opened
  else c.tileW = nil; if f.tiles then for _, b in ipairs(f.tiles) do b:Hide() end end end
  local n, ty = 0, tilesH      -- ty: height used so far (a row that wraps gets taller, so lines never overlap)
  for _, r in ipairs(spec.rows or {}) do
    if not r.type or ns.Window.LineOn(key, r.type) then
      n = n + 1
      local fs = f.rows[n]
      if not fs then fs = ns.Window.text(f.body, "GameFontHighlightSmall", "text"); fs:SetJustifyH("LEFT"); f.rows[n] = fs end
      local ix = r.icon and 22 or 0      -- a row may carry an item/spell icon (r.icon) at its left
      fs:ClearAllPoints(); fs:SetPoint("TOPLEFT", 6 + ix, -ty - 3); fs:SetWidth(math.max(wRow, (tonumber(f.body:GetWidth()) or 0) + 6) - 36 - ix - (r.use and 46 or 0)); fs:SetWordWrap(true); fs:SetText(r.text or ""); fs:Show()
      local rh = math.max(r.icon and 24 or 18, math.ceil(tonumber(fs:GetStringHeight()) or 12) + 7)
      f.rowIco = f.rowIco or {}
      local ic = f.rowIco[n]; if not ic then ic = f.body:CreateTexture(nil, "ARTWORK"); ic:SetSize(18, 18); f.rowIco[n] = ic end
      if r.icon then ic:ClearAllPoints(); ic:SetPoint("TOPLEFT", 4, -ty - math.floor((rh - 2 - 18) / 2)); ic:SetTexture(r.icon); ic:SetTexCoord(.07, .93, .07, .93); ic:Show() else ic:Hide() end
      -- 5.0.771: a soft glow in the accent colour behind a row's picture
      f.rowGlow = f.rowGlow or {}
      local gl = f.rowGlow[n]; if not gl then gl = f.body:CreateTexture(nil, "ARTWORK", nil, -1); gl:SetTexture("Interface\\Buttons\\UI-ActionButton-Border"); if gl.SetBlendMode then gl:SetBlendMode("ADD") end gl:SetSize(36, 36); f.rowGlow[n] = gl end
      if r.icon then gl:ClearAllPoints(); gl:SetPoint("CENTER", ic, "CENTER"); local gr, gg, gb = ns.Theme.C("accent"); if gl.SetVertexColor then gl:SetVertexColor(gr, gg, gb, .55) end gl:Show() else gl:Hide() end
      -- a row may carry r.use = item id: ns.DockUse (the Boosts companion) puts a Use button and a clickable icon on it (out of combat; a secure button cannot change in a fight)
      if r.use and r.icon and ns.DockUse and not ns.Api.InCombat() then ns.DockUse(f, n, r, ty, rh)
      elseif not ns.Api.InCombat() then for _, pool in ipairs({ f.rowUse or {}, f.rowUse2 or {} }) do if pool[n] then pool[n]:Hide() end end end
      if not r.tip and spec.tip and not r.click then r.tip = { tostring(spec.title or key), spec.tip } end      -- 5.0.385: a row with no tooltip of its own shows what the card is for
      if r.tip and ns.DockRowTip then ns.DockRowTip(f, n, r, ty, rh) elseif f.rowTip and f.rowTip[n] then f.rowTip[n]:Hide() end      -- a row with r.tip = { title, line, ... } shows it on hover (ns.DockRowTip lives in the card's own folder)
      -- a row may carry r.click (a function): the whole line is a button (left click runs it, right click still snoozes the card), r.clickTip is its tooltip
      f.rowClick = f.rowClick or {}
      local cb = f.rowClick[n]
      if r.click then
        if not cb then
          cb = CreateFrame("Button", nil, f.body); cb:RegisterForClicks("AnyUp")
          cb.hl = cb:CreateTexture(nil, "HIGHLIGHT"); cb.hl:SetAllPoints(); cb.hl:SetColorTexture(1, 1, 1, .08)
          cb:SetScript("OnClick", function(s, btn) if btn == "RightButton" then K.Snooze(key) elseif s.fn then s.fn() end end)
          cb:SetScript("OnEnter", function(s)
            if not (GameTooltip and (s.tipText or s.link)) then return end
            GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
            -- 5.0.253: a row that carries an item link shows the item itself (icon, stats, Mentor's lines), then what a click does
            if s.link and pcall(GameTooltip.SetHyperlink, GameTooltip, s.link) then
              if s.tipText then GameTooltip:AddLine(" "); GameTooltip:AddLine(s.tipText, .6, 1, .7, true) end
            else GameTooltip:SetText(s.tipText or "", 1, 1, 1, 1, true) end
            GameTooltip:Show()
          end)
          cb:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
          f.rowClick[n] = cb
        end
        cb.fn, cb.tipText, cb.link = r.click, r.clickTip, (type(r.link) == "string" and r.link:find("|Hitem:", 1, true)) and r.link or nil
        cb:ClearAllPoints(); cb:SetPoint("TOPLEFT", 0, -ty); cb:SetPoint("TOPRIGHT", 0, -ty); cb:SetHeight(rh - 2); cb:SetFrameLevel(f.body:GetFrameLevel() + 6); cb:Show()
      elseif cb then cb:Hide() end
      local sb = f.strips[n]; if not sb then sb = ns.Window.fill(f.body, "BACKGROUND", "btn", nil, "field"); f.strips[n] = sb end      -- Prism: 8 px rounded rows (3C)
      sb:ClearAllPoints(); sb:SetPoint("TOPLEFT", 0, -ty); sb:SetPoint("TOPRIGHT", 0, -ty); sb:SetHeight(rh - 2); sb:Show()
      ty = ty + rh
    end
  end
  for i = n + 1, #f.rows do local x = f.rows[i]; if x then x:Hide() end end
  for i = n + 1, #(f.rowIco or {}) do local x = f.rowIco[i]; if x then x:Hide() end end
  for i = n + 1, #(f.rowGlow or {}) do local x = f.rowGlow[i]; if x then x:Hide() end end
  if not ns.Api.InCombat() then for _, pool in ipairs({ f.rowUse or {}, f.rowUse2 or {} }) do for i = n + 1, #pool do local x = pool[i]; if x then x:Hide() end end end end
  for i = n + 1, #(f.rowTip or {}) do local x = f.rowTip[i]; if x then x:Hide() end end
  for i = n + 1, #(f.rowClick or {}) do local x = f.rowClick[i]; if x then x:Hide() end end
  for i = n + 1, #f.strips do f.strips[i]:Hide() end
  -- a card may carry one cast button (spec.cast = { label, spell }): the first button, with a secure spell button laid over it, so a click casts the spell
  local bl = {}
  if spec.cast then bl[1] = { spec.cast.label or spec.cast.spell, function() end } end
  for _, b in ipairs(spec.buttons or {}) do bl[#bl + 1] = b end
  for i, b in ipairs(f.btns) do
    local bs = bl[i]
    if bs then b:SetWidth(400); b:SetLabel(bs[1]); b.tipLine = type(bs[3]) == "string" and bs[3] or nil; b.primary = (i == 1) or nil; b.paint(b, b.hot); b:SetScript("OnClick", function() bs[2]() end); b:Show() else b:Hide() end
  end
  do local x = 0       -- buttons sized to their text, side by side
    for _, b in ipairs(f.btns) do
      if b:IsShown() then local tw = (b.text and b.text.GetStringWidth and tonumber(b.text:GetStringWidth())) or 0; if tw <= 0 then tw = #tostring(b.text:GetText() or "") * 6.5 end
        local bw = math.max(64, math.ceil(tw) + 26); b:SetWidth(bw); b:ClearAllPoints(); b:SetPoint("BOTTOMLEFT", x, 0); x = x + bw + 4 end
    end
  end
  if not ns.Api.InCombat() then   -- a secure button can only change out of combat; the card refills when the fight ends
    if spec.cast and (spec.cast.spell or spec.cast.item) then
      local sb = f.castBtn
      if not sb then
        local ok, nb = pcall(CreateFrame, "Button", nil, f.body, "SecureActionButtonTemplate")
        if ok and nb then
          sb = nb; sb:RegisterForClicks("AnyUp", "AnyDown"); sb:SetAttribute("type", "spell")
          sb:SetScript("OnEnter", function() local b1 = f.btns[1]; b1.hot = true; b1.paint(b1, true) end)
          sb:SetScript("OnLeave", function() local b1 = f.btns[1]; b1.hot = nil; b1.paint(b1, nil) end)
          f.castBtn = sb
        end
      end
      if sb then sb:SetAttribute("type", spec.cast.item and "item" or "spell"); sb:SetAttribute("spell", spec.cast.spell); sb:SetAttribute("item", spec.cast.item); sb:SetAttribute("unit", spec.cast.unit); sb:ClearAllPoints(); sb:SetAllPoints(f.btns[1]); sb:SetFrameLevel(f.btns[1]:GetFrameLevel() + 2); sb:Show() end
    elseif f.castBtn then f.castBtn:Hide() end
  end
  if f.paintEdge and f.edge then f.paintEdge(f.edge) end      -- spec.edge = { r, g, b }: a coloured border while something is not met
  if f.hbtn then      -- spec.headBtn = { icon, tip, fn }: an icon button in the title bar
    local hb = spec.headBtn
    if hb then f.hbtn.tex:SetTexture(hb.icon); f.hbtn.tipText = hb.tip; f.hbtn.fn = hb.fn; f.hbtn:Show() else f.hbtn:Hide() end
    if f.PlaceFb then f.PlaceFb() end
  end
  f.fullH = 40 + ty + ((#bl > 0) and 30 or 0)
  do      -- Minimal strip: the icons of the card's lines (only lines that are switched on), small, side by side
    local ms = rawget(f, "mstrip"); if not ms then ms = CreateFrame("Frame", nil, f); ms:SetSize(240, 22); ms.t = {}; f.mstrip = ms end
    local k = 0
    for _, r in ipairs(spec.rows or {}) do
      if r.icon and (not r.type or ns.Window.LineOn(key, r.type)) and k < 12 then
        k = k + 1; local tx = ms.t[k]; if not tx then tx = ms:CreateTexture(nil, "ARTWORK"); tx:SetSize(20, 20); ms.t[k] = tx end
        tx:ClearAllPoints(); tx:SetPoint("LEFT", (k - 1) * 23, 0); tx:SetTexture(r.icon); tx:SetTexCoord(.07, .93, .07, .93); tx:Show()
      end
    end
    for i = k + 1, #ms.t do ms.t[i]:Hide() end
    ms.has = k > 0; ms:SetWidth(math.max(24, k * 23))
  end
  f:Apply()
end
function K.State(key)
  local c = cards[key]; if not c then return "no card has been shown under this key yet (nothing called Dock.Show)" end
  return ("card exists, off=%s, snoozed=%s, closed with x=%s (saved %s), window=%s, shown=%s"):format(tostring(K.IsOff(key)), tostring(K.IsSnoozed(key)), tostring(c.dismissed), tostring(ns.Window.cfg("card_" .. key).closedSig), tostring(c.win ~= nil), tostring(c.win and c.win.IsShown and c.win:IsShown()))
end
-- First run: the Welcome card goes first and every other card waits until it is answered (Not now, closed, or the setup finished / closed), then they come in two at a time.
local hold, heldSpec, heldOrder = nil, {}, {}
local function held(key)
  if key == "setupoffer" or hold == false then return false end
  if hold == nil then
    local m = AzerothMentor5DB and AzerothMentor5DB.m; local su = m and m.setup
    hold = (ns.Modules.IsOn("setup") and not (type(su) == "table" and (su.done or su.offered))) and true or false
  end
  return hold
end
function K.Hold() if hold == nil then hold = true end end
function K.ReleaseHold()
  if hold ~= true then return end
  hold = false
  local list = heldOrder; heldOrder = {}
  local function step(i)
    for n = i, math.min(i + 1, #list) do local k = list[n]; local sp = heldSpec[k]; heldSpec[k] = nil; if sp then K.Show(k, sp) end end
    if i + 2 <= #list then ns.Sched.After(4, function() step(i + 2) end) end
  end
  if #list > 0 then ns.Sched.After(1.5, function() step(1) end) end
end
-- 5.0.563: a card that sits in a stack with a secure button (the Stones icons, the drink button) is protected in a fight: the game refuses to move, resize or show it and logged hundreds of blocked actions.
-- Such a card waits: the newest content is kept and drawn once the fight is over.
function K.Show(key, spec)
  local cc = cards[key]
  if cc and cc.win and ns.Api.InCombat() and cc.win.IsProtected and select(1, ns.Api.Safe(cc.win.IsProtected, cc.win)) then
    combatQ[key] = spec
    hookQueue()
    return
  end
  if not spec.force and held(key) then if not heldSpec[key] then heldOrder[#heldOrder + 1] = key end heldSpec[key] = spec; return end
  local c = cards[key]
  if not c then c = { key = key }; cards[key] = c; order[#order + 1] = key end
  c.spec = spec
  if K.IsOff(key) then hideWin(key, c) K.Layout(); return end   -- switched off in the card's own options (the dock cog brings every card back)
  -- closed with the x: it stays closed, new content or not; only its dock tile, K.Hide or a forced show (an action button) bring it back
  local sig = {}; for _, r in ipairs(spec.rows or {}) do sig[#sig + 1] = (ns.Api.IsSecret(r.text) and "?") or tostring(r.text) end; sig = table.concat(sig, "\n")
  c.sig = sig
  local saved = ns.Window.cfg("card_" .. key)
  if spec.force then c.dismissed = nil; saved.closedSig = nil end
  if c.dismissed == nil and saved.closedSig ~= nil then c.dismissed = true end   -- closed in an earlier session and nothing new on it: it stays in the dock after a reload
  if c.dismissed then K.Layout(); return end
  c.dismissed = nil; saved.closedSig = nil
  if K.IsSnoozed(key) then K.Layout(); return end
  if not c.win then
    local W = ns.Window
    local f = W.New({ key = "card_" .. key, title = spec.title or key, w = spec.w or 260, h = 80, noesc = true })
    f.rows, f.btns, f.strips = {}, {}, {}
    f.extraOpts = { { label = function() return "Show this card: On (click = off)" end, click = function() W.cfg("card_" .. key).off = true; f:Hide(); K.Layout(); if ns.Say then ns.Say("That card is off. Turn every card back on with the dock's cog (Cards off).") end end } }
    f.extraOpts[#f.extraOpts + 1] = { label = function() local x = W.cfg("shell").xpins; return (x and x["card:" .. key]) and "Pinned (click = unpin)" or "Pin to the Pinned page" end, click = function() local sc = W.cfg("shell"); sc.xpins = sc.xpins or {}; sc.xpins["card:" .. key] = (not sc.xpins["card:" .. key]) or nil; if ns.Loaded.ui and ns.Shell.win and ns.Shell.win:IsShown() then ns.Shell.Layout() end end }
    f.paintEdge = function(t)
      local e = c.spec and c.spec.edge
      if e then t:SetColorTexture(e[1], e[2], e[3], .95); return end
      local r, g, b = ns.Theme.C("accent"); if ns.Theme.Prism() then t:SetColorTexture(ns.Theme.C("line")) else t:SetColorTexture(r, g, b, .5) end
    end
    ns.Theme.Watch(f.edge, f.paintEdge)
    f.fitW = function()
      if c.tileW and not c.fitWidth then return W.cfg("card_" .. key).notitle and (c.tileW + 18) or math.max(150, c.tileW) end      -- + 18: room for the small cog beside the last icon
      return c.fitWidth
    end
    f.hbtn = W.Button(f.head, "", function(s) if s.fn then s.fn() end end, 26, 18); f.hbtn:SetPoint("RIGHT", f.opt, "LEFT", -4, 0); f.hbtn.flat = true
    f.hbtn.tex = f.hbtn:CreateTexture(nil, "OVERLAY"); f.hbtn.tex:SetSize(14, 14); f.hbtn.tex:SetPoint("CENTER"); f.hbtn.tex:SetTexCoord(.07, .93, .07, .93); f.hbtn:Hide()
    f.hbtn:HookScript("OnEnter", function(s) if GameTooltip and s.tipText then GameTooltip:SetOwner(s, "ANCHOR_BOTTOM"); GameTooltip:SetText(s.tipText); GameTooltip:Show() end end)
    f.hbtn:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)   -- the card takes your accent: its line and its title bar (Prism: the quiet hairline of the mock-up)
    ns.Theme.Watch(f.headBg, function(t) if ns.Theme.Prism() then t:SetColorTexture(ns.Theme.C("head")); return end local r, g, b = ns.Theme.C("panel"); local ar, ag, ab = ns.Theme.C("accent"); t:SetColorTexture(r + (ar - r) * .2, g + (ag - g) * .2, b + (ab - b) * .2, 1) end)
    f.chip = ns.Window.fill(f.head, "BACKGROUND", "accent", .22); f.chip:SetSize(22, 22); f.chip:SetPoint("LEFT", 5, 0)      -- 5.0.551: one plain square, not the seven-piece rounded shape (its corner pieces showed as green arcs round the icon)
    f.icon = f.head:CreateTexture(nil, "ARTWORK"); f.icon:SetSize(16, 16); f.icon:SetPoint("CENTER", f.chip, "CENTER"); f.title:ClearAllPoints(); f.title:SetPoint("LEFT", 32, 0)
    -- 5.0.771: the title bar has a wash of the card's colour fading out to the right, and a soft glow behind its picture
    f.hwash = f.head:CreateTexture(nil, "BORDER"); f.hwash:SetPoint("TOPLEFT", 1, -1); f.hwash:SetPoint("BOTTOMLEFT", 1, 1); f.hwash:SetWidth(180)
    f.hglow = f.head:CreateTexture(nil, "ARTWORK", nil, -1); f.hglow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border"); if f.hglow.SetBlendMode then f.hglow:SetBlendMode("ADD") end f.hglow:SetSize(44, 44); f.hglow:SetPoint("CENTER", f.chip, "CENTER")
    f.badgeTxt = f.head:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); f.badgeTxt:SetPoint("LEFT", f.title, "RIGHT", 6, 0); f.badgeTxt:Hide()
    f.badgeBg = ns.Window.RTex(f.head, "ARTWORK", nil, "small"); f.badgeBg:SetPoint("CENTER", f.badgeTxt, "CENTER", 0, 0); f.badgeBg:Hide()
    for i = 1, 3 do local b = W.Button(f.body, "", nil, 80, 24); b.noIcon = true; b.fontAdd = 1; b:SetPoint("BOTTOMLEFT", (i - 1) * 84, 0); f.btns[i] = b end      -- roomy, no little icon (it smeared), a label one size bigger
    f:HookScript("OnEnter", function(s) if GameTooltip and ns.Settings.Get("dock", "cardtips") then GameTooltip:SetOwner(s, "ANCHOR_TOP"); GameTooltip:SetText(c.spec.title or key); local sp = c.spec; if sp.tipFn then local ok, ls = pcall(sp.tipFn, _G.IsShiftKeyDown and _G.IsShiftKeyDown()); if ok and type(ls) == "table" then for _, l in ipairs(ls) do if type(l) == "table" then GameTooltip:AddLine(tipLine(l.text, l.icon), 1, 1, 1, true) else GameTooltip:AddLine(plainTip(l), 1, 1, 1, true) end end end elseif sp.tip then GameTooltip:AddLine(sp.tip, 1, 1, 1, true) end GameTooltip:AddLine("Right-click to snooze.", .7, .7, .7); ns.Window.Skin(GameTooltip); GameTooltip:Show() end end)
    f:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    f:SetScript("OnMouseUp", function(_, btn) if btn == "RightButton" then K.Snooze(key) end end)
    f.close:HookScript("OnEnter", function(s)      -- what the x does, and where the card can be switched off
      if not GameTooltip then return end
      GameTooltip:SetOwner(s, "ANCHOR_BOTTOM"); GameTooltip:SetText("Close")
      if NODOCK[key] or (c.spec and c.spec.nodock) then GameTooltip:AddLine("Closes this card. It is not kept in the dock.", 1, 1, 1, true)
      else GameTooltip:AddLine("Puts this card in the dock. Click its icon there to open it again.", 1, 1, 1, true) end
      GameTooltip:AddLine("To turn this card off for good, open its cogwheel and press Show this card.", .7, .75, .85, true)
      ns.Window.Skin(GameTooltip); GameTooltip:Show()
    end)
    f.close:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    f.close:HookScript("OnClick", function() c.dismissed = true; W.cfg("card_" .. key).closedSig = "1"; if key == "setupoffer" then K.ReleaseHold() end end)
    f:HookScript("OnHide", function() K.Layout(); if ns.Stack then ns.Stack.Update() end end)      -- however a card closes (x, snooze, off), its icon is in the dock at once
    c.win = f
  end
  fill(c); c.win:Show(); c.win:Raise(); K.Layout()
  if spec.stack ~= false and ns.Load("stack") then ns.Stack.Update(c.win, key) end
  if _G.C_Timer and _G.C_Timer.After then
    local function crisp() if c.win and c.win:IsShown() and not (ns.Api.InCombat() and c.win.IsProtected and select(1, ns.Api.Safe(c.win.IsProtected, c.win))) then ns.Window.PixelSnap(c.win) end end
    _G.C_Timer.After(0, crisp); _G.C_Timer.After(0.4, crisp)      -- once the card has its final place and size: whole pixels, crisp text
  end
end
function K.Reopen(key) local c = cards[key]; if not (c and c.spec) then return false end c.dismissed = nil; ns.Window.cfg("card_" .. key).closedSig = nil; K.Unsnooze(key); c.spec.force = true; K.Show(key, c.spec); c.spec.force = nil; return true end   -- a dock tile click always opens the card, even one closed with the x
-- The old card calls used by the Lab (ns.Cards:Show / Close / specs) go to this dock, so the lab session and other lab cards appear in 5.0 too.
ns.Cards = ns.Cards or { specs = {}, docked = {}, RefreshDock = function() end,
  Show = function(self, sp) self.specs[sp.key] = sp; K.Show(sp.key, { nobadge = sp.key == "labsession" or sp.nobadge, title = sp.title, icon = sp.icon, rows = sp.rows, buttons = sp.buttons, w = sp.w or 300, badge = sp.badge }) end,
  Close = function(self, key) self.specs[key] = nil; K.Hide(key) end }
function K.Hide(key) local c = cards[key]; if c then c.dismissed = nil end hideWin(key, c) K.Layout() end
function K.Remove(key) local c = cards[key]; if c then c.dismissed = nil; c.spec = nil; hideWin(key, c) end K.Layout() end   -- the reason for the card is gone: no window and no dock tile
function K.Refresh()
  for _, key in ipairs(order) do local c = cards[key]
    if c and c.win and c.win:IsShown() then
      if ns.Api.InCombat() and c.win.IsProtected and select(1, ns.Api.Safe(c.win.IsProtected, c.win)) then if combatQ[key] == nil and c.spec then combatQ[key] = c.spec; hookQueue() end else fill(c) end
    end
  end
end
function K.Cards() return order end
function K.Lines(key) local c = cards[key]; return c and c.spec and c.spec.lineTypes or nil end   -- the line types a card can show or hide (each has its own on/off)
function K.Info(key) local c = cards[key]; if not c then return nil end return (c.spec and c.spec.title) or key, c.spec and c.spec.icon, c.win end
function K.SetOff(key, off) local c = ns.Window.cfg("card_" .. key); c.off = off and true or nil; local k = cards[key]; if off then hideWin(key, k) K.Layout() elseif k and k.spec then K.Show(key, k.spec) end end

-- ---------- the dock bar (3C Prism): the Mentor mark first, then a tile for every card that is hidden or snoozed, then the cog ----------
local MARK = "Interface\\AddOns\\AzerothMentor5\\Core\\mark.tga"
local CORNER = { right = "TOPLEFT", down = "TOPLEFT", left = "TOPRIGHT", up = "BOTTOMLEFT" }
local DIRS = { "right", "left", "down", "up" }
local SIZES = { { "Small", 26 }, { "Medium", 32 }, { "Large", 40 } }
local function dcfg() return ns.Window.cfg("dock") end
local PRE = { { "Row", "right", 32, nil, nil }, { "Column", "down", 32, nil, nil }, { "Compact", "right", 26, 2, true }, { "Roomy", "right", 40, 8, nil }, { "Grid", "right", 32, nil, nil, 4 } }   -- dock presets: name, opens, icon size, gap, no title

local function fcfg(f) return f and f.am5cfg and f.am5cfg() or dcfg() end      -- each dock keeps its own look and place
local function dir(c) local d = (c or dcfg()).dir; return CORNER[d] and d or "right" end
local function isz(c) local n = tonumber((c or dcfg()).iconSz); return n and math.max(20, math.min(48, n)) or 32 end
-- ---------- 5.0.807: more than one dock. Cards are split over docks that belong together; any card can be moved to any dock, docks can be added, named and removed ----------
local DEF_DOCKS = { { id = "combat", name = "Combat" }, { id = "bags", name = "Bags" }, { id = "world", name = "World" } }
local DEF_OF = {}
for id, str in pairs({
  combat = "stones manacoach eatbar petcare pet dpet demon reagents partybuffs partytarget partyup coachtarget combatrecap enemyplayer nemesis revive unitstats checks boosts sleepbag pvpzone deadvice groupwins dungeoninfo",
  bags = "bags bagslots sell lootcard openall gearstatus upgequip upgrades vendorshop vendorlookup buyplan supply worthzone gem mail mailexpire mailknown mailwarn altitems wanted share",
  world = "questpick questwait smartfp smartrare rarecard travel gatherturn fishlog craft trainer levelup talents" }) do for k in str:gmatch("%S+") do DEF_OF[k] = id end end
function K.Docks() local c = dcfg(); return type(c.docks) == "table" and c.docks or DEF_DOCKS end
local function dockById(id) for _, d in ipairs(K.Docks()) do if d.id == id then return d end end end
local function cardKey(key) return (tostring(key):gsub("^craft_.*", "craft")) end
function K.DockOf(key)
  local c = dcfg(); local split = ns.Settings.Get("dock", "split") == true      -- 5.0.813: one dock by default; a card you moved yourself keeps its dock either way
  key = cardKey(key)
  local w = type(c.where) == "table" and c.where[key] or (split and DEF_OF[key]) or nil
  return (w and w ~= "main" and dockById(w)) and w or "main"
end
function K.MoveCard(key, id) local c = dcfg(); c.where = type(c.where) == "table" and c.where or {}; c.where[cardKey(key)] = id; K.Layout() end
local function ownDocks() local c = dcfg(); if type(c.docks) ~= "table" then c.docks = {}; for i, d in ipairs(DEF_DOCKS) do c.docks[i] = { id = d.id, name = d.name } end end return c.docks end
function K.AddDock(name)
  local t = ownDocks(); local n = 1; while dockById("d" .. n) do n = n + 1 end
  t[#t + 1] = { id = "d" .. n, name = name or ("Dock " .. (#t + 2)) }; return t[#t].id
end
function K.RemoveDock(id) local t = ownDocks(); for i, d in ipairs(t) do if d.id == id then table.remove(t, i); break end end K.Layout() end      -- its cards go back to the Mentor dock
function K.RenameDock(id, name) name = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", ""):sub(1, 16); if name == "" then return end ownDocks(); local d = dockById(id); if d then d.name = name end K.Layout() end
function K.ResetDocks() local c = dcfg(); c.docks, c.where = nil, nil; ns.Settings.Set("dock", "split", false); for id, fr in pairs(K.docks or {}) do if id ~= "main" then local fc = fr.am5cfg(); fc.cx, fc.cy = nil, nil end end K.Layout() end
function K.DockStatus()
  local c, t = dcfg(), {}
  for _, d in ipairs(K.Docks()) do local fr = K.docks and K.docks[d.id]; t[#t + 1] = ("%s (%s%s)"):format(d.name, fr and fr:IsShown() and "shown" or "empty", fr and fr.am5cfg().cx and ", moved" or "") end
  local n = 0; for _ in pairs(type(c.where) == "table" and c.where or {}) do n = n + 1 end
  return ("Docks: %s | extra docks: %s | cards you moved: %d"):format(ns.Settings.Get("dock", "split") == false and "one bar" or "split", #t > 0 and table.concat(t, ", ") or "none", n)
end
function K.DockName(id) if id == "main" then return "Mentor" end local d = dockById(id); return d and d.name or "Mentor" end
function K.CycleCard(key)      -- to the next dock in order: Mentor, then each extra dock
  local ids = { "main" }; for _, d in ipairs(K.Docks()) do ids[#ids + 1] = d.id end
  local here, n = K.DockOf(key), 1; for i, id in ipairs(ids) do if id == here then n = i end end
  K.MoveCard(key, ids[n % #ids + 1])
end
function K.DockReport()
  local L = { "Docks check, Azeroth Mentor " .. tostring(ns.version or ""), K.DockStatus(), "" }
  for _, key in ipairs(K.Cards()) do local t = K.Info(key); L[#L + 1] = ("%-14s %-28s -> %s%s"):format(tostring(key), tostring(t or ""), K.DockName(K.DockOf(key)), K.IsOff(key) and " (card off)" or "") end
  return table.concat(L, "\n")
end
-- the Move menu: every dock but the one the card is on, and New dock
local function moveRows(key)
  local here, rows = K.DockOf(key), {}
  local function row(id, name) if id ~= here then rows[#rows + 1] = { name, "Interface\\Icons\\INV_Misc_Bag_08", function() K.MoveCard(key, id) end, "Moves this card to the " .. name .. " dock." } end end
  row("main", "Mentor"); for _, d in ipairs(K.Docks()) do row(d.id, d.name) end
  rows[#rows + 1] = { "New dock", "Interface\\Icons\\INV_Misc_Bag_10", function() K.MoveCard(key, K.AddDock()) end, "Makes a new dock and puts this card on it. Name it in its cog options." }
  return rows
end
local function moveMenu(tile, key, title) if ns.Places and ns.Places.DockMenu then ns.Places.DockMenu(tile, "Move " .. tostring(title or ""), {}, moveRows(key)) end end
local function moveRow(tile, key, title) return { "Move", "Interface\\Icons\\INV_Misc_Bag_08", function() ns.Sched.After(.05, function() moveMenu(tile, key, title) end) end, "Moves this card to another dock." } end
-- cards that never get a dock tile: closing them is final (the welcome offer and the short tips)
local function plain(t) if t ~= nil and ns.Api and ns.Api.IsSecret and ns.Api.IsSecret(t) then return "?" end t = tostring(t or ""):gsub("|H.-|h(.-)|h", "%1"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""); return t end   -- an item link becomes its [Name]
local function place(f)
  f = f or K.frame; if not f or f.am5moving then return end
  local c = fcfg(f)
  local sc = tonumber(c.scale) or 1
  f:ClearAllPoints()
  if type(c.cx) == "number" and type(c.cy) == "number" then f:SetPoint(CORNER[dir(c)], UIParent, "BOTTOMLEFT", c.cx / sc, c.cy / sc)
  elseif f ~= K.frame then      -- an extra dock you have not moved sits under the Mentor dock (beside it when that one is a column)
    local md = dir()
    if md == "down" or md == "up" then f:SetPoint("TOPLEFT", K.frame, "TOPRIGHT", 4 + (f.am5off or 0), 0) else f:SetPoint("TOPLEFT", K.frame, "BOTTOMLEFT", 0, -4 - (f.am5off or 0)) end
  else
    local w, h = UIParent:GetWidth(), UIParent:GetHeight()
    if type(w) == "number" and type(h) == "number" then f:SetPoint(CORNER[dir(c)], UIParent, "BOTTOMLEFT", (w / 2 - 110) / sc, (h - 30) / sc) else f:SetPoint("TOP", UIParent, "TOP", 0, -30) end
  end
end
local function saveCorner(newDir, f)
  f = f or K.frame; local c = fcfg(f)
  local l, r, t, b, sc = f:GetLeft(), f:GetRight(), f:GetTop(), f:GetBottom(), tonumber(c.scale) or 1
  c.dir = newDir or dir(c)
  if type(l) == "number" and type(r) == "number" and type(t) == "number" and type(b) == "number" then
    local k = CORNER[c.dir]
    c.cx = (k == "TOPRIGHT" and r or l) * sc; c.cy = (k == "BOTTOMLEFT" and b or t) * sc
  end
end
-- 5.0.487: the dock keeps the spot you gave it. If anything moved it away from the saved corner (another addon's layout, a screen or scale change, a reload of the UI), it goes back.
local function drifted(f)
  f = f or K.frame; local c = fcfg(f)
  if not f or type(c.cx) ~= "number" or type(c.cy) ~= "number" or f.am5moving then return false end
  local sc = tonumber(c.scale) or 1
  local l, r, t, b = f:GetLeft(), f:GetRight(), f:GetTop(), f:GetBottom()
  if type(l) ~= "number" or type(r) ~= "number" or type(t) ~= "number" or type(b) ~= "number" then return false end
  local k = CORNER[dir(c)]
  local x = (k == "TOPRIGHT" and r or l) * sc; local y = (k == "BOTTOMLEFT" and b or t) * sc
  return math.abs(x - c.cx) > 3 or math.abs(y - c.cy) > 3
end
K.Drifted = drifted
local function tileTip(b)
  if not GameTooltip then return end
  GameTooltip:SetOwner(b, "ANCHOR_BOTTOM"); GameTooltip:SetText(b.title or "")
  if not dcfg().short then for _, ln in ipairs(b.lines or {}) do GameTooltip:AddLine(ln, 1, 1, 1, true) end end
  local gapN, hintN
  if b.hint then GameTooltip:AddLine(" "); gapN = GameTooltip:NumLines(); GameTooltip:AddLine(b.hint, .6, .62, .68, true); hintN = GameTooltip:NumLines() end
  ns.Window.Skin(GameTooltip); GameTooltip:Show()
  -- the hint is fine print: a thin gap above it and small type (the dock tooltips stay short)
  local function small(i, size) local fs = i and _G["GameTooltipTextLeft" .. i]; if fs and fs.GetFont then local face, _, fl = fs:GetFont(); if face then fs:SetFont(face, size, fl) end end end
  if hintN then small(gapN, 3); small(hintN, 8); GameTooltip:Show() end
end
-- 5.0.727: right-click on a dock icon opens a small menu with the places that go with that card (arrow to the nearest one) and Snooze. A card without places snoozes right away.
local FIND = { gearstatus = "repair", supply = "supply repair inn", bags = "vendor bank", bagslots = "vendor bank", sell = "vendor", vendorshop = "vendor", worthzone = "vendor", buyplan = "vendor", trainer = "trainer", levelup = "trainer", reagents = "supply",
  eatbar = "supply inn", manacoach = "supply inn", petcare = "supply stable", pet = "stable", mail = "mail", mailknown = "mail", mailwarn = "mail", altitems = "mail bank", wanted = "auction mail", smartfp = "flight", pvpzone = "battle", deadvice = "spirit", gem = "auction" }
local ALL = "repair vendor supply trainer prof bank inn mail flight auction"
local function kindsOf(str) local t = {}; for k in str:gmatch("%a+") do t[#t + 1] = k end return t end
local function menuOn() return ns.Settings.Get("dock", "menu") ~= false end
local function snoozeRow(fn) local m = tostring(ns.Settings.Get("dock", "snoozeMins")); return { "Snooze", "Interface\\Icons\\Spell_Nature_Sleep", fn, "Puts it away for " .. m .. " minutes.", m .. " min" } end
local function tile(f, n)
  local b = f.it[n]; if b then return b end
  b = CreateFrame("Button", nil, f); b:RegisterForClicks("LeftButtonUp", "RightButtonUp"); b:RegisterForDrag("LeftButton")
  b.edge = ns.Window.fill(b, "BACKGROUND", "accent", 0, "dock", { plus = 1 }); b.edge:SetAllPoints()      -- Prism: rounded 9 px tiles (square in the other themes)
  b.bg = ns.Window.fill(b, "BORDER", "btn", nil, "dock"); b.bg:SetPoint("TOPLEFT", 1, -1); b.bg:SetPoint("BOTTOMRIGHT", -1, 1)
  b.tex = b:CreateTexture(nil, "ARTWORK")
  -- 5.0.797 look: a glass shine over the top of each tile and a dark ring behind the count, so tiles read as buttons and a count never melts into its icon
  b.shine = b:CreateTexture(nil, "OVERLAY", nil, -2); b.shine:SetBlendMode("ADD"); b.shine:SetPoint("TOPLEFT", 3, -3); b.shine:SetPoint("TOPRIGHT", -3, -3); ns.Window.Grad(b.shine, "V", 1, 1, 1, 0, 1, 1, 1, .26)
  b.shade = b:CreateTexture(nil, "OVERLAY", nil, -3); b.shade:SetPoint("BOTTOMLEFT", 3, 3); b.shade:SetPoint("BOTTOMRIGHT", -3, 3); ns.Window.Grad(b.shade, "V", 0, 0, 0, .45, 0, 0, 0, 0)
  b.bdr = ns.Window.RTex(b, "ARTWORK", 6, "pill"); b.bdr:SetColorTexture(0, 0, 0, 0)
  b.bd = ns.Window.RTex(b, "ARTWORK", 7, "pill");      -- above the icon, under the count text
  b.bd:SetColorTexture(0, 0, 0, 0); b.bd:SetSize(15, 13); b.bd:SetPoint("BOTTOM", b, "BOTTOM", 0, 3)
  b.bt = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.bt:SetPoint("CENTER", b.bd, "CENTER"); b.bt:SetTextColor(1, 1, 1)
  b.bt.am5keep = true      -- the badge picks its own font (below)
  do local face = (_G.GameFontHighlightSmall and _G.GameFontHighlightSmall:GetFont()) or _G.STANDARD_TEXT_FONT; if face then b.bt:SetFont(face, 11, "OUTLINE") end end   -- white outlined text on a dark tag: crisp on any icon
  b:SetScript("OnEnter", function(s) s.hot = true; local r, g, bl = ns.Theme.C("btnHot"); s.bg:SetColorTexture(r, g, bl, 1); tileTip(s); if n == 1 and f == K.frame and ns.Modules.IsOn("launcher") then ns.Launcher.Trigger(s) end end)
  b:SetScript("OnLeave", function(s) s.hot = nil; if s.paintBg then s.paintBg(s) end if GameTooltip then GameTooltip:Hide() end end)
  b:SetScript("OnClick", function(s, btn) if btn == "RightButton" then if s.onRight then s.onRight(s) end elseif s.onClick then s.onClick(s) end end)
  b:SetScript("OnDragStart", function() if not fcfg(f).locked then f.am5moving = true; f:StartMoving() end end)
  b:SetScript("OnDragStop", function() f:StopMovingOrSizing(); f.am5moving = nil; saveCorner(nil, f); place(f) end)
  f.it[n] = b; return b
end
-- 5.0.812: an extra dock starts with the Mentor dock's look (icon size, spacing, scale, title bar, background), so they all have the same height. It came with a title strip and bigger icons.
-- Copied once, and only where that dock has no setting of its own; after that each dock is yours to change. force = copy everything again (Match in the options)
local LOOK = { "iconSz", "gap", "scale", "alpha", "notitle", "nobg", "noborder", "mini", "icons" }
local function matchLook(fc, force)
  if fc.matched and not force then return end
  local m = dcfg(); fc.matched = true
  for _, k in ipairs(LOOK) do if force or fc[k] == nil then fc[k] = m[k] end end
  if force then fc.preset, fc.cols = nil, nil end
end
function K.MatchDocks() for _, d in ipairs(K.Docks()) do matchLook(ns.Window.cfg("dock_" .. d.id), true) end K.Layout() end
-- draws one dock: its tiles, title strip, size and look, from that dock's own settings
local function draw(f, list, c)
  f:SetScale(tonumber(c.scale) or 1); f:SetAlpha(tonumber(c.alpha) or 1)
  local sz, gap, d = isz(c), tonumber(c.gap) or 5, dir(c)
  local vert = (d == "down" or d == "up")
  local cols = (not vert) and tonumber(c.cols) or nil   -- Grid preset: rows of this many tiles
  f.it = f.it or {}
  local th = c.notitle and 0 or 14          -- the title strip above the tiles (Title bar in the ... options)
  for i, it in ipairs(list) do
    local b = tile(f, i)
    local w = it.cog and math.floor(sz * .75) or sz
    b:SetSize(w, sz); b:ClearAllPoints()
    local off = 5 + (cols and (i - 1) % cols or (i - 1)) * (sz + gap); local ro = cols and math.floor((i - 1) / cols) * (sz + gap) or 0
    if d == "right" then b:SetPoint("TOPLEFT", off, -5 - th - ro) elseif d == "left" then b:SetPoint("TOPRIGHT", -off, -5 - th - ro) elseif d == "down" then b:SetPoint("TOPLEFT", 5, -off - th) else b:SetPoint("BOTTOMLEFT", 5, off) end
    b.title, b.lines, b.hint, b.onClick, b.onRight = it.title, it.lines, it.hint, it.onClick, it.onRight
    b.tex:ClearAllPoints()
    if it.mark then
      b.tex:SetPoint("TOPLEFT", 4, -4); b.tex:SetPoint("BOTTOMRIGHT", -4, 4); b.tex:SetTexture(MARK); b.tex:SetTexCoord(0, 1, 0, 1)
      ns.Theme.Watch(b.tex, function(t) t:SetVertexColor(ns.Theme.C("accent")) end)
      b.paintBg = function(s) local r, g, bl = ns.Theme.C("accent"); local pr, pg, pb = ns.Theme.C("panel"); s.bg:SetColorTexture(pr + (r - pr) * .25, pg + (g - pg) * .25, pb + (bl - pb) * .25, 1); s.edge:SetColorTexture(r, g, bl, .9) end
      ns.Theme.Watch(b.bg, function() b.paintBg(b) end)
      b.tex:SetAlpha(1)
    elseif it.cog then
      b.tex:SetPoint("CENTER"); b.tex:SetSize(14, 14); b.tex:SetTexture("Interface\\Buttons\\UI-OptionsButton"); b.tex:SetTexCoord(0, 1, 0, 1); b.tex:SetVertexColor(.75, .77, .85); b.tex:SetAlpha(1)
      b.paintBg = function(s) s.bg:SetColorTexture(0, 0, 0, 0); s.edge:SetColorTexture(0, 0, 0, 0) end
    else
      b.tex:SetPoint("TOPLEFT", 3, -3); b.tex:SetPoint("BOTTOMRIGHT", -3, 3); b.tex:SetTexture(it.icon); b.tex:SetTexCoord(.1, .9, .1, .9); if it.tint then b.tex:SetVertexColor(it.tint[1], it.tint[2], it.tint[3]) else b.tex:SetVertexColor(1, 1, 1) end b.tex:SetAlpha(it.dim and .4 or 1)
      b.paintBg = function(s)   -- the Home tile look: a faint accent tint with a hairline outline (a snoozed card is dimmer)
        local r, g, bl = ns.Theme.C("accent"); local pr, pg, pb = ns.Theme.C("panel"); local k = it.dim and .04 or .09
        local al = it.alert      -- a card that needs you (Stones: something missing): the tile glows in that colour, with a solid outline
        if al then s.bg:SetColorTexture(pr + (al[1] - pr) * .38, pg + (al[2] - pg) * .38, pb + (al[3] - pb) * .38, 1); s.edge:SetColorTexture(al[1], al[2], al[3], 1); return end
        s.bg:SetColorTexture(pr + (r - pr) * k, pg + (g - pg) * k, pb + (bl - pb) * k, 1); s.edge:SetColorTexture(pr + (r - pr) * k * 3, pg + (g - pg) * k * 3, pb + (bl - pb) * k * 3, 1) end
    end
    b.paintBg(b)
    b.shine:SetHeight(math.max(4, math.floor(sz * .42))); b.shade:SetHeight(math.max(3, math.floor(sz * .3))); b.shine:SetShown(not it.cog and not it.mark); b.shade:SetShown(not it.cog and not it.mark); b.shine:SetAlpha(it.dim and .4 or 1)
    -- 5.0.778: a tile with something to tell (a count, or a card that needs you) is lit from below in its colour
    do
      local lc = it.alert or ((it.badge ~= nil and not it.dim) and { ns.Theme.C("accent") }) or nil
      if lc and not b.lift then b.lift = b:CreateTexture(nil, "OVERLAY", nil, -1); b.lift:SetBlendMode("ADD"); b.lift:SetPoint("BOTTOMLEFT", 2, 2); b.lift:SetPoint("BOTTOMRIGHT", -2, 2) end
      if b.lift then
        if lc then b.lift:SetHeight(math.max(6, math.floor((tonumber(b:GetHeight()) or 28) * .6))); ns.Window.Grad(b.lift, "V", lc[1], lc[2], lc[3], it.alert and .5 or .32, lc[1], lc[2], lc[3], 0); b.lift:Show() else b.lift:Hide() end
      end
    end
    local bd = it.badge and tostring(it.badge) or nil
    b.bd:SetShown(bd ~= nil); b.bt:SetShown(bd ~= nil); b.bdr:SetShown(bd ~= nil and ns.Theme.Prism() and true or false)
    if bd then   -- the badge is a small tag inside the bottom edge of the tile, as wide as its text, so a word like REC or PvP never spills over the icon
      b.bt:SetText(bd); b.bt:SetShown(not dcfg().bdot)
      local tw = math.ceil(tonumber(b.bt:GetStringWidth()) or 12)
      local bw = math.max(14, math.min(w - 4, tw + 6)); bw = math.ceil(bw / 2) * 2   -- an even width keeps the tag centred on whole pixels
      b.bd:SetSize(dcfg().bdot and 8 or bw, dcfg().bdot and 8 or 14)
      b.bt:ClearAllPoints(); b.bt:SetPoint("CENTER", b.bd, "CENTER", 0, 0)
      b.bd:ClearAllPoints()
      if ns.Theme.Prism() then      -- 3A: a count badge sits on the tile's top-right corner: solid accent, dark bold text
        b.bd:SetPoint("TOPRIGHT", b, "TOPRIGHT", 3, 3); b.bd:SetColorTexture(ns.Theme.C("accent"))
        if ns.Fonts then ns.Fonts.Set(b.bt, "bold", 9, "") end; b.bt:SetTextColor(ns.Theme.C("onAccent"))
        local bw2, bh2 = dcfg().bdot and 8 or math.max(13, math.min(w, math.ceil(tonumber(b.bt:GetStringWidth()) or 8) + 7)), dcfg().bdot and 8 or 13
        b.bd:SetSize(bw2, bh2)
        b.bdr:ClearAllPoints(); b.bdr:SetPoint("CENTER", b.bd, "CENTER"); b.bdr:SetSize(bw2 + 3, bh2 + 3); do local pr, pg, pb = ns.Theme.C("panel"); b.bdr:SetColorTexture(pr * .55, pg * .55, pb * .55, 1) end
      else
        b.bd:SetPoint("BOTTOM", b, "BOTTOM", 0, 3); b.bd:SetColorTexture(0, 0, 0, 0); b.bt:SetTextColor(1, 1, 1)
        local face = (_G.GameFontHighlightSmall and _G.GameFontHighlightSmall:GetFont()) or _G.STANDARD_TEXT_FONT; if face then b.bt:SetFont(face, 11, "OUTLINE") end
      end
    end
    b:Show()
  end
  for i = #list + 1, #f.it do f.it[i]:Hide() end
  local len = 10 + (cols and math.min(#list, cols) or #list) * (sz + gap) - gap - ((not cols) and list[#list].cog and (sz - math.floor(sz * .75)) or 0)
  local gridH = cols and (math.ceil(#list / cols) - 1) * (sz + gap) or 0
  if not f.cap then f.cap = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); f.cap:SetPoint("TOPLEFT", 6, -3); ns.Theme.Watch(f.cap, function(t) t:SetTextColor(ns.Theme.C("accent")) end) end
  f.cap:SetShown(th > 0); f.cap:SetText(f.capText or "Azeroth Mentor"); if (tonumber(f.cap:GetStringWidth()) or 80) + 12 > (vert and sz + 10 or len) then f.cap:SetText(f.capText and f.capText:sub(1, 3) or "AM") end
  local W0 = vert and sz + 10 or len
  if vert then f:SetSize(math.max(W0, th > 0 and 36 or 0), len + th) else f:SetSize(len, sz + 10 + th + gridH) end
  local dc = c; f.edge:SetShown(not dc.noborder); f.bg:SetShown(not dc.nobg)
  -- 5.0.797 look: a soft shine across the top of the bar, an accent glow line along its bottom, and thin dividers that set the Mentor mark and the cog apart from the cards
  if f.gloss then
    local ar, ag, ab = ns.Theme.C("accent")
    f.gloss:SetShown(not dc.nobg); f.gloss:SetHeight(math.max(6, math.floor((tonumber(f:GetHeight()) or 40) * .45)))
    local half = math.max(8, math.ceil(((tonumber(f:GetWidth()) or 100) - 20) / 2))
    f.glowL:SetWidth(half); f.glowR:SetWidth(half); ns.Window.Grad(f.glowL, "H", ar, ag, ab, 0, ar, ag, ab, .85); ns.Window.Grad(f.glowR, "H", ar, ag, ab, .85, ar, ag, ab, 0)
    f.glowL:SetShown(not dc.nobg); f.glowR:SetShown(not dc.nobg)
    local flat = f == K.frame and (d == "right" or d == "left") and not cols and #list >= 3
    local lr, lg, lb = ns.Theme.C("line")
    for n, dv in ipairs(f.divs) do
      dv:SetShown(flat); dv:SetColorTexture(lr + (ar - lr) * .5, lg + (ag - lg) * .5, lb + (ab - lb) * .5, .8); dv:SetSize(1, math.max(8, sz - 10)); dv:ClearAllPoints()
      local x = (n == 1) and (5 + sz + gap / 2) or (5 + (#list - 1) * (sz + gap) - gap / 2)
      if d == "right" then dv:SetPoint("TOPLEFT", math.floor(x), -5 - th - 5) else dv:SetPoint("TOPRIGHT", -math.floor(x), -5 - th - 5) end
    end
  end      -- Background and Border in the ... options
end
-- 4.6 (if its Lua is loaded) draws MentorNextDock and MentorNextCard_*: hidden and kept hidden.
local lastSweep = 0
local function keepHidden(fr) if not fr.am5hid then fr.am5hid = true; fr:HookScript("OnShow", function(x) if ns.Settings.Get("dock", "hide46") then x:Hide() end end) end if ns.Settings.Get("dock", "hide46") then fr:Hide() end end
function K.HideOld(force)
  local t = ns.Api.Now(); if not force and t - lastSweep < 10 then return end
  lastSweep = t
  pcall(function()
    local d = _G["Mentor" .. "Next" .. "Dock"]; if d and d.HookScript then keepHidden(d) end
    local fr = d and _G.EnumerateFrames and EnumerateFrames()
    local n = 0
    while fr and n < 20000 do
      n = n + 1
      local nm = fr.GetName and ns.Api.Str(ns.Api.Safe(fr.GetName, fr))      -- 5.0.636: read safely (a protected frame can refuse or answer with a hidden value)
      if type(nm) == "string" and nm:sub(1, 15) == ("Mentor" .. "Next" .. "Card_") and fr.HookScript then keepHidden(fr) end
      fr = EnumerateFrames(fr)
    end
  end)
end
function K.Layout()
  K.HideOld()
  local f = K.frame; if not f then return end
  local c = dcfg()
  if c.hidden then f:Hide() else f:Show() end
  local list, per = {}, {}
  local function L(key) local id = K.DockOf(key); if id == "main" then return list end per[id] = per[id] or {}; return per[id] end
  -- 1. the Mentor mark: it opens the window; right-click hides the dock
  list[#list + 1] = { mark = true, title = "Azeroth Mentor " .. tostring(ns.version or ""), lines = { "Opens Azeroth Mentor." }, hint = "Click: open. Drag: move the dock. Right-click: " .. (menuOn() and "find a place, or hide the dock." or "hide the dock (/am5 dock brings it back)."),
    onClick = function() ns.Shell.Toggle() end, onRight = function(s)
      local function hide() c.hidden = true; K.Layout() end
      if menuOn() then ns.Places.DockMenu(s, "Find", kindsOf(ALL), { { "Hide", "Interface\\Icons\\Spell_Nature_Invisibilty", hide, "Hides the dock. /am5 dock brings it back." } }) else hide() end
    end }
  if not c.mini then
    if ns.DevUI and ns.DevUI() then list[#list + 1] = { icon = "Interface\\Icons\\INV_Misc_Note_06", title = "Bug report", lines = { "Opens one text with the version, errors, dev report and your test marks. Click, Ctrl+A, Ctrl+C." }, onClick = function() K.BugReport() end } end
    local ch = AzerothMentor5DB and AzerothMentor5DB.chat      -- 5.0.731: opens the Claude chat; only for someone who has used it (it needs the helper on the PC)
    if ch and ch.log and #ch.log > 0 and ns.Modules.IsOn("chat") and ns.Settings.Get("dock", "chattile") ~= false then
      list[#list + 1] = { icon = "Interface\\Icons\\INV_Letter_15", title = "Chat", lines = { ch.unread and "A new answer is waiting." or "Opens the Claude chat." }, badge = ch.unread and "!" or nil, hint = "Click: open or close the chat.",
        onClick = function() if ns.Modules.Load("chat") and ns.Chat then ns.Chat.Toggle(); K.Layout() end end }
    end
    if not ns.Settings.Get("dock", "labtile") then
    elseif ns.Modules.IsOn("lab") then
      local rec = ns.Lab and ns.Lab.Recording and ns.Lab.Recording()
      list[#list + 1] = { icon = "Interface\\Icons\\INV_Misc_Spyglass_02", title = "Rotation Lab", lines = ns.Lab and ns.Lab.Tip and ns.Lab.Tip() or { rec and "A test is running: fights are being measured." or "Opens the Rotation Lab: tests, recordings, rules learned." }, badge = rec and "REC" or nil, tint = rec and { 1, .45, .45 } or nil,
        hint = "Click: the lab session card (or the Lab when there is none). Right-click: start or stop the test.",
        onClick = function()
          local lc = cards.labsession
          if lc and lc.spec and not K.IsOff("labsession") then K.Reopen("labsession")
          elseif ns.Modules.Load("lab") and ns.Lab then ns.Lab.Open() end
        end, onRight = function() if ns.Modules.Load("lab") and ns.Lab then ns.Lab.Toggle() end end }
    elseif ns.FeatureOn("lab") then list[#list + 1] = { icon = "Interface\\Icons\\INV_Misc_Spyglass_02", title = "Rotation Lab test", lines = { "Dev mode only. Switch the Rotation Lab module on to use it." }, onClick = function() K.LabTest() end } end
  end
  -- 2. one tile per card that is hidden or snoozed: click shows it, right-click snoozes it
  local grp
  for _, key in ipairs(order) do
    local cd = cards[key]
    if cd and cd.spec and not NODOCK[key] and not cd.spec.nodock and not K.IsOff(key) and not (cd.win and cd.win:IsShown()) and not (key == "labsession" and ns.Modules.IsOn("lab")) then   -- the Lab tile is the lab session card's tile too
      local sp, snz = cd.spec, K.IsSnoozed(key)
      if key:find("^craft_") then      -- 5.0.325: every profession card shares ONE Professions tile; its tooltip splits them, a click opens them all
        local g = grp or { icon = sp.icon, keys = {}, lines = {}, n = 0, snz = true }; grp = g
        g.keys[#g.keys + 1] = key; g.snz = g.snz and snz
        g.lines[#g.lines + 1] = "|cffffd060" .. plain(sp.title or key) .. "|r"
        for i, r in ipairs(sp.rows or {}) do if i > 4 then g.lines[#g.lines + 1] = ("  + %d more"):format(#sp.rows - 4); break end g.lines[#g.lines + 1] = "  " .. tipLine(r.text, r.icon) end
        g.n = g.n + #(sp.rows or {})
      else
      local lines = {}
      for i, r in ipairs(sp.rows or {}) do if i > 10 then lines[#lines + 1] = ("+ %d more"):format(#sp.rows - 10); break end lines[#lines + 1] = tipLine(r.text, r.icon) end   -- colours and the line's icon stay in the tooltip
      if sp.tipFn then local okf, tl = pcall(sp.tipFn, false); if okf and type(tl) == "table" then lines = {}; for i, l in ipairs(tl) do if i > 8 then break end if type(l) == "table" then lines[#lines + 1] = tipLine(l.text, l.icon) else lines[#lines + 1] = tipLine(l) end end end end
      if #lines == 0 and sp.tip then lines[1] = sp.tip end
      local LL = L(key)
      LL[#LL + 1] = { icon = sp.icon or "Interface\\Icons\\INV_Misc_QuestionMark", title = plain(sp.title or key), lines = lines, dim = snz, tint = sp.tint, alert = (not snz) and sp.alert or nil, badge = (c.badges ~= false and not c.mini) and (sp.badge or ((not sp.nobadge) and (#(sp.rows or {}) > 1) and #sp.rows) or nil) or nil,
        hint = (FIND[key] and menuOn()) and ((snz and "Snoozed. Click to wake it." or "Click: show.") .. " Right-click: find a place, snooze, or move it to another dock.") or (snz and "Snoozed. Click to wake it. Right-click: snooze again." or ("Click: show. Right-click: snooze " .. tostring(ns.Settings.Get("dock", "snoozeMins")) .. " min.")) .. " Shift+right-click: move it to another dock.",
        onClick = function() K.Reopen(key) end, onRight = function(s)
          if _G.IsShiftKeyDown and _G.IsShiftKeyDown() then moveMenu(s, key, plain(sp.title or key))
          elseif FIND[key] and menuOn() then ns.Places.DockMenu(s, plain(sp.title or key), kindsOf(FIND[key]), { snoozeRow(function() K.Snooze(key) end), moveRow(s, key, plain(sp.title or key)) }) else K.Snooze(key) end
        end }
      end
    end
  end
  if grp then
    local keys = grp.keys
    local LL = L("craft")
    LL[#LL + 1] = { icon = "Interface\\Icons\\Trade_BlackSmithing", title = "Professions", lines = grp.lines, dim = grp.snz, badge = grp.n > 0 and grp.n or nil,
      hint = "Click: show every profession card. Right-click: " .. (menuOn() and "find a trainer, or snooze them." or "snooze them."),
      onClick = function() for _, k in ipairs(keys) do K.Reopen(k) end end, onRight = function(s)
        local function snooze() for _, k in ipairs(keys) do K.Snooze(k) end end
        if _G.IsShiftKeyDown and _G.IsShiftKeyDown() then moveMenu(s, "craft", "Professions")
        elseif menuOn() then ns.Places.DockMenu(s, "Professions", { "prof", "supply", "auction" }, { snoozeRow(snooze), moveRow(s, "craft", "Professions") }) else snooze() end
      end }
  end
  -- 3. the cog: the same options popup every window has, plus the dock's own rows
  list[#list + 1] = { cog = true, title = "Dock options", lines = { "Size, opacity, lock, minimal, which way it opens, and the other docks." }, onClick = function(s) ns.Window.Options(f) end }
  draw(f, list, c)
  -- 4. the other docks: each shows while it holds a card; one you have not moved sits under the Mentor dock
  local off = 0
  local live = {}
  for _, dk in ipairs(K.Docks()) do
    live[dk.id] = true
    local items = per[dk.id]
    if items and #items > 0 and not c.hidden then
      local fr = K.DockFrame(dk.id)
      if fr then
        local fc = fr.am5cfg(); matchLook(fc)
        items[#items + 1] = { cog = true, title = dk.name .. " options", lines = { "Size, opacity, lock, which way it opens, its name." }, onClick = function() ns.Window.Options(fr) end }
        fr.capText = dk.name; fr.title:SetText(dk.name)
        draw(fr, items, fc); fr:Show()
        if type(fc.cx) ~= "number" then
          fr.am5off = off; local md = dir()
          off = off + ((md == "down" or md == "up") and (tonumber(fr:GetWidth()) or 42) or (tonumber(fr:GetHeight()) or 42)) + 4
        end
        place(fr)
      end
    elseif K.docks and K.docks[dk.id] then K.docks[dk.id]:Hide() end
  end
  for id, fr in pairs(K.docks or {}) do if id ~= "main" and not live[id] then fr:Hide() end end
end

-- one dock frame: the Mentor dock ("main") or an extra one, each with its own saved settings and options
local function makeDock(id)
  local main = id == "main"
  local key = main and "dock" or ("dock_" .. id)
  local function c() return ns.Window.cfg(key) end
  local f = CreateFrame("Frame", main and "AM5Dock" or ("AM5Dock_" .. id), UIParent); f:SetSize(150, 42); f:SetFrameStrata("MEDIUM"); f:SetMovable(true); f:EnableMouse(true); f:SetClampedToScreen(true)
  f.am5cfg = c; f.am5id = id
  f.key = key; f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal"); f.title:SetText("Dock"); f.title:Hide()   -- the options popup reads the window's key and title
  f.am5dock = true; if ns.Fonts then ns.Fonts.AddRoot(f) end      -- tooltips and fonts know this is ours (Prism)
  f.edge = ns.Window.fill(f, "BACKGROUND", "line", nil, "card", { plus = 1 }); f.edge:SetPoint("TOPLEFT", -1, 1); f.edge:SetPoint("BOTTOMRIGHT", 1, -1)
  f.bg = ns.Window.fill(f, "BORDER", "panel", .92, "card"); f.bg:SetAllPoints()
  f.gloss = f:CreateTexture(nil, "ARTWORK", nil, -6); f.gloss:SetPoint("TOPLEFT", 7, -2); f.gloss:SetPoint("TOPRIGHT", -7, -2); f.gloss:SetHeight(14); ns.Window.Grad(f.gloss, "V", 1, 1, 1, 0, 1, 1, 1, .11)
  f.glowL = f:CreateTexture(nil, "ARTWORK", nil, -5); f.glowL:SetPoint("BOTTOMLEFT", 10, 1); f.glowL:SetHeight(2)
  f.glowR = f:CreateTexture(nil, "ARTWORK", nil, -5); f.glowR:SetPoint("BOTTOMRIGHT", -10, 1); f.glowR:SetHeight(2)
  f.divs = { f:CreateTexture(nil, "ARTWORK", nil, -4), f:CreateTexture(nil, "ARTWORK", nil, -4) }
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", function(s) if not c().locked then s.am5moving = true; s:StartMoving() end end)
  f:SetScript("OnDragStop", function(s) s:StopMovingOrSizing(); s.am5moving = nil; saveCorner(nil, s); place(s) end)
  function f:Apply() K.Layout(); place(self) end
  -- rows the options popup adds for the dock
  f.extraOpts = {
    { label = function() return "Opens: " .. dir(c()) end, click = function() local n = 1; for i, v in ipairs(DIRS) do if v == dir(c()) then n = i end end saveCorner(DIRS[n % #DIRS + 1], f) end },
    { label = function() local s = isz(c()); for _, v in ipairs(SIZES) do if v[2] == s then return "Icons: " .. v[1] end end return "Icons: " .. s end, click = function() local n = 1; for i, v in ipairs(SIZES) do if v[2] == isz(c()) then n = i end end c().iconSz = SIZES[n % #SIZES + 1][2] end },
    { label = function() return "Spacing: " .. (tonumber(c().gap) or 5) end, click = function() local g = tonumber(c().gap) or 5; c().gap = g == 5 and 8 or g == 8 and 2 or nil end },
    { label = function() return "Preset: " .. PRE[c().preset or 1][1] end, click = function() local cc = c(); local n = ((cc.preset or 1) % #PRE) + 1; local q = PRE[n]; cc.preset = n; cc.iconSz, cc.gap, cc.notitle, cc.cols = q[3], q[4], q[5], q[6]; saveCorner(q[2], f) end },
  }
  local function add(row) f.extraOpts[#f.extraOpts + 1] = row end
  if main then
    add({ label = function() local n = K.OffCount(); return n > 0 and ("Cards off: " .. n .. " (click = all on)") or "Cards off: none" end, click = function() K.AllOn() end })
    add({ label = function() return "Stack cards: " .. (c().nostack and "Off" or "On") end, click = function() c().nostack = (not c().nostack) or nil; if ns.Stack then ns.Stack.Update() end end })
    add({ label = function() return "Tooltips: " .. (c().short and "Short" or "Full") end, click = function() c().short = (not c().short) or nil end })
    add({ label = function() return "Badge: " .. (c().bdot and "Dot" or "Count") end, click = function() c().bdot = (not c().bdot) or nil end })
    add({ label = function() return "Badges: " .. (c().badges == false and "Off" or "On") end, click = function() if c().badges == false then c().badges = nil else c().badges = false end end })
    add({ label = function() return "Docks: " .. (ns.Settings.Get("dock", "split") == false and "One" or "Split") end, click = function() ns.Settings.Set("dock", "split", ns.Settings.Get("dock", "split") == false) end })
    add({ label = function() return "Docks: match" end, click = function() K.MatchDocks() end })
    add({ label = function() return "Docks: reset" end, click = function() K.ResetDocks() end })
  else
    add({ label = function() local d = dockById(id); return "Name: " .. (d and d.name or id) end, click = function()
      local SP = _G.StaticPopupDialogs; if not SP or not _G.StaticPopup_Show then return end
      SP.AM5_DOCKNAME = SP.AM5_DOCKNAME or { text = "Name for this dock", button1 = _G.ACCEPT or "Accept", button2 = _G.CANCEL or "Cancel", hasEditBox = true, maxLetters = 16, timeout = 0, whileDead = true, hideOnEscape = true,
        OnAccept = function(p, data) local eb = p.editBox or p.EditBox; if eb and data then K.RenameDock(data, eb:GetText()) end end,
        EditBoxOnEnterPressed = function(eb, data) local p = eb:GetParent(); if data then K.RenameDock(data, eb:GetText()) end p:Hide() end }
      local p = _G.StaticPopup_Show("AM5_DOCKNAME"); if p then p.data = id end
    end })
    add({ label = function() return "Look: match Mentor" end, click = function() matchLook(c(), true) end })
    add({ label = function() return "Place: under Mentor" end, click = function() local cc = c(); cc.cx, cc.cy = nil, nil end })
    add({ label = function() return "Remove dock" end, click = function() K.RemoveDock(id) end })
  end
  K.docks = K.docks or {}; K.docks[id] = f
  return f
end
function K.DockFrame(id) if not K.frame then return nil end return (K.docks and K.docks[id]) or makeDock(id) end
function K.ShowDock() local c = dcfg(); c.hidden = nil; K.Layout() end     -- NOT named Show: K.Show(key, spec) is the card function

ns.Ev.On("PLAYER_LOGIN", "dock", function()
  local c = dcfg()
  ns.Sched.After(6, function() K.HideOld(true) end); ns.Sched.After(20, function() K.HideOld(true) end)
  local f = makeDock("main")
  local function keep() for _, fr in pairs(K.docks or {}) do if fr:IsShown() and drifted(fr) then place(fr) end end end
  for _, ev in ipairs({ "PLAYER_ENTERING_WORLD", "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED" }) do
    ns.Ev.On(ev, "dockkeep", function() ns.Sched.After(1, keep); ns.Sched.After(5, keep) end)
  end
  K.frame = f; place(); K.Layout(); place(); ns.Sched.After(2, keep); ns.Sched.After(8, keep)
end)
ns.OnFeatureChange = function() K.Layout() end

ns.Mark("Core/Dock")

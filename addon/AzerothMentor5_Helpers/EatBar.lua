-- Eat bar: while you eat or drink, a card shows how long the food or drink has left and how it will end: the health or mana you have now, how much is still to gain, the percent you will reach
-- when it ends, and when you will be full. It reads the Food and Drink buffs on you and your own health and mana; the rate is measured while you eat. Events plus a one-second tick that runs only while you are eating or drinking.
local ns = AzerothMentor5NS
local E = {}
ns.EatBar = E
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("eatbar", k) end
local LT = { { key = "food", label = "Food" }, { key = "drink", label = "Drink" }, { key = "gain", label = "Gain" }, { key = "full", label = "Full" }, { key = "well", label = "Well Fed" } }
local st = { tick = false, food = nil, drink = nil }
local function plain(n) return type(n) == "string" and not A.IsSecret(n) and n:lower() or nil end
local function kindOf(name)
  local n = plain(name); if not n then return nil end
  if n == "well fed" then return "well" end
  if n == "food & drink" or (n:find("food") and n:find("drink")) then return "both" end
  if n == "food" or n:find("^food") or n == "refreshment" or n:find("^eating") then return "food" end
  if n == "drink" or n:find("^drink") then return "drink" end
  return nil
end
local function buffs()
  local out = {}
  local C = _G.C_UnitAuras
  if C and C.GetAuraDataByIndex then
    for i = 1, 40 do
      local ok, d = pcall(C.GetAuraDataByIndex, "player", i, "HELPFUL"); if not ok or type(d) ~= "table" then break end
      local k = kindOf(d.name); if k then out[#out + 1] = { kind = k, name = d.name, icon = d.icon, exp = tonumber(d.expirationTime), dur = tonumber(d.duration), id = d.spellId } end
    end
  elseif _G.UnitBuff then
    for i = 1, 40 do
      local ok, name, icon, _, _, dur, exp, _, _, _, id = pcall(_G.UnitBuff, "player", i); if not ok or name == nil then break end
      local k = kindOf(name); if k then out[#out + 1] = { kind = k, name = name, icon = icon, exp = tonumber(exp), dur = tonumber(dur), id = id } end
    end
  end
  return out
end
local function bar(frac, w)
  frac = math.max(0, math.min(1, frac or 0)); w = w or 12
  local n = math.floor(frac * w + .5)
  return "|cff7fd08f" .. string.rep("\226\150\136", n) .. "|r|cff3a3f48" .. string.rep("\226\150\136", w - n) .. "|r"
end
-- 5.0.602: what the food or drink says about itself: how much it restores over how long, and whether it ends in Well Fed
local facts = {}
local function factsOf(id)
  id = tonumber(id); if not id then return nil end
  if facts[id] ~= nil then return facts[id] or nil end
  local d = _G.C_Spell and _G.C_Spell.GetSpellDescription and A.Safe(_G.C_Spell.GetSpellDescription, id)
  if d == nil and _G.GetSpellDescription then d = A.Safe(_G.GetSpellDescription, id) end
  if type(d) ~= "string" or A.IsSecret(d) or d == "" then return nil end      -- not loaded yet: ask again next time
  local l = d:lower():gsub(",", "")
  local f = { well = l:find("well fed", 1, true) and true or false }
  local hp, hs = l:match("(%d+) health over (%d+) sec"); local mp, ms = l:match("(%d+) mana over (%d+) sec")
  if hp and tonumber(hs) and tonumber(hs) > 0 then f.hrate = tonumber(hp) / tonumber(hs) end
  if mp and tonumber(ms) and tonumber(ms) > 0 then f.mrate = tonumber(mp) / tonumber(ms) end
  local ws = l:match("at least (%d+) sec")
  f.wellAt = f.well and (tonumber(ws) or 10) or nil
  facts[id] = f
  return f
end
-- one resource (health or mana): measured rate, what is left to gain, where it ends
local function resource(kind, b, now)
  local pt = (kind == "drink") and 0 or nil
  local cur, mx
  if kind == "drink" then cur, mx = A.Num(A.Safe(_G.UnitPower, "player", 0)), A.Num(A.Safe(_G.UnitPowerMax, "player", 0))
  else cur, mx = A.Num(A.Safe(_G.UnitHealth, "player")), A.Num(A.Safe(_G.UnitHealthMax, "player")) end
  if not (cur and mx and mx > 0) then return nil end
  local s = st[kind]
  if not s or s.id ~= (b.id or b.name) or (b.exp and s.exp and math.abs(b.exp - s.exp) > 25) then s = { id = b.id or b.name, t0 = now, c0 = cur, exp = b.exp }; st[kind] = s end
  local remain = b.exp and b.exp > 0 and math.max(0, b.exp - now) or nil
  local el = now - s.t0
  local rate = (el >= 2 and cur > s.c0) and (cur - s.c0) / el or nil
  local f = factsOf(b.id)
  if not rate and f then rate = (kind == "drink") and f.mrate or f.hrate end     -- before it can be measured: what the food says it gives
  local wellAt = (kind == "food" and f and f.wellAt and b.dur and b.dur > f.wellAt) and f.wellAt or nil
  local endv, full
  if rate then
    endv = math.min(mx, cur + rate * (remain or 0))
    if cur < mx then local need = (mx - cur) / rate; if not remain or need <= remain then full = need end end
  end
  return { cur = cur, mx = mx, pct = cur / mx, remain = remain, dur = b.dur, rate = rate, endv = endv, endpct = endv and endv / mx or nil, left = endv and math.max(0, mx - endv) or nil, full = full, b = b, kind = kind, wellAt = wellAt, t0 = s.t0 }
end
local function rowsFor(kind, r)
  local rows = {}
  local word, col = (kind == "drink") and "Drink" or "Food", (kind == "drink") and "7fd0ff" or "ffd070"
  local pname = (kind == "drink") and "Mana" or "Health"
  local frac = (r.dur and r.dur > 0 and r.remain) and (1 - r.remain / r.dur) or nil
  local tl = r.remain and (r.remain >= 1 and ("%ds left"):format(math.ceil(r.remain)) or "finishing") or "until you are full"
  rows[#rows + 1] = { type = kind, icon = r.b.icon, text = ("|cff%s%s|r %s %s"):format(col, (kind == "drink") and "Drinking" or "Eating", frac and bar(frac) or "", "|cffc8c8c8" .. tl .. "|r"),
    tip = { word, "How long this " .. word:lower() .. " has left. " .. ((kind == "food") and "A food that gives Well Fed gives it when the eating is done." or "Drinking stops when you move or when mana is full.") } }
  rows[#rows + 1] = { type = "gain", text = ("%s |cffffffff%d%%|r %s"):format(pname, math.floor(r.pct * 100 + .5), bar(r.pct, 10)) .. (r.endpct and ("  |cff9fe0a8to " .. math.floor(r.endpct * 100 + .5) .. "%|r") or ""),
    tip = { pname .. " now", ("%d of %d. Mentor measures how fast it rises while you %s, then shows where it ends."):format(r.cur, r.mx, (kind == "drink") and "drink" or "eat") } }
  if r.left and r.left > 0 and not r.full then rows[#rows + 1] = { type = "gain", text = ("|cffffa040%d %s still missing when it ends|r"):format(math.floor(r.left), pname:lower()), tip = { "Still to gain", "You will not be full when this ends. Eat or drink again." } } end
  if r.full then rows[#rows + 1] = { type = "full", text = ("|cff7fd08fFull in %ds|r"):format(math.ceil(r.full)), tip = { "Full", "Mentor expects you to be full in about this long, if you do not move." } } end
  return rows
end
-- ---------- the bar (5.0.602): a cast-bar style frame of its own, one block for food and one for drink ----------
-- Top bar = time: it fills as the food or drink runs, with a line where Well Fed arrives. Bottom bar = health or mana: solid is what you have, the lighter part is what this will still give you, grey is what will be missing.
local BF
local COL = { food = { 1, .8, .1 }, drink = { .3, .7, 1 }, hp = { .3, .78, .36 }, mp = { .3, .55, 1 } }
local function tex(parent, layer, r, g, b, a) local t = parent:CreateTexture(nil, layer); t:SetColorTexture(r, g, b, a or 1); return t end
local function block(f)
  local k = { }
  k.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); k.right = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  k.icon = f:CreateTexture(nil, "ARTWORK"); k.icon:SetSize(14, 14); k.icon:SetTexCoord(.07, .93, .07, .93)
  k.tTrack = tex(f, "BORDER", .45, .45, .47, .9); k.tFill = tex(f, "ARTWORK", 1, 1, 1, 1); k.tEnd = tex(f, "OVERLAY", 1, 1, 1, 1)
  k.mark = tex(f, "OVERLAY", 1, 1, 1, 1); k.markL = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  k.t0 = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); k.t1 = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  k.you = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); k.to = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  k.rTrack = tex(f, "BORDER", .45, .45, .47, .9)
  -- 5.0.605: real status bars, because the game hides your own health and mana from add-ons as numbers but still lets a bar be filled with them
  k.rGain = CreateFrame("StatusBar", nil, f); k.rGain:SetStatusBarTexture("Interface\\Buttons\\WHITE8x8"); k.rGain:SetFrameLevel(f:GetFrameLevel() + 1)
  k.rNow = CreateFrame("StatusBar", nil, f); k.rNow:SetStatusBarTexture("Interface\\Buttons\\WHITE8x8"); k.rNow:SetFrameLevel(f:GetFrameLevel() + 2)
  k.note = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  k.all = { k.title, k.right, k.icon, k.tTrack, k.tFill, k.tEnd, k.mark, k.markL, k.t0, k.t1, k.you, k.to, k.rTrack, k.rNow, k.rGain, k.note }
  return k
end
local function BHof() return get("barMini") == true and 44 or get("barNote") == false and 80 or 92 end
-- 5.0.824: the options of this bar, opened by the cogwheel in its corner. Without a meal a sample is drawn, so every change can be seen
local OP
local function show() local function go() if not (OP and OP:IsShown()) then return end if not E.Eating() then E.Sample() end end go(); ns.Sched.After(.2, go) end
function E.Options()
  local W, f = ns.Window, BF; if not (W and f) then return end
  if OP and OP:IsShown() then OP:Hide() return end
  local o = OP
  if not o then
    o = CreateFrame("Frame", "AM5EatBarOptions", _G.UIParent); o:SetSize(222, 202); o:SetFrameStrata("TOOLTIP"); o:EnableMouse(true); o:SetClampedToScreen(true)
    o:SetMovable(true); o:RegisterForDrag("LeftButton"); o:SetScript("OnDragStart", o.StartMoving); o:SetScript("OnDragStop", o.StopMovingOrSizing)
    o.bg = W.fill(o, "BACKGROUND", "panel"); o.bg:SetAllPoints()
    o.t = o:CreateFontString(nil, "OVERLAY", "GameFontNormal"); o.t:SetPoint("TOPLEFT", 8, -6); o.t:SetText("Eating and drinking"); o.t:SetTextColor(ns.Theme.C("accent"))
    o.bar = W.fill(o, "ARTWORK", "accent", .45); o.bar:SetPoint("TOPLEFT", 8, -24); o.bar:SetPoint("TOPRIGHT", -8, -24); o.bar:SetHeight(3)
    o.x = W.Button(o, "x", function() o:Hide() end, 20, 16); o.x:SetPoint("TOPRIGHT", -4, -4)
    o.step = {}
    for i, r in ipairs({ { "barScale", "Size", .1, .6, 1.8, 1, "%d%%", 100 }, { "barW", "Width", 20, 180, 420, 260, "%d px", 1 }, { "barAlpha", "Opacity", .1, .3, 1, 1, "%d%%", 100 } }) do
      local l = { r = r, t = o:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall") }; local y = -34 - (i - 1) * 23; l.t:SetPoint("TOPLEFT", 8, y - 3)
      local function by(d) return function() local v = math.floor(((tonumber(get(r[1])) or r[6]) + d) * 100 + .5) / 100; S.Set("eatbar", r[1], math.max(r[4], math.min(r[5], v))); o.paint(); show() end end
      l.m = W.Button(o, "-", by(-r[3]), 24, 18); l.m:SetPoint("TOPRIGHT", -36, y); l.p = W.Button(o, "+", by(r[3]), 24, 18); l.p:SetPoint("LEFT", l.m, "RIGHT", 4, 0); o.step[i] = l
    end
    o.tg = {}
    for i, r in ipairs({ { "barMini", "Collapse", "Collapsed", false, "Collapse", "Only the food or drink and its time bar; the health or mana part is left out." }, { "barLock", "Lock", "Locked", false, "Lock", "Stop the bar from being dragged." },
      { "barWell", "Well Fed", "Well Fed", true, "Well Fed", "A line on the time bar where the food gives Well Fed." }, { "barNote", "Rate", "Rate", true, "Rate", "The line at the bottom: how much health or mana a second, or what will be missing." } }) do
      local b = W.Button(o, r[2], function() local on = get(r[1]); if on == nil then on = r[4] end; S.Set("eatbar", r[1], not on); o.paint(); show() end, 100, 20)
      b:SetPoint("TOPLEFT", 8 + ((i - 1) % 2) * 106, -106 - math.floor((i - 1) / 2) * 24); b.r = r; if W.Tip then W.Tip(b, r[5], r[6], "ANCHOR_BOTTOM") end; o.tg[i] = b
    end
    o.reset = W.Button(o, "Reset", function() for k, v in pairs({ barScale = 1, barW = 260, barAlpha = 1, barMini = false, barLock = false, barWell = true, barNote = true, barX = 0, barY = -170 }) do S.Set("eatbar", k, v) end o.paint(); show() end, 100, 20); o.reset:SetPoint("TOPLEFT", 8, -158)
    o.set = W.Button(o, "Settings", function() o:Hide(); if ns.Load("ui") and ns.Shell and ns.Shell.OpenModule then pcall(ns.Shell.OpenModule, "eatbar") end end, 100, 20); o.set:SetPoint("LEFT", o.reset, "RIGHT", 6, 0); o:SetHeight(186)
    o.paint = function()
      for _, l in ipairs(o.step) do local r = l.r; l.t:SetText(r[2] .. "  " .. r[7]:format(math.floor((tonumber(get(r[1])) or r[6]) * r[8] + .5))) end
      for _, b in ipairs(o.tg) do local on = get(b.r[1]); if on == nil then on = b.r[4] end; b:SetLabel(on and b.r[3] or b.r[2]); b:SetSelected(on and true or false) end
    end
    if _G.UISpecialFrames then table.insert(_G.UISpecialFrames, "AM5EatBarOptions") end
    OP = o
  end
  o.paint(); o:ClearAllPoints(); o:SetPoint("BOTTOMLEFT", f, "TOPRIGHT", 4, -60); o:Show(); if W.KeepOnScreen then pcall(W.KeepOnScreen, o, f) end
end
local function barBuild()
  if BF then return BF end
  local f = CreateFrame("Frame", "AM5EatBar", _G.UIParent)
  f:SetFrameStrata("MEDIUM"); f:SetClampedToScreen(true); f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
  local bg = tex(f, "BACKGROUND", .06, .06, .07, .92); bg:SetAllPoints(f)
  f.edge = {}
  for i = 1, 4 do f.edge[i] = tex(f, "BORDER", .32, .32, .34, 1) end
  f.edge[1]:SetPoint("TOPLEFT"); f.edge[1]:SetPoint("TOPRIGHT"); f.edge[1]:SetHeight(1)
  f.edge[2]:SetPoint("BOTTOMLEFT"); f.edge[2]:SetPoint("BOTTOMRIGHT"); f.edge[2]:SetHeight(1)
  f.edge[3]:SetPoint("TOPLEFT"); f.edge[3]:SetPoint("BOTTOMLEFT"); f.edge[3]:SetWidth(1)
  f.edge[4]:SetPoint("TOPRIGHT"); f.edge[4]:SetPoint("BOTTOMRIGHT"); f.edge[4]:SetWidth(1)
  f.blocks = { block(f), block(f) }
  f.cog = CreateFrame("Button", nil, f); f.cog:SetSize(15, 15); f.cog:SetPoint("TOPRIGHT", -6, -7); f.cog:SetFrameLevel(f:GetFrameLevel() + 8); f.cog:SetAlpha(.7); f.cog:RegisterForClicks("AnyUp")
  f.cog.t = f.cog:CreateTexture(nil, "OVERLAY"); f.cog.t:SetAllPoints(); f.cog.t:SetTexture("Interface\\Buttons\\UI-OptionsButton")
  f.cog:SetScript("OnClick", E.Options)
  f.cog:SetScript("OnEnter", function(s2) s2:SetAlpha(1); GameTooltip:SetOwner(s2, "ANCHOR_TOP"); GameTooltip:SetText("Options"); GameTooltip:AddLine("Size, width, opacity, lock, what it shows, reset.", 1, 1, 1, true); GameTooltip:Show() end)
  f.cog:SetScript("OnLeave", function(s2) s2:SetAlpha(.7); GameTooltip:Hide() end)
  f:SetScript("OnDragStart", function(s2) if get("barLock") ~= true then s2.moving = true; s2:StartMoving() end end)      -- 5.0.735: while it is dragged the redraw leaves its place alone
  f:SetScript("OnDragStop", function(s2)
    if not s2.moving then return end
    s2:StopMovingOrSizing()
    local cx, cy = s2:GetCenter(); local ux, uy = _G.UIParent:GetCenter(); local sc = s2:GetScale() or 1
    if cx and ux then S.Set("eatbar", "barX", math.floor(cx * sc - ux + .5)); S.Set("eatbar", "barY", math.floor(cy * sc - uy + .5)) end
    s2.moving = nil; E.BarPlace()
  end)
  f:HookScript("OnHide", function(s2) if s2.moving then s2:StopMovingOrSizing(); s2.moving = nil end end)      -- the food ran out in the middle of a drag
  f:SetScript("OnMouseUp", function(_, b2) if b2 == "RightButton" then st.snooze = true; f:Hide() end end)
  f:SetScript("OnEnter", function(s2) GameTooltip:SetOwner(s2, "ANCHOR_TOP"); GameTooltip:SetText("Eat bar", 1, 1, 1)
    GameTooltip:AddLine("Top bar: how far through the food or drink you are. The line is where Well Fed arrives.", .8, .85, .95, true)
    GameTooltip:AddLine("Bottom bar: solid is the health or mana you have, the lighter part is what this will still give you, grey is what will be missing when it ends.", .8, .85, .95, true)
    GameTooltip:AddLine("Drag to move. Right-click to snooze until you eat or drink again.", .6, .6, .7, true); GameTooltip:Show() end)
  f:SetScript("OnLeave", function() GameTooltip:Hide() end)
  f:Hide(); BF = f
  return f
end
local function secs(v) v = math.max(0, v or 0); return v >= 60 and ("%d:%02d"):format(v / 60, v % 60) or ("%ds"):format(math.ceil(v)) end
-- d: { kind, icon, dur, remain, pct, endpct, cur, mx, left, full, wellAt, wellDone }
local function paintBlock(f, k, d, y, W)
  local P = 10; local bw = W - 2 * P
  local tc = COL[d.kind] or COL.food; local rc = (d.kind == "drink") and COL.mp or COL.hp
  for _, o in ipairs(k.all) do o:Show() end
  k.icon:ClearAllPoints(); k.icon:SetPoint("TOPLEFT", f, "TOPLEFT", P, -y - 8); k.icon:SetTexture(d.icon or "Interface\\Icons\\INV_Misc_Food_15")
  k.title:ClearAllPoints(); k.title:SetPoint("LEFT", k.icon, "RIGHT", 5, 0); k.title:SetText((d.kind == "drink") and "DRINKING" or "EATING"); k.title:SetTextColor(.85, .85, .88)
  k.right:ClearAllPoints(); k.right:SetPoint("TOPRIGHT", f, "TOPRIGHT", y == 0 and -P - 16 or -P, -y - 10)      -- the first block leaves room for the cogwheel
 ; k.right:SetText(d.remain and (secs(d.remain) .. " left") or "until full")
  -- time bar
  local ty = y + 28
  local frac = (d.dur and d.dur > 0 and d.remain) and math.max(0, math.min(1, 1 - d.remain / d.dur)) or 1
  k.tTrack:ClearAllPoints(); k.tTrack:SetPoint("TOPLEFT", f, "TOPLEFT", P, -ty); k.tTrack:SetSize(bw, 8)
  k.tFill:ClearAllPoints(); k.tFill:SetPoint("TOPLEFT", k.tTrack, "TOPLEFT"); k.tFill:SetSize(math.max(1, bw * frac), 8); k.tFill:SetColorTexture(tc[1], tc[2], tc[3], 1)
  k.tEnd:ClearAllPoints(); k.tEnd:SetPoint("TOPLEFT", k.tTrack, "TOPRIGHT", -2, 2); k.tEnd:SetSize(2, 12)
  k.t0:ClearAllPoints(); k.t0:SetPoint("TOPLEFT", k.tTrack, "BOTTOMLEFT", 0, -2); k.t0:SetText("0")
  k.t1:ClearAllPoints(); k.t1:SetPoint("TOPRIGHT", k.tTrack, "BOTTOMRIGHT", 0, -2); k.t1:SetText(d.dur and d.dur > 0 and secs(d.dur) or "")
  if d.wellAt and d.dur and d.dur > 0 and get("barWell") ~= false then
    local x = bw * math.min(1, d.wellAt / d.dur)
    k.mark:ClearAllPoints(); k.mark:SetPoint("TOPLEFT", k.tTrack, "TOPLEFT", x - 1, 2); k.mark:SetSize(2, 12)
    k.markL:ClearAllPoints(); k.markL:SetPoint("TOP", k.mark, "BOTTOM", 0, 0)
    if d.wellDone then k.mark:SetColorTexture(.4, .9, .45, 1); k.markL:SetText("|cff66e673Well Fed|r") else k.mark:SetColorTexture(1, 1, 1, 1); k.markL:SetText("Well Fed " .. secs(d.wellAt)) end
  else k.mark:Hide(); k.markL:Hide() end
  -- health or mana bar
  local ry = y + 66
  local word = (d.kind == "drink") and "Mana" or "Health"
  k.you:ClearAllPoints(); k.you:SetPoint("BOTTOMLEFT", f, "TOPLEFT", P, -ry + 3); k.you:SetText(word)
  k.to:ClearAllPoints(); k.to:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", -P, -ry + 3)
  local endp = d.endpct
  k.rTrack:ClearAllPoints(); k.rTrack:SetPoint("TOPLEFT", f, "TOPLEFT", P, -ry); k.rTrack:SetSize(bw, 8)
  for _, b2 in ipairs({ k.rNow, k.rGain }) do b2:ClearAllPoints(); b2:SetPoint("TOPLEFT", k.rTrack, "TOPLEFT"); b2:SetSize(bw, 8) end
  k.rNow:SetStatusBarColor(rc[1], rc[2], rc[3], 1); k.rGain:SetStatusBarColor(rc[1], rc[2], rc[3], .45)
  -- what you have now: plain numbers when the game gives them, the hidden values straight into the bar when it does not
  if d.sample then k.rNow:SetMinMaxValues(0, 1); k.rNow:SetValue(d.pct or 0)
  elseif not pcall(function() k.rNow:SetMinMaxValues(0, d.rawMx); k.rNow:SetValue(d.rawCur) end) then k.rNow:Hide() end
  -- what this will still give you, drawn lighter behind it
  local shown = false
  if d.sample then k.rGain:SetMinMaxValues(0, 1); k.rGain:SetValue(d.endpct or 0); shown = true
  elseif d.gain and d.gain > 0 then
    if d.cur and d.mx then k.rGain:SetMinMaxValues(0, d.mx); k.rGain:SetValue(math.min(d.mx, d.cur + d.gain)); shown = true
    else shown = pcall(function() k.rGain:SetMinMaxValues(0, d.rawMx); k.rGain:SetValue(d.rawCur + d.gain) end) end
  end
  if not shown then k.rGain:Hide() end
  local youTxt
  if d.pct then youTxt = ("%s: %d%%"):format(word, math.floor(d.pct * 100 + .5))
  else
    local fn = (d.kind == "drink") and _G.UnitPowerPercent or _G.UnitHealthPercent
    local curve = _G.CurveConstants and _G.CurveConstants.ScaleTo100
    local ok, p
    if fn then if d.kind == "drink" then ok, p = pcall(fn, "player", 0, true, curve) else ok, p = pcall(fn, "player", true, curve) end end
    if ok and p ~= nil then local ok2, t2 = pcall(string.format, "%s: %d%%", word, p); if ok2 then youTxt = t2 end end
  end
  k.you:SetText(youTxt or word)
  if d.full then k.to:SetText("|cff66e673full in " .. secs(d.full) .. "|r")
  elseif endp then k.to:SetText((endp >= .995 and "|cff66e673" or "|cffffa040") .. "ends at " .. math.floor(endp * 100 + .5) .. "%|r")
  elseif d.gain and d.gain >= 1 then k.to:SetText(("|cff66e673+%d by the end|r"):format(math.floor(d.gain)))
  else k.to:SetText(d.remain and "measuring..." or "") end
  k.note:ClearAllPoints(); k.note:SetPoint("TOPLEFT", k.rTrack, "BOTTOMLEFT", 0, -2)
  k.note:SetPoint("RIGHT", k.rTrack, "RIGHT", 0, 0); k.note:SetJustifyH("LEFT"); if k.note.SetWordWrap then k.note:SetWordWrap(false) end      -- 5.0.609: never wider than the bar
  if d.left and d.left >= 1 and not d.full then k.note:SetText(("|cffffa040%d %s short when it ends|r"):format(math.floor(d.left), word:lower()))
  elseif d.cur and d.mx and d.cur < d.mx and endp then k.note:SetText(("+%d %s to come"):format(math.floor(math.min(d.mx, endp * d.mx) - d.cur), word:lower()))
  elseif d.rate and not d.cur then k.note:SetText(("%d %s a second"):format(math.floor(d.rate + .5), word:lower()))
  else k.note:SetText("") end
  if get("barNote") == false then k.note:Hide() end
  if get("barMini") == true then for _, o in ipairs({ k.you, k.to, k.rTrack, k.rGain, k.rNow, k.note, k.t0, k.t1 }) do o:Hide() end if k.markL:IsShown() then k.markL:Hide() end end
end
function E.BarPlace()
  local f = BF; if not f or f.moving then return end
  f:ClearAllPoints(); f:SetPoint("CENTER", _G.UIParent, "CENTER", (tonumber(get("barX")) or 0) / f:GetScale(), (tonumber(get("barY")) or -170) / f:GetScale())
end
function E.BarShow(list)
  local f = barBuild()
  local W = tonumber(get("barW")) or 260
  f:SetScale(tonumber(get("barScale")) or 1)
  f:SetSize(W, #list * BHof() + (get("barMini") == true and 8 or 4)); f:SetAlpha(tonumber(get("barAlpha")) or 1)
  E.BarPlace()
  for i, k in ipairs(f.blocks) do
    if list[i] then paintBlock(f, k, list[i], (i - 1) * BHof(), W) else for _, o in ipairs(k.all) do o:Hide() end end
  end
  f:Show()
end
function E.BarHide() if BF then BF:Hide() end end
local function barData(now)
  if A.Yes(_G.UnitIsDeadOrGhost, "player") then return nil end
  local bs = buffs(); local fb, db, well
  for _, b in ipairs(bs) do if b.kind == "food" or b.kind == "both" then fb = fb or b end if b.kind == "drink" or b.kind == "both" then db = db or b end if b.kind == "well" then well = b end end
  if not fb then st.food = nil end; if not db then st.drink = nil end
  local drinkOk = db and (A.Num(A.Safe(_G.UnitPowerMax, "player", 0)) or 0) > 0
  local list = {}
  local hasMana = A.Num(A.Safe(_G.UnitPowerMax, "player", 0)); if hasMana == nil then hasMana = db and 1 or 0 end      -- hidden: assume a drinker has mana
  for _, e in ipairs({ { "food", fb }, { "drink", (db and hasMana > 0) and db or false } }) do
    local kind, bf = e[1], e[2]
    if bf then
      local rawCur, rawMx
      if kind == "drink" then rawCur, rawMx = A.Safe(_G.UnitPower, "player", 0), A.Safe(_G.UnitPowerMax, "player", 0) else rawCur, rawMx = A.Safe(_G.UnitHealth, "player"), A.Safe(_G.UnitHealthMax, "player") end
      local cur, mx = A.Num(rawCur), A.Num(rawMx)
      local remain = bf.exp and bf.exp > 0 and math.max(0, bf.exp - now) or nil
      local f = factsOf(bf.id)
      local d = { kind = kind, icon = bf.icon, dur = bf.dur, remain = remain, rawCur = rawCur, rawMx = rawMx, cur = cur, mx = mx }
      local rate = f and ((kind == "drink") and f.mrate or f.hrate) or nil
      if cur and mx and mx > 0 then      -- readable: the full picture, as measured
        local r = resource(kind, bf, now)
        if r then d.pct, d.endpct, d.left, d.full, rate = r.pct, r.endpct, r.left, r.full, r.rate or rate end
      end
      d.rate = rate
      d.gain = (rate and remain) and rate * remain or nil
      -- 5.0.609: most food buffs do not say in their own text that they give Well Fed, so the line never showed. Now it is learned:
      -- when Well Fed lands while you eat, the second it landed is remembered for that food (by its picture) and drawn from then on.
      local wAt = f and f.wellAt or nil
      if kind == "food" and bf.dur and bf.dur > 0 then
        local db = _G.AzerothMentor5DB; local key = tostring(bf.id) .. ":" .. tostring(bf.icon)
        if db then
          db.eatWell = db.eatWell or {}
          if well and remain and well.exp and well.dur and well.exp > 0 and well.dur > 0 then
            local at = (well.exp - well.dur) - (bf.exp - bf.dur)      -- seconds into the meal when Well Fed began
            if at > 1 and at < bf.dur then db.eatWell[key] = math.floor(at + .5) end
          end
          wAt = db.eatWell[key] or wAt
        end
      end
      if kind == "food" and wAt and bf.dur and bf.dur > wAt then
        d.wellAt = wAt; d.wellDone = remain and (bf.dur - remain) >= wAt or false
      end
      list[#list + 1] = d
    end
  end
  if #list == 0 then return nil end
  return list
end
function E.Eating() return barData(A.Now()) ~= nil end
local barTick
local function barStop() if barTick then pcall(barTick.Cancel, barTick); barTick = nil end; E.BarHide() end
local function barStep()
  if not (ns.Modules.IsOn("eatbar") and get("bar") ~= false) then barStop(); return end
  local list = barData(A.Now())
  if not list then st.snooze = nil; barStop(); return end
  if not st.snooze then E.BarShow(list) end
end
local function barStart()     -- five times a second, only while a food or drink buff is on you
  if barTick or not (_G.C_Timer and _G.C_Timer.NewTicker) then barStep(); return end
  barStep()
  if barData(A.Now()) then barTick = _G.C_Timer.NewTicker(.2, barStep) end
end
function E.Drinking()
  if not (ns.Modules.IsOn("eatbar") and (get("card") ~= false or get("bar") ~= false)) then return false end
  for _, b in ipairs(buffs()) do if b.kind == "drink" or b.kind == "both" then return true end end
  return false
end
function E.Build(force)
  local now = A.Now and A.Now() or (_G.GetTime and _G.GetTime()) or 0
  if A.Yes(_G.UnitIsDeadOrGhost, "player") then return nil end
  local bs = buffs()
  local fb, db
  for _, b in ipairs(bs) do if b.kind == "food" or b.kind == "both" then fb = fb or b end if b.kind == "drink" or b.kind == "both" then db = db or b end end
  if not fb then st.food = nil end; if not db then st.drink = nil end
  local drinkOk = db and (A.Num(A.Safe(_G.UnitPowerMax, "player", 0)) or 0) > 0
  if not (fb or drinkOk) then return nil end
  local rows, icon = {}, nil
  if fb then local r = resource("food", fb, now); if r then for _, x in ipairs(rowsFor("food", r)) do rows[#rows + 1] = x end icon = icon or fb.icon end end
  if fb then   -- 5.0.574: the Well Fed buff, once the food has given it (it lasts long after the eating is done)
    for _, b in ipairs(bs) do
      if b.kind == "well" then
        local rem = b.exp and b.exp > 0 and math.max(0, b.exp - now) or nil
        local tl = rem and (rem >= 120 and ("%d min left"):format(math.floor(rem / 60 + .5)) or ("%ds left"):format(math.ceil(rem))) or "active"
        rows[#rows + 1] = { type = "well", icon = b.icon, text = ("|cffffd070Well Fed|r  |cffc8c8c8%s|r"):format(tl), tip = { "Well Fed", "The bonus this food gave you. It keeps working after the eating is done." } }
        break
      end
    end
  end
  if drinkOk then local r = resource("drink", db, now); if r then for _, x in ipairs(rowsFor("drink", r)) do rows[#rows + 1] = x end icon = icon or db.icon end end
  if #rows == 0 then return nil end
  return { title = (fb and drinkOk) and "Eating and drinking" or (fb and "Eating" or "Drinking"), icon = icon or "Interface\\Icons\\INV_Misc_Food_15", rows = rows }
end
local function schedule()
  if st.tick then return end
  st.tick = true
  local function go()
    st.tick = false
    if not (ns.Modules.IsOn("eatbar") and get("card") ~= false) or get("bar") ~= false then ns.Dock.Hide("eatbar"); return end
    local b = E.Build(false)
    if b then E.Show(b); schedule() else ns.Dock.Hide("eatbar") end
  end
  ns.Sched.After(1, go)
end
function E.Show(b, force)
  ns.Dock.Show("eatbar", { title = b.title, icon = b.icon, w = 260, fit = true, rows = b.rows, lineTypes = LT, force = force,
    tip = "How long your food or drink has left, the health or mana you will have when it ends and when you will be full. Right-click to snooze." })
end
function E.Update()
  if ns.Modules.IsOn("eatbar") and get("bar") ~= false then ns.Dock.Hide("eatbar"); barStart(); return end
  barStop()
  if not (ns.Modules.IsOn("eatbar") and get("card") ~= false) then ns.Dock.Hide("eatbar"); return end
  local b = E.Build(false)
  if b then E.Show(b); schedule() else ns.Dock.Hide("eatbar") end
end
function E.Apply()
  if ns.Modules.IsOn("eatbar") and (get("card") ~= false or get("bar") ~= false) then
    ns.Ev.OnUnit("UNIT_AURA", "player", "eatbar", function() ns.Ev.Coalesce("eatbar", .3, E.Update) end)
    E.Update()
    if BF and BF:IsShown() and st.sample then E.Sample() end
  else ns.Ev.Off("UNIT_AURA", "eatbar"); ns.Dock.Hide("eatbar"); barStop() end
end
function E.OnLogin() S.OnChange("eatbar", "eatbar", E.Apply); E.Apply() end
function E.Sample()
  if get("bar") ~= false then
    st.sample = true; st.snooze = nil
    E.BarShow({ { kind = "food", icon = "Interface\\Icons\\INV_Misc_Food_15", dur = 30, remain = 18, pct = .42, endpct = .88, cur = 420, mx = 1000, left = 120, wellAt = 10, wellDone = true, sample = true },
      { kind = "drink", icon = "Interface\\Icons\\INV_Drink_18", dur = 30, remain = 18, pct = .46, endpct = 1, cur = 460, mx = 1000, full = 14, sample = true } })
    ns.Sched.After(12, function() st.sample = nil; if not barData(A.Now()) then E.BarHide() end end)
    return
  end
  E.Show({ title = "Drinking", icon = "Interface\\Icons\\INV_Drink_18", rows = {
    { type = "drink", icon = "Interface\\Icons\\INV_Drink_18", text = "|cff7fd0ffDrinking|r " .. bar(.4) .. " |cffc8c8c8" .. "11s left|r" },
    { type = "gain", text = "Mana |cffffffff46%|r " .. bar(.46, 10) .. "  |cff9fe0a8to 91%|r" },
    { type = "full", text = "|cff7fd08fFull in 17s|r" } } }, true)
end
function E.Report()
  local bs = buffs(); local names = {}
  for _, b in ipairs(bs) do names[#names + 1] = b.name .. "(" .. b.kind .. ")" end
  local b = E.Build(false)
  -- every buff on you by name, so a food or drink the bar does not recognise can be seen here
  local all, hidden = {}, 0
  local C = _G.C_UnitAuras
  for i = 1, 40 do
    local name
    if C and C.GetAuraDataByIndex then local ok, d = pcall(C.GetAuraDataByIndex, "player", i, "HELPFUL"); if not ok or type(d) ~= "table" then break end; name = d.name
    elseif _G.UnitBuff then local ok, n = pcall(_G.UnitBuff, "player", i); if not ok or n == nil then break end; name = n else break end
    if type(name) == "string" and not A.IsSecret(name) then all[#all + 1] = name else hidden = hidden + 1 end
  end
  local list = barData(A.Now())
  local fx = {}
  for _, bb in ipairs(bs) do local f = factsOf(bb.id); fx[#fx + 1] = ("%s id %s: %s"):format(tostring(bb.name), tostring(bb.id), f and (("health/s %s, mana/s %s, Well Fed %s"):format(tostring(f.hrate), tostring(f.mrate), tostring(f.wellAt or false))) or "no description read") end
  return ("Eat bar check: module %s, bar %s, card %s, eating/drinking buffs on you: %s, card now %s"):format(tostring(ns.Modules.IsOn("eatbar")), tostring(get("bar") ~= false), tostring(get("card") ~= false), #names > 0 and table.concat(names, ", ") or "none", b and "shown" or "not needed")
    .. ("\nbar: %s | blocks now %d | frame %s | snoozed %s | ticking %s | listening for buffs %s"):format(get("bar") ~= false and "on" or "off", list and #list or 0, BF and (BF:IsShown() and "showing" or "built, hidden") or "not built", tostring(st.snooze or false), tostring(barTick ~= nil), tostring(ns.Modules.IsOn("eatbar") and (get("card") ~= false or get("bar") ~= false)))
    .. ("\nyour health readable as a number: %s | max health: %s | mana: %s"):format(tostring(A.Num(A.Safe(_G.UnitHealth, "player")) ~= nil), tostring(A.Num(A.Safe(_G.UnitHealthMax, "player")) ~= nil), tostring(A.Num(A.Safe(_G.UnitPower, "player", 0)) ~= nil))
    .. "\nwhat the food or drink says: " .. (#fx > 0 and table.concat(fx, "; ") or "none")
    .. ("\nall buffs on you (%d readable, %d hidden): %s"):format(#all, hidden, #all > 0 and table.concat(all, ", ") or "none")
end
function E.Preview()
  ns.Preview.Show("eatbar", "Eat bar preview", function(p)
    if get("bar") ~= false then
      local W = tonumber(get("barW")) or 260; local bw = W - 20
      p:Box(0, 0, W, 96, .06, .06, .07, .92)
      p:Text(10, 6, "EATING", .85, .85, .88, 120); p:Text(W - 70, 6, "18s left", .6, .6, .65, 60, "RIGHT")
      p:Box(10, 28, bw, 8, .45, .45, .47, .9); p:Box(10, 28, bw * .4, 8, 1, .8, .1, 1)
      if get("barWell") ~= false then p:Box(10 + bw / 3 - 1, 26, 2, 12, .4, .9, .45, 1); p:Text(10 + bw / 3 - 22, 38, "Well Fed", .4, .9, .45, 60) end
      p:Text(10, 52, "Health: 42%", 1, 1, 1, 120); p:Text(W - 90, 52, "ends at 88%", 1, .63, .25, 80, "RIGHT")
      p:Box(10, 66, bw, 8, .45, .45, .47, .9); p:Box(10, 66, bw * .42, 8, .3, .78, .36, 1); p:Box(10 + bw * .42, 66, bw * .46, 8, .3, .78, .36, .45)
      p:Text(10, 78, "120 health short when it ends", 1, .63, .25, 220)
      return
    end
    p:Box(0, 0, 260, 66, .05, .06, .08, .9); p:Text(8, 8, "Drinking  11s left", .5, .82, 1, 240); p:Text(8, 26, "Mana 46%  to 91%", 1, 1, 1, 240); p:Text(8, 44, "Full in 17s", .5, .82, .55, 240)
  end)
end
S.Define("eatbar", {
  { key = "bar", default = true, kind = "check", label = "Bar", tip = "While you eat or drink, a bar of its own, like a cast bar: the top bar fills as the food or drink runs, with a line where Well Fed arrives; the bottom bar shows the health or mana you have, what this will still give you, and what will be missing when it ends. Drag it to move it.", tab = "Bar", preview = true },
  { key = "barWell", default = true, kind = "check", label = "Well Fed", tip = "A line on the top bar where the food gives Well Fed. Only shown for food that says it gives it.", tab = "Bar", preview = true },
  { key = "barW", default = 260, kind = "slider", min = 180, max = 420, step = 10, label = "Width", tip = "Width of the bar.", tab = "Bar", preview = true },
  { key = "barScale", default = 1, kind = "slider", min = .6, max = 1.8, step = .1, label = "Scale", tip = "Size of the whole bar.", tab = "Bar" },
  { key = "barAlpha", default = 1, kind = "slider", min = .3, max = 1, step = .1, label = "Opacity", tip = "How solid the bar is.", tab = "Bar" },
  { key = "barMini", default = false, kind = "check", label = "Collapse", tip = "Only the food or drink and its time bar; the health or mana part is left out.", tab = "Bar", preview = true },
  { key = "barNote", default = true, kind = "check", label = "Rate", tip = "The line at the bottom: how much health or mana a second, or what will be missing when it ends.", tab = "Bar", preview = true },
  { key = "barLock", default = false, kind = "check", label = "Lock", tip = "Stop the bar from being dragged.", tab = "Bar" },
  { key = "barX", default = 0, kind = "slider", min = -1200, max = 1200, step = 1, label = "Sideways", tip = "Where the bar sits, left or right of the middle of the screen. Dragging the bar sets this.", tab = "Bar" },
  { key = "barY", default = -170, kind = "slider", min = -700, max = 700, step = 1, label = "Height", tip = "Where the bar sits, above or below the middle of the screen. Dragging the bar sets this.", tab = "Bar" },
  { key = "card", default = true, kind = "check", label = "Card", tip = "Used when Bar is off. While you eat or drink, a card shows the time left, the health or mana you have, the percent you will reach when it ends and when you will be full.", tab = "Card", preview = true },
})
ns.Mark("Helpers/EatBar")

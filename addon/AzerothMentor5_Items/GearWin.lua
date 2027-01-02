-- The Gear window (Suggest), laid out our own way (5.0.698): one strip with everything you wear, and under it a card per swap: what you wear now, an arrow, what beats it, by how much and where
-- it comes from; the biggest gain first. The dungeons worth a run are cards in the same grid. Click something in the strip to see only that slot. The finding itself is GearFind.lua.
local ns = AzerothMentor5NS
local G = {}
ns.GearWin = G
local S, A, W = ns.Settings, ns.Api, ns.Window
local I = "Interface\\Icons\\"
local STRIP = { { 1, "Head" }, { 2, "Neck" }, { 3, "Shoulder" }, { 15, "Back" }, { 5, "Chest" }, { 9, "Wrist" }, { 10, "Hands" }, { 6, "Waist" }, { 7, "Legs" }, { 8, "Feet" }, { 11, "Ring" }, { 12, "Ring" }, { 13, "Trinket" }, { 14, "Trinket" }, { 16, "Main hand" }, { 17, "Off hand" }, { 18, "Ranged" } }
local BLANK = { [1] = "Head", [2] = "Neck", [3] = "Shoulder", [15] = "Chest", [5] = "Chest", [9] = "Wrists", [10] = "Hands", [6] = "Waist", [7] = "Legs", [8] = "Feet", [11] = "Finger", [12] = "Finger", [13] = "Trinket", [14] = "Trinket", [16] = "MainHand", [17] = "SecondaryHand", [18] = "Ranged" }
local LOC = { INVTYPE_HEAD = 1, INVTYPE_NECK = 2, INVTYPE_SHOULDER = 3, INVTYPE_CHEST = 5, INVTYPE_ROBE = 5, INVTYPE_WAIST = 6, INVTYPE_LEGS = 7, INVTYPE_FEET = 8, INVTYPE_WRIST = 9, INVTYPE_HAND = 10, INVTYPE_FINGER = 11, INVTYPE_TRINKET = 13, INVTYPE_CLOAK = 15, INVTYPE_WEAPON = 16,
  INVTYPE_WEAPONMAINHAND = 16, INVTYPE_2HWEAPON = 16, INVTYPE_WEAPONOFFHAND = 17, INVTYPE_HOLDABLE = 17, INVTYPE_SHIELD = 17, INVTYPE_RANGED = 18, INVTYPE_RANGEDRIGHT = 18, INVTYPE_THROWN = 18 }
local WORD = {}; for _, e in ipairs(STRIP) do WORD[e[1]] = e[2] end
local TABS = { { "now", "Now", "What would improve what you wear today." }, { "path", "Path", "Every slot: what you wear, the next piece, and the one to aim for by level 60." }, { "goals", "Goals", "The pieces you pinned, and what to do next for each. Right-click a piece in any tab to pin it." }, { "enchant", "Enchants", "Slots without an enchant, and a good one for your class and level." }, { "ahead", "Ahead", "Gear to look forward to in the next five levels." }, { "quest", "Quests", "Quest rewards that beat what you wear." }, { "pattern", "Crafted", "Gear your professions can make." } }
local win, K
local function slotOf(it) return (it.slots and it.slots[1]) or LOC[it.loc or ""] end
local function worn(sl)
  local link = _G.GetInventoryItemLink and A.Safe(_G.GetInventoryItemLink, "player", sl); if type(link) ~= "string" then return nil end
  local i = A.ItemInfo(link); return link, i, (_G.GetInventoryItemTexture and A.Safe(_G.GetInventoryItemTexture, "player", sl)) or (i and i.icon)
end
local function better(it) return it.empty and "Empty" or ("+%d%%"):format((it.pct or 0) + .5) end

-- ---------- the strip: everything you wear, in one line ----------
local function slotButton(p, e)
  local b = CreateFrame("Button", nil, p); b:SetSize(36, 36); b.sl, b.word = e[1], e[2]
  b.bg = W.RTex(b, "BACKGROUND", nil, "small"); b.bg:SetAllPoints(); b.ic = b:CreateTexture(nil, "ARTWORK"); b.ic:SetPoint("TOPLEFT", 4, -3); b.ic:SetPoint("BOTTOMRIGHT", -4, 5)
  -- 5.0.841 look: a rim in the colour of the item's quality, its item level on the picture, and a green light from below where something better is known
  b.rim = b:CreateTexture(nil, "BORDER"); b.rim:SetPoint("TOPLEFT", b.ic, "TOPLEFT", -1, 1); b.rim:SetPoint("BOTTOMRIGHT", b.ic, "BOTTOMRIGHT", 1, -1)
  b.sh = b:CreateTexture(nil, "ARTWORK", nil, 3); b.sh:SetPoint("BOTTOMLEFT", b.ic, "BOTTOMLEFT"); b.sh:SetPoint("BOTTOMRIGHT", b.ic, "BOTTOMRIGHT"); b.sh:SetHeight(14)
  b.il = b:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall"); b.il:SetPoint("BOTTOM", b.ic, "BOTTOM", 0, 1)
  b.up = b:CreateTexture(nil, "OVERLAY"); b.up:SetPoint("BOTTOMLEFT", 4, 1); b.up:SetPoint("BOTTOMRIGHT", -4, 1); b.up:SetHeight(3); b.up:SetColorTexture(K.GREEN[1], K.GREEN[2], K.GREEN[3], 1)
  b.hl = b:CreateTexture(nil, "HIGHLIGHT"); b.hl:SetAllPoints(); b.hl:SetColorTexture(1, 1, 1, .08)
  b:SetScript("OnClick", function(s) win.slot = win.slot ~= s.key and s.key or nil; win.list.off = 0; G.Paint() end)
  b:SetScript("OnEnter", function(s)
    local l = { s.best and (K.hex(K.GREEN) .. s.best.name .. " " .. better(s.best) .. "|r") or "Nothing better found.", "Click: only this slot." }
    if s.link and GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); pcall(GameTooltip.SetInventoryItem, GameTooltip, "player", s.sl); GameTooltip:AddLine(" "); for _, x in ipairs(l) do GameTooltip:AddLine(x, .8, .85, .95, true) end GameTooltip:Show()
    else K.tip(s, s.word .. ": empty", l) end
  end)
  b:SetScript("OnLeave", K.untip)
  b.key = e[1] == 12 and 11 or e[1] == 14 and 13 or e[1]
  return b
end
local function wear(t, sl)      -- the picture of what is in a slot, or the empty slot
  local link, i, ic = worn(sl)
  if link then t:SetTexture(ic or I .. "INV_Misc_QuestionMark"); t:SetTexCoord(.07, .93, .07, .93); t:SetAlpha(1)
  else t:SetTexture("Interface\\PaperDoll\\UI-PaperDoll-Slot-" .. (BLANK[sl] or "Head")); t:SetTexCoord(0, 1, 0, 1); t:SetAlpha(.45) end
  return link, i
end
local function paintSlot(b, bySlot)
  local i; b.link, i = wear(b.ic, b.sl); local l = bySlot[b.key]; b.best = l and l[1]; b.up:SetShown(b.best ~= nil); b.bg:SetColorTexture(ns.Theme.C(win.slot == b.key and "sel" or "btn"))
  local q = b.link and i and (K.QC[i.quality or 1] or K.QC[1]); b.rim:SetShown(q and true or false); if q then b.rim:SetColorTexture(q[1], q[2], q[3], .9) end
  local g = b.best and K.GREEN; if g then W.Grad(b.sh, "V", g[1] * .55, g[2] * .55, g[3] * .55, .95, g[1], g[2], g[3], 0) else W.Grad(b.sh, "V", 0, 0, 0, .85, 0, 0, 0, 0) end
  b.sh:SetShown(b.link ~= nil); b.il:SetText(b.link and i and (i.ilvl or 0) > 0 and tostring(i.ilvl) or "")
end

-- ---------- the cards ----------
local function makeCard(c)
  K.row(c)
  c.wash = c:CreateTexture(nil, "BACKGROUND", nil, 2); c.wash:SetPoint("TOPLEFT", 2, -1); c.wash:SetPoint("BOTTOMLEFT", 2, 1); c.wash:SetWidth(170)      -- 5.0.841: a light and an edge in the card's own colour (the item's quality)
  c.edge = c:CreateTexture(nil, "BORDER"); c.edge:SetPoint("TOPLEFT", 0, -6); c.edge:SetPoint("BOTTOMLEFT", 0, 6); c.edge:SetWidth(3)
  c.rim = c:CreateTexture(nil, "BORDER")
  c.old = c:CreateTexture(nil, "ARTWORK"); c.old:SetSize(24, 24); c.old:SetPoint("LEFT", 9, 0)
  c.ar = K.txt(c, 13, "dim"); c.ar:SetPoint("LEFT", 37, 0); c.ar:SetText(">")
  c.new = c:CreateTexture(nil, "ARTWORK"); c.new:SetSize(38, 38); c.new:SetPoint("LEFT", 51, 0)
  c.nm = K.txt(c, 12); c.nm:SetPoint("TOPLEFT", 98, -8); c.why = K.txt(c, 11); c.why:SetPoint("TOPLEFT", 98, -25); c.src = K.txt(c, 11, "dim"); c.src:SetPoint("BOTTOMLEFT", 98, 7); c.src:SetPoint("BOTTOMRIGHT", -8, 7)
  c.p = K.pill(c); c.p:SetPoint("TOPRIGHT", -7, -7); c.fin = c:CreateTexture(nil, "ARTWORK"); c.fin:SetSize(34, 34); c.fin:SetPoint("LEFT", 92, 0); c.fin:Hide(); if c.RegisterForClicks then c:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
  c:SetScript("OnClick", function(s, btn)
    local e = s.it; local GF = ns.GearFind
    if btn == "RightButton" then local it = e.path and (e.path.late or e.path.next) or e.item; if it then GF.Goal(it) end return end
    if e.goal and not (_G.IsModifierKeyDown and _G.IsModifierKeyDown()) then GF.LeadGoal(e.goal); return end
    if e.path then local it = e.path.next or e.path.late; if it and _G.HandleModifiedItemClick then local l = select(2, A.Safe(ns.Api.Old.GetItemInfo, it.id)); if type(l) == "string" then pcall(_G.HandleModifiedItemClick, l) end end return end if e.dungeon then if ns.Journal then ns.Journal.Open(e.dungeon) end return end
    if e.item and _G.HandleModifiedItemClick then local l = select(2, A.Safe(ns.Api.Old.GetItemInfo, e.item.id)); if type(l) == "string" then pcall(_G.HandleModifiedItemClick, l) end end
  end)
end
local function deco(c, q, pic)      -- the card's colour; pic: the picture that gets a rim in it
  c.wash:SetShown(q and true or false); c.edge:SetShown(q and true or false); c.rim:SetShown(q and pic and true or false)
  if not q then return end
  W.Grad(c.wash, "H", q[1], q[2], q[3], .20, q[1], q[2], q[3], 0); c.edge:SetColorTexture(q[1], q[2], q[3], .95)
  if pic then c.rim:ClearAllPoints(); c.rim:SetPoint("TOPLEFT", pic, "TOPLEFT", -1, 1); c.rim:SetPoint("BOTTOMRIGHT", pic, "BOTTOMRIGHT", 1, -1); c.rim:SetColorTexture(q[1], q[2], q[3], .9) end
end
local STAR = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_1:12:12|t "
local function qcol(it) local q = it and (K.QC[it.q or 2] or K.QC[1]); return q or { ns.Theme.C("dim") } end
local function named(it) return (ns.GearFind.IsGoal(it.id) and STAR or "") .. K.hex(qcol(it)) .. it.name .. "|r" end
local function paintPath(c, p)      -- worn > next > the one for 60
  local had = wear(c.old, p.sl); c.old:SetAlpha(had and 1 or .45); c.old:Show(); c.ar:Show()
  local function pic(t, it) if it then t:SetTexture(it.icon or I .. "INV_Misc_QuestionMark"); t:SetTexCoord(.07, .93, .07, .93); t:SetAlpha(1) else t:SetTexture("Interface\\PaperDoll\\UI-PaperDoll-Slot-" .. (BLANK[p.sl] or "Head")); t:SetTexCoord(0, 1, 0, 1); t:SetAlpha(.25) end end
  c.new:ClearAllPoints(); c.new:SetPoint("LEFT", 51, 0); c.new:SetSize(34, 34); pic(c.new, p.next); c.new:Show(); pic(c.fin, p.late); c.fin:Show()
  deco(c, p.next and qcol(p.next) or p.late and qcol(p.late) or nil, p.next and c.new or p.late and c.fin or nil)
  local pw = c.p:Set(p.next and better(p.next) or nil, K.GREEN) or 0
  c.nm:ClearAllPoints(); c.nm:SetPoint("TOPLEFT", 134, -8); c.nm:SetWidth(c.w - 134 - (pw > 0 and pw + 14 or 8)); c.nm:SetText(p.word); c.nm:SetTextColor(ns.Theme.C("text"))
  c.why:ClearAllPoints(); c.why:SetPoint("TOPLEFT", 134, -24); c.why:SetPoint("TOPRIGHT", -8, -24); c.why:SetText("|cff8d92a0Next|r  " .. (p.next and named(p.next) or "|cff8d92a0nothing better now|r"))
  c.src:ClearAllPoints(); c.src:SetPoint("BOTTOMLEFT", 134, 7); c.src:SetPoint("BOTTOMRIGHT", -8, 7); c.src:SetText("|cff8d92a0At 60|r  " .. (p.late and named(p.late) or "|cff8d92a0nothing known|r"))
  c.Tip = function(s) local l = {}
    for _, e in ipairs({ { p.next, "Next" }, { p.late, "Aim for" } }) do if e[1] then l[#l + 1] = K.hex(K.GOLD) .. e[2] .. "|r  " .. named(e[1]); for i = 2, #(e[1].tip or {}) do l[#l + 1] = "   " .. e[1].tip[i] end end end
    if #l == 0 then l[1] = "Nothing better known for this slot." else l[#l + 1] = K.hex(K.GREY) .. "Right-click: pin " .. (p.late or p.next).name .. " as a goal. Shift-click: link the next one.|r" end
    K.tip(s, p.word, l) end
end
local function paintEnch(c, x)
  wear(c.new, x.sl); c.new:ClearAllPoints(); c.new:SetPoint("LEFT", 9, 0); c.new:SetSize(38, 38); c.new:Show(); c.old:Hide(); c.ar:Hide()
  deco(c, { .72, .5, 1 }, c.new); local pw = c.p:Set("Skill " .. x.skill, K.GOLD) or 0
  c.nm:ClearAllPoints(); c.nm:SetPoint("TOPLEFT", 56, -8); c.nm:SetWidth(c.w - 56 - pw - 14); c.nm:SetText(x.name); c.nm:SetTextColor(ns.Theme.C("text"))
  c.why:ClearAllPoints(); c.why:SetPoint("TOPLEFT", 56, -25); c.why:SetText(K.hex(K.GREEN) .. x.gives .. "|r"); c.src:ClearAllPoints(); c.src:SetPoint("BOTTOMLEFT", 56, 7); c.src:SetPoint("BOTTOMRIGHT", -8, 7); c.src:SetText(x.word .. (x.has and (", now " .. x.has) or ", no enchant") .. (x.mine and "  |cff60d060you can do it|r" or ""))
  c.Tip = function(s) local l = {}; for i = 2, #x.tip do l[#l + 1] = x.tip[i] end K.tip(s, x.tip[1], l) end
end
local function paintCard(c, e)
  c.fin:Hide(); c.why:ClearAllPoints(); c.why:SetPoint("TOPLEFT", 98, -25); c.src:ClearAllPoints(); c.src:SetPoint("BOTTOMLEFT", 98, 7); c.src:SetPoint("BOTTOMRIGHT", -8, 7); deco(c)
  if e.path then return paintPath(c, e.path) elseif e.ench then return paintEnch(c, e.ench) end
  local it, d = e.item, e.d; c.Tip = nil; local x = d and 98 or 98
  for _, t in ipairs({ c.old, c.ar }) do t:SetShown(it and true or false) end
  c.new:SetShown((it or d) and true or false); c.nm:ClearAllPoints(); c.nm:SetPoint("TOPLEFT", (it or d) and x or 12, (it or d) and -8 or -24)
  if not (it or d) then
    deco(c, { ns.Theme.C("accent") }); c.new:SetShown(true); c.new:ClearAllPoints(); c.new:SetPoint("LEFT", 11, 0); c.new:SetSize(34, 34); c.new:SetTexture(I .. "INV_Misc_Spyglass_03"); c.new:SetTexCoord(.07, .93, .07, .93); c.new:SetAlpha(1)
    c.nm:ClearAllPoints(); c.nm:SetPoint("LEFT", 56, 0); c.p:Set(nil); c.nm:SetWidth(c.w - 68); c.nm:SetText(e.text or ""); c.nm:SetTextColor(ns.Theme.C("dim")); c.why:SetText(""); c.src:SetText(""); return end
  c.new:SetAlpha(1)
  if d then
    deco(c, { 1, .6, .3 }); local pw = c.p:Set(("%s-%s"):format(tostring(d.lo), tostring(d.hi)), K.GREY); local art = K.artOf(e.dungeon); c.new:ClearAllPoints(); c.new:SetPoint("LEFT", 9, 0)
    if art then c.new:SetSize(80, 44); c.new:SetTexture(art[1]); K.cover(c.new, art, 80, 44, .45) else c.new:SetSize(38, 38); c.new:SetTexture(I .. "INV_Misc_Book_09"); c.new:SetTexCoord(.07, .93, .07, .93) end
    c.nm:SetWidth(c.w - 98 - pw - 14); c.nm:SetText(d.name); c.nm:SetTextColor(ns.Theme.C("text"))
    c.why:SetText(K.hex(K.GREEN) .. e.n .. (e.n == 1 and " drop beats yours|r" or " drops beat yours|r") .. ((e.goals or 0) > 0 and ("  " .. STAR .. e.goals .. (e.goals == 1 and " goal" or " goals")) or "")); c.src:SetText(d.zone or "")
    c.Tip = function(s) K.tip(s, d.name, { ("%d armor drops there beat what you wear."):format(e.n), "Click to open it in the Dungeon journal." }) end
    return
  end
  local q, sl = K.QC[it.q or 2] or K.QC[1], slotOf(it); local pw = it.req and c.p:Set("Level " .. it.req, K.GOLD) or 0; if not it.req then c.p:Set(nil) end
  deco(c, q, c.new); local had = wear(c.old, sl or 1); c.old:SetAlpha(.7); c.new:ClearAllPoints(); c.new:SetPoint("LEFT", 51, 0); c.new:SetSize(38, 38); c.new:SetTexture(it.icon or I .. "INV_Misc_QuestionMark"); c.new:SetTexCoord(.07, .93, .07, .93)
  c.nm:SetWidth(c.w - 98 - (pw > 0 and pw + 14 or 8)); c.nm:SetText((not e.goal and ns.GearFind.IsGoal(it.id) and STAR or "") .. it.name); c.nm:SetTextColor(q[1], q[2], q[3])
  if e.goal then c.why:SetText((WORD[sl or 0] or "") .. (e.done and ("   " .. K.hex(K.GREEN) .. "done|r") or "")) else c.why:SetText((WORD[sl or 0] or "") .. "   " .. K.hex(K.GREEN) .. (it.empty and (had and "Better" or "Slot is empty") or better(it)) .. "|r") end
  c.src:SetText(tostring(it.word or ""):gsub(" L%d+$", "") .. (it.src and it.src ~= "" and it.src ~= it.word and ("  " .. it.src) or ""))
  c.Tip = function(s) local l = {}; for i = 2, #(it.tip or {}) do l[#l + 1] = it.tip[i] end
    if GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. it.id); l[#l + 1] = K.hex(K.GREY) .. (e.goal and "Click: take me there. Right-click: take it off your goals." or ns.GearFind.IsGoal(it.id) and "Right-click: take it off your goals." or "Right-click: pin it as a goal.") .. "|r"; GameTooltip:AddLine(" "); for _, x2 in ipairs(l) do GameTooltip:AddLine(x2, .8, .85, .95, true) end GameTooltip:Show() end end
end

-- ---------- where to go: the dungeons with the most upgrades you can wear now ----------
local runs, runsAt = nil, nil
local function runNext()
  local J = ns.Journal; if not (J and J.Dungeons and J.Upgrades) then return {} end
  local lv = A.Num(A.Safe(_G.UnitLevel, "player")) or 1; local key = lv .. ":" .. math.floor(A.Now() / 60)
  if runsAt == key then return runs end
  runs, runsAt = {}, key
  for _, e in ipairs(J.Dungeons()) do local lo, hi = tonumber(e.d.lo), tonumber(e.d.hi)
    if lo and hi and lv >= lo and lv <= hi + 4 then local ok, u = pcall(J.Upgrades, e.d, lv, true); if ok and type(u) == "table" and u.now > 0 then runs[#runs + 1] = { d = e.d, dungeon = e.slug, n = u.now } end end end
  table.sort(runs, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.d.name < b.d.name end); for i = #runs, 4, -1 do runs[i] = nil end
  return runs
end

function G.New()
  ns.Load("extras"); if ns.Modules.Load then pcall(ns.Modules.Load, "journal") end; K = ns.Journal.Kit
  win = W.New({ key = "gearwin", title = "Finder", w = 720, h = 640, resize = "both", minW = 690, minH = 470 }); G.win = win
  local p, GF = win.body, ns.GearFind; win.tabs2 = {}; local r = p
  win.strip = CreateFrame("Frame", nil, p); win.strip:SetPoint("TOPLEFT", 0, -156); win.strip:SetPoint("TOPRIGHT", 0, -156); win.strip:SetHeight(40)      -- 5.0.841: a banner sits above the tabs (item level now and with the best finds)
  win.slots = {}; for i, e in ipairs(STRIP) do win.slots[i] = slotButton(win.strip, e) end
  for i, e in ipairs(TABS) do local b = W.Button(r, e[2], function() win.slot = nil; win.list.off = 0; GF.Mode(e[1]) end, 70, 24); b.noIcon = true; b:SetLabel(e[2]); b.key = e[1]; b:SetPoint("TOPLEFT", (i - 1) * 73, -102); W.Tip(b, e[2], e[3], "ANCHOR_BOTTOM"); win.tabs2[i] = b end
  win.zone = W.Button(r, "All zones", function() S.Set("gearfind", "questAll", not (S.Get("gearfind", "questAll") == true)); GF.Refresh() end, 74, 24); win.zone.noIcon = true; win.zone:SetLabel("All zones"); win.zone:SetPoint("TOPLEFT", 7 * 73 + 6, -102); W.Tip(win.zone, "All zones", "Quests: look at every zone, not only the one you stand in.", "ANCHOR_BOTTOM")
  win.fresh = W.Button(r, "Refresh", GF.Refresh, 66, 24); win.fresh.noIcon = true; win.fresh:SetLabel("Refresh"); win.fresh:SetPoint("TOPRIGHT", 0, -102); W.Tip(win.fresh, "Refresh", "Look again, for example after you changed gear.", "ANCHOR_BOTTOM")
  win.styles = {}; local x = 0
  for i, e in ipairs(GF.STYLES) do local b = W.Button(r, e[2], function() S.Set("gearfind", "style", e[1]); win.list.off = 0; GF.Refresh() end, 60, 20); b.noIcon = true; b:SetLabel(e[2]); b.key = e[1]; b.flat = true; local w = W.FitButton(b, 40, 14) or 70; b:SetPoint("TOPLEFT", x, -131); x = x + w + 4; W.Tip(b, e[2], GF.STYLE_TIP[e[1]], "ANCHOR_BOTTOM"); win.styles[i] = b end
  win.list = K.grid(r, { cw = 300, h = 60, gap = 6, max = 3, step = 1, make = makeCard, paint = paintCard })
  win.list:SetPoint("TOPLEFT", 0, -206); win.list:SetPoint("BOTTOMRIGHT")
  win.OnApply = function() if win:IsShown() and not win.painting then GF.Paint() end end; win.OnResize = win.OnApply
  win:HookScript("OnShow", function() ns.Ev.On("PLAYER_EQUIPMENT_CHANGED", "gearwin", function() ns.Ev.Coalesce("gearwin", .4, function() GF.Refresh() end) end); GF.Paint() end)
  win:HookScript("OnHide", function() ns.Ev.Off("PLAYER_EQUIPMENT_CHANGED", "gearwin") end)
  return win
end
local last
function G.Paint(st, b)
  if st then last = { st, b } end
  if not (win and last) or win.painting then return end
  win.painting = true; st, b = last[1], last[2]
  local ok, err = pcall(function()
    local items = b.items or {}; local by = {}
    for _, it in ipairs(items) do local s = slotOf(it); if s then by[s] = by[s] or {}; table.insert(by[s], it) end end
    for _, x in ipairs(win.tabs2) do x:SetSelected(x.key == st.mode) end; win.zone:SetShown(st.mode == "quest"); win.zone:SetSelected(S.Get("gearfind", "questAll") == true)
    local sk = ns.GearFind.StyleKey(); for _, x in ipairs(win.styles) do x:SetSelected(x.key == sk) end
    for _, x in ipairs(win.slots) do paintSlot(x, by) end
    -- the average item level: worn now, and with the best find in every slot
    local sum, best, n, up = 0, 0, 0, 0
    for _, x in ipairs(win.slots) do
      local _, i = worn(x.sl); local il = i and i.ilvl or 0; local two = x.sl == 17 and il == 0
      if not two then n = n + 1; sum = sum + il; local f = by[x.key]; f = f and f[(x.sl == 12 or x.sl == 14) and 2 or 1]; if f and (f.ilvl or 0) > il then best = best + f.ilvl; up = up + 1 else best = best + il end end
    end
    local a1, a2 = n > 0 and sum / n or 0, n > 0 and best / n or 0
    local ng = 0; do local m = AzerothMentor5DB and AzerothMentor5DB.m; local a = m and m.goals; local k = a and A.Str(A.Safe(_G.UnitGUID, "player")); for _ in pairs(k and type(a[k]) == "table" and a[k] or {}) do ng = ng + 1 end end
    local say = not b.extra and #items == 0 and b.rows and b.rows[2] and tostring(b.rows[2].a or "") or ""; local busy = b.busy or say:find("^Reading") ~= nil or say:find("^Looking") ~= nil
    local title, line = busy and "Looking" or up == 0 and "All good" or up .. (up == 1 and " upgrade" or " upgrades"), nil
    for _, t in ipairs(TABS) do if t[1] == st.mode then line = ({ now = "For what you wear today", path = "Worn, next, and at 60", goals = "The next one first", enchant = "Your job, stats and level" })[t[1]] or t[2] end end
    if st.mode == "path" then title = "Path" elseif st.mode == "goals" then title = ng .. (ng == 1 and " goal" or " goals") elseif st.mode == "enchant" then local ne = 0; for _, x in ipairs(b.extra or {}) do if x.ench then ne = ne + 1 end end title = ne .. (ne == 1 and " enchant" or " enchants") end
    local chips = { { "Level", ("%.1f"):format(a1), nil, { "Item level", "The average of what you wear now." } } }
    if not b.extra then chips[2] = { "Best", ("%.1f"):format(a2), K.GREEN, { "With these", "The average with the best find in every slot." } } end
    chips[#chips + 1] = { "Goals", tostring(ng), K.GOLD, { "Goals", "Pieces you pinned. Click to see them." }, function() win.slot = nil; win.list.off = 0; ns.GearFind.Mode("goals") end }
    W.Banner(win, { icon = I .. "INV_Misc_Spyglass_03", tint = (not b.extra and up > 0) and K.GREEN or nil, a = title, b = line, chips = chips, bar = not b.extra and a2 > 0 and a1 / a2 or nil, barl = not b.extra and (busy and "Reading items" or up == 0 and "Nothing better found here" or ("%d of %d slots are already the best known"):format(n - up, n)) or nil, barr = "" })
    local top = b.extra and 132 or 156      -- no row of styles on Path, Goals and Enchants: the strip moves up
    win.strip:ClearAllPoints(); win.strip:SetPoint("TOPLEFT", 0, -top); win.strip:SetPoint("TOPRIGHT", 0, -top); win.list:ClearAllPoints(); win.list:SetPoint("TOPLEFT", 0, -(top + 48)); win.list:SetPoint("BOTTOMRIGHT")
    local bw = (tonumber(win:GetWidth()) or 720) - 16; local st1 = math.min(44, (bw + 4) / #win.slots); for i, x in ipairs(win.slots) do x:SetSize(st1 - 4, 40); x:ClearAllPoints(); x:SetPoint("TOPLEFT", (i - 1) * st1, 0) end
    local rows = {}
    for _, x in ipairs(win.styles) do x:SetShown(not b.extra) end
    if b.extra then
      if st.mode == "path" then for _, x in ipairs(runNext()) do local n = 0; if ns.GearFind.GoalsIn then n = ns.GearFind.GoalsIn(x.dungeon) end x.goals = n; if #rows < 2 then rows[#rows + 1] = x end end end
      for _, x in ipairs(b.extra) do local sl2 = x.path and x.path.sl or x.ench and x.ench.sl or x.item and slotOf(x.item); if not win.slot or not sl2 or sl2 == win.slot then rows[#rows + 1] = x end end
      if #rows == 0 then rows[1] = { text = "Nothing for this slot." } end
    elseif win.slot then
      for _, it in ipairs(by[win.slot] or {}) do rows[#rows + 1] = { item = it } end
      if #rows == 0 then rows[1] = { text = "Nothing better found for this slot." } end
    else
      for s2, l in pairs(by) do for i = 1, math.min(2, #l) do rows[#rows + 1] = { item = l[i], g = l[i].empty and 1e6 or l[i].pct or 0, s = s2 * 10 + i } end end
      table.sort(rows, function(a, c) if a.g ~= c.g then return a.g > c.g end return a.s < c.s end)
      if st.mode == "now" and #items > 0 then for _, x in ipairs(runNext()) do rows[#rows + 1] = x end end
      if #rows == 0 then rows[1] = { text = b.busy and "Looking..." or (b.rows and b.rows[2] and b.rows[2].a) or "Nothing here beats what you wear right now." } end
    end
    win.list.pw, win.list.ph = bw, (tonumber(win:GetHeight()) or 560) - W.HeadH() - 14 - top - 48
    win.list:Set(rows)
  end)
  win.painting = nil; if not ok then error(err, 0) end
end
ns.Mark("Items/GearWin")

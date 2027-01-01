-- The tray of the Food, Mana and Health buttons (5.0.683, laid out our own way in 5.0.698): hold Shift and point at the button, and everything you carry of that kind opens beside it as a tray of tiles,
-- strongest first, with the number it gives you under each. Food sits on the left and drinks on the right. Click a tile, or press its number, to use it.
-- The rows are the game's own secure buttons, so they are only built, shown and changed out of combat; the menu closes the moment a fight starts. Nothing listens while it is closed.
local ns = AzerothMentor5NS
local M = {}
ns.UseMenu = M
local S, A, W = ns.Settings, ns.Api, ns.Window
local MAX, TW, TH, HALF = 12, 50, 58, 6      -- tiles, their size, how many on each side
local GREEN, BLUE, GOLD = { .45, .9, .5 }, { .45, .7, 1 }, { 1, .82, .35 }
local f, cur, page      -- the window, the button's builder it is open for, the page

-- ---------- what an item gives ----------
local facts = {}
local STAT = { stamina = "Sta", spirit = "Spi", strength = "Str", agility = "Agi", intellect = "Int", ["attack power"] = "AP", ["spell power"] = "SP" }
function M.Read(text)      -- the item's own words -> { hp, hs, mp, ms, buffs = { "+4 Sta" }, well }
  local l = tostring(text or ""):lower():gsub("(%d),(%d)", "%1%2"); local r = { buffs = {} }
  local a, b = l:match("(%d+) to (%d+) health"); r.hp = a and b or l:match("(%d+) health"); r.mp = select(2, l:match("(%d+) to (%d+) mana")) or l:match("(%d+) mana")
  r.hp, r.mp = tonumber(r.hp), tonumber(r.mp)
  if r.hp and not r.mp then local both = l:match("(%d+) health and mana"); if both then r.mp = tonumber(both) end end
  local s = tonumber(l:match("over (%d+) sec")); r.secs = s
  r.well = l:find("well fed", 1, true) and true or false
  if r.well or l:find("increas", 1, true) then
    local have = {}
    for n, st in l:gmatch("(%d+) ([%a ]+)") do for w, short in pairs(STAT) do if st:find("^" .. w) and not have[short] then have[short] = true; r.buffs[#r.buffs + 1] = "+" .. n .. " " .. short end; if st:find("^" .. w .. " and ") then local o = STAT[st:match("^" .. w .. " and (%a+)") or ""]; if o and not have[o] then have[o] = true; r.buffs[#r.buffs + 1] = "+" .. n .. " " .. o end end end end
  end
  local xp = l:match("experience gained[%a ]- increased by (%d+)%%"); if xp then r.xp = "+" .. xp .. "% XP"; r.buffs[#r.buffs + 1] = r.xp end
  r.any = r.hp or r.mp or #r.buffs > 0
  return r
end
local function factsOf(id)
  if facts[id] then return facts[id] end
  local T, t = _G.C_TooltipInfo, nil
  local d = T and T.GetItemByID and A.Safe(T.GetItemByID, id)
  if type(d) == "table" and type(d.lines) == "table" then for _, l in ipairs(d.lines) do local x = l.leftText; if type(x) == "string" and not A.IsSecret(x) and x:find("^Use:") then t = (t and t .. " " or "") .. x end end end
  if not t then
    local get = (_G.C_Item and _G.C_Item.GetItemSpell) or ns.Api.Old.GetItemSpell; local _, sp = A.Safe(get, id)
    local x = sp and _G.C_Spell and _G.C_Spell.GetSpellDescription and A.Safe(_G.C_Spell.GetSpellDescription, sp); if type(x) == "string" and not A.IsSecret(x) and x ~= "" then t = x end
  end
  if not t then return nil end      -- the game has not loaded it yet: asked again a moment later
  facts[id] = M.Read(t); return facts[id]
end
-- the buffs worth a line under the tile: the ones your class uses first, XP while you level; at most two
local USES = { WARRIOR = "Str Agi Sta AP", PALADIN = "Str Int Sta Spi AP SP", HUNTER = "Agi Sta Int AP", ROGUE = "Agi Str Sta AP", PRIEST = "Spi Int Sta SP", SHAMAN = "Int Spi Str Agi Sta AP SP", MAGE = "Int Spi Sta SP", WARLOCK = "Int Sta Spi SP", DRUID = "Spi Int Agi Str Sta AP SP" }
M.Facts = factsOf
function M.Top(x)
  local o, rest = {}, {}; if not x then return o end
  local use = USES[select(2, A.Safe(_G.UnitClass, "player")) or ""] or ""; local maxed = (A.Num(A.Safe(_G.UnitLevel, "player")) or 1) >= (A.Num(A.Safe(_G.GetMaxPlayerLevel)) or 60)
  for _, b in ipairs(x.buffs) do if b == x.xp then if not maxed then table.insert(o, 1, b) end elseif use:find(b:match("%a+$") or "?", 1, true) then o[#o + 1] = b else rest[#rest + 1] = b end end
  if #o == 0 then o[1] = rest[1] or (x.well and "Well Fed") or nil end
  o[3] = nil; return o
end
local function full(kind)
  local c, m
  if kind == "hp" then c, m = A.Num(A.Safe(_G.UnitHealth, "player")), A.Num(A.Safe(_G.UnitHealthMax, "player")) else c, m = A.Num(A.Safe(_G.UnitPower, "player", 0)), A.Num(A.Safe(_G.UnitPowerMax, "player", 0)) end
  if not (c and m) then return false end
  return m == 0 or c >= m
end
-- the rows: { id, name, count, kind = "food" | "drink" | ..., f = facts, dim }
function M.Items(H)
  local out, seen = {}, {}
  local function take(src, only) for i, it in ipairs(src) do if not seen[it.id] and (not only or it.kind == only) then
    seen[it.id] = true; local x = factsOf(it.id)
    local k = it.kind; if x and k ~= "custom" and (H == ns.FoodItems) then k = x.mp and not x.hp and "drink" or "food" end
    out[#out + 1] = { id = it.id, name = it.name, count = it.count, kind = k, f = x, lvl = it.lvl, k = #out }
  end end end
  take((H.List()))
  if H == ns.FoodItems then
    if ns.ManaItems then take((ns.ManaItems.List()), "drink") end
    local low = S.Get("food", "weakFirst")
    if not H.Ordered() then table.sort(out, function(a, b)
      local x, y = a.f and (math.max(a.f.hp or 0, a.f.mp or 0)) or a.lvl, b.f and (math.max(b.f.hp or 0, b.f.mp or 0)) or b.lvl
      if x ~= y then if low then return x < y end return x > y end return a.k < b.k
    end) end
  end
  local fh, fm = full("hp"), full("mp")
  for _, it in ipairs(out) do local x = it.f; it.dim = x and x.any and #x.buffs == 0 and not x.well and ((x.hp and not x.mp and fh) or (x.mp and not x.hp and fm) or (x.hp and x.mp and fh and fm)) or false end
  return out
end

-- ---------- the window ----------
local paint
local function per(n, s) return s and s > 0 and ("  %d/s"):format(n / s + .5) or "" end
local function build()
  f = CreateFrame("Frame", "AM5UseMenu", _G.UIParent); f:SetFrameStrata("DIALOG"); f:SetClampedToScreen(true); f:EnableMouse(true); f:EnableMouseWheel(true); f:Hide()
  f.bg = W.fill(f, "BACKGROUND", "bg", .96, "card"); f.bg:SetAllPoints()
  f.title = W.text(f, "GameFontNormalSmall", "accent"); f.title:SetPoint("TOPLEFT", 10, -9); f.t2 = W.text(f, "GameFontNormalSmall", "accent"); f.mid = f:CreateTexture(nil, "ARTWORK"); f.mid:SetWidth(1); ns.Theme.Fill(f.mid, "line", 1)
  f.cog = CreateFrame("Button", nil, f); f.cog:SetSize(16, 16); f.cog:SetPoint("TOPRIGHT", -8, -8); f.cog.t = f.cog:CreateTexture(nil, "ARTWORK"); f.cog.t:SetAllPoints(); f.cog.t:SetTexture("Interface\\Buttons\\UI-OptionsButton")
  f.cog:SetScript("OnClick", function() local H = cur; M.Close(); if H then H.Order() end end); W.Tip(f.cog, "Order", "Choose which items come first, and which to skip.", "ANCHOR_RIGHT")
  f.none = W.text(f, "GameFontHighlightSmall", "dim"); f.none:SetPoint("TOPLEFT", 10, -32)
  f.rows = {}
  for i = 1, MAX do
    local r = CreateFrame("Button", "AM5UseMenuRow" .. i, f, "SecureActionButtonTemplate"); f.rows[i] = r
    r:SetSize(TW, TH)
    r:RegisterForClicks("AnyDown", "AnyUp"); r:SetAttribute("*type1", "macro"); r:SetAttribute("type", "macro")      -- "*": Shift is still held when you click
    r.bg = W.fill(r, "BACKGROUND", "panel", 1, "card"); r.bg:SetAllPoints()
    r.hl = r:CreateTexture(nil, "BORDER"); r.hl:SetAllPoints(); r.hl:SetColorTexture(1, 1, 1, .08); r.hl:Hide()
    r.ic = r:CreateTexture(nil, "ARTWORK"); r.ic:SetSize(34, 34); r.ic:SetPoint("TOP", 0, -5); r.ic:SetTexCoord(.07, .93, .07, .93)
    r.ct = r:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall"); r.ct:SetPoint("BOTTOMRIGHT", r.ic, "BOTTOMRIGHT", 0, 1); r.key = r:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall"); r.key:SetPoint("TOPLEFT", r.ic, "TOPLEFT", 1, -1); r.key:SetTextColor(1, .82, .35)
    r.val = W.text(r, "GameFontHighlightSmall", "text"); r.val:SetPoint("BOTTOMLEFT", 1, 4); r.val:SetPoint("BOTTOMRIGHT", -1, 4); r.val:SetJustifyH("CENTER"); r.val:SetWordWrap(false); r.val:ClearAllPoints(); r.val:SetPoint("TOPLEFT", 1, -41); r.val:SetPoint("TOPRIGHT", -1, -41)
    r.bf = W.text(r, "GameFontHighlightSmall", "text"); r.bf:SetPoint("TOPLEFT", r.val, "BOTTOMLEFT", 0, -1); r.bf:SetPoint("TOPRIGHT", r.val, "BOTTOMRIGHT", 0, -1); r.bf:SetJustifyH("CENTER"); r.bf:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
    r:SetScript("OnEnter", function(s) s.hl:Show(); if s.it and _G.GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. s.it.id)
      local x = s.it.f; if x then if x.hp then GameTooltip:AddLine(x.hp .. " health" .. per(x.hp, x.secs), GREEN[1], GREEN[2], GREEN[3]) end if x.mp then GameTooltip:AddLine(x.mp .. " mana" .. per(x.mp, x.secs), BLUE[1], BLUE[2], BLUE[3]) end if #x.buffs > 0 then GameTooltip:AddLine(table.concat(x.buffs, ", "), GOLD[1], GOLD[2], GOLD[3]) end end
      GameTooltip:Show() end end)
    r:SetScript("OnLeave", function(s) s.hl:Hide(); if _G.GameTooltip then GameTooltip:Hide() end end)
    r:HookScript("PostClick", function(_, _, down) if not down then ns.Sched.After(.05, M.Close) end end)
  end
  f:SetScript("OnMouseWheel", function(_, d) if f.pages > 1 then page = math.max(0, math.min(f.pages - 1, page - d)); paint() end end)
  f:SetScript("OnHide", function() ns.Ev.Off("PLAYER_REGEN_DISABLED", "usemenu"); ns.Sched.Stop("usemenu"); if not A.InCombat() then pcall(_G.ClearOverrideBindings, f) end; cur = nil end)
end
function paint()
  if not (f and cur) or A.InCombat() then return end
  local all = M.Items(cur); local isF = cur == ns.FoodItems; local side = { {}, {} }
  for _, it in ipairs(all) do local l = side[isF and it.kind == "drink" and 2 or 1]; l[#l + 1] = it end
  local two = isF and #side[2] > 0 and #side[1] > 0; if isF and #side[1] == 0 then side[1], side[2] = side[2], {} end
  local cap = two and HALF or MAX; f.pages = math.max(1, math.ceil(math.max(#side[1], #side[2]) / cap)); page = math.min(page, f.pages - 1)
  f.title:SetText(isF and ((two or #all == 0 or side[1][1].kind ~= "drink") and "Food" or "Drink") or cur.Label); f.t2:SetText("Drink")
  pcall(_G.ClearOverrideBindings, f); local keys = S.Get(cur.Mod, "menuKeys") ~= false; local waiting, i, across, down = false, 0, { 0, 0 }, 1
  local most, TH = 0, TH; for sd = 1, 2 do for k = 1, cap do local it = side[sd][page * cap + k]; if it and it.f and (it.f.hp or it.f.mp) then most = math.max(most, #M.Top(it.f)) end end end; TH = TH + most * 12      -- room for the buffs
  local n1 = math.max(0, math.min(cap, #side[1] - page * cap)); local wide1 = two and 3 or math.max(1, math.min(6, n1)); across[1] = wide1
  for sd = 1, 2 do
    for k = 1, cap do
      local it = side[sd][page * cap + k]; if not it then break end
      i = i + 1; local r = f.rows[i]; if not r then break end
      r.it = it; r:Show(); r:SetHeight(TH); local wd = sd == 1 and wide1 or 3; local col, row = (k - 1) % wd, math.floor((k - 1) / wd); down = math.max(down, row + 1)
      r:ClearAllPoints(); r:SetPoint("TOPLEFT", 7 + col * (TW + 4) + (sd == 2 and wide1 * (TW + 4) + 9 or 0), -28 - row * (TH + 4))
      r:SetAttribute("*macrotext1", "/use item:" .. it.id); r:SetAttribute("macrotext", "/use item:" .. it.id)
      local _, _, _, _, tex = A.ItemFast(it.id); r.ic:SetTexture(tex or "Interface\\Icons\\INV_Misc_QuestionMark"); if r.ic.SetDesaturated then r.ic:SetDesaturated(it.dim) end
      r.ct:SetText(it.count); r:SetAlpha(it.dim and .5 or 1); r.key:SetText(keys and i < 10 and tostring(i) or "")
      if keys and i < 10 and _G.SetOverrideBindingClick then pcall(_G.SetOverrideBindingClick, f, true, tostring(i), "AM5UseMenuRow" .. i, "LeftButton") end
      local x, t, c = it.f, "", GOLD
      if x then if x.hp and not (x.mp and x.mp > x.hp) then t, c = tostring(x.hp), GREEN elseif x.mp then t, c = tostring(x.mp), BLUE elseif #M.Top(x) > 0 then t = M.Top(x)[1] end else waiting = true end
      r.bf:SetText(x and (x.hp or x.mp) and table.concat(M.Top(x), "\n") or "")
      r.val:SetText(t); r.val:SetTextColor(c[1], c[2], c[3])
    end
  end
  for k = i + 1, MAX do f.rows[k].it = nil; f.rows[k]:Hide() end
  f.none:SetShown(i == 0); f.none:SetText("Nothing in your bags.")
  local w = 14 + math.max(wide1, 1) * (TW + 4) - 4 + (two and 9 + 3 * (TW + 4) or 0); w = math.max(w, i == 0 and 150 or 96); f:SetWidth(w); f:SetHeight(i == 0 and 56 or 32 + down * (TH + 4))
  local mx = 7 + wide1 * (TW + 4) + 2; f.t2:SetShown(two); f.mid:SetShown(two); f.t2:ClearAllPoints(); f.t2:SetPoint("TOPLEFT", mx + 10, -9); f.mid:ClearAllPoints(); f.mid:SetPoint("TOPLEFT", mx, -8); f.mid:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", mx, 8)
  if waiting and (f.tries or 0) < 4 then f.tries = (f.tries or 0) + 1; ns.Sched.After(.4, function() if f:IsShown() then paint() end end) end
end
function M.Close() if f and f:IsShown() and not A.InCombat() then f:Hide() end end
local function over(x) return x and x:IsShown() and A.Over(x, 22, -22, -10, 10) end
function M.Open(H, anchor)
  if A.InCombat() or not H then return end
  if not f then build() end
  if cur == H and f:IsShown() then return end
  cur = H; page, f.tries = 0, 0
  if _G.GameTooltip then GameTooltip:Hide() end
  f:ClearAllPoints()
  local b = anchor or H.Button(); local _, cy = b:GetCenter(); local top = (tonumber(cy) or 0) < (tonumber(_G.UIParent:GetHeight()) or 768) / 2
  if top then f:SetPoint("BOTTOM", b, "TOP", 0, 4) else f:SetPoint("TOP", b, "BOTTOM", 0, -18) end
  f:Show(); paint()
  ns.Ev.On("PLAYER_REGEN_DISABLED", "usemenu", function() if f:IsShown() then pcall(f.Hide, f) end end)      -- fires just before the game locks secure frames
  local out = 0
  ns.Sched.Every("usemenu", .15, function() if over(f) or over(b) then out = 0 else out = out + 1; if out >= 5 then M.Close() end end end)
end
-- called by the three buttons while the mouse is on them
local function want(H)
  local k = S.Get(H.Mod, "menu"); if k == "off" or A.InCombat() then return false end
  if k == "ctrl" then return A.Yes(_G.IsControlKeyDown) end      -- 5.0.815: Shift shows the details of a tooltip everywhere, so the tray opens with Ctrl
  return k == "hover" or A.Yes(_G.IsShiftKeyDown)
end
function M.Enter(H, b)
  if want(H) then M.Open(H, b); return true end
  if S.Get(H.Mod, "menu") ~= "off" then ns.Ev.On("MODIFIER_STATE_CHANGED", "usemenu", function() if want(H) then ns.Ev.Off("MODIFIER_STATE_CHANGED", "usemenu"); M.Open(H, b) end end) end
  return false
end
function M.Leave() ns.Ev.Off("MODIFIER_STATE_CHANGED", "usemenu") end
function M.Report(H)
  local L = { "Menu: " .. tostring(S.Get(H.Mod, "menu")) .. ", number keys " .. tostring(S.Get(H.Mod, "menuKeys")) }
  for i, it in ipairs(M.Items(H)) do local x = it.f; L[#L + 1] = ("  %d. %s x%d %s hp=%s mp=%s secs=%s buffs=%s well=%s%s"):format(i, it.name, it.count, it.kind, tostring(x and x.hp), tostring(x and x.mp), tostring(x and x.secs), x and table.concat(x.buffs, ",") or "?", tostring(x and x.well), it.dim and " (dim)" or "") end
  return table.concat(L, "\n")
end
ns.Mark("Helpers/UseMenu")

-- My reminders (ported from the 4.6 Custom.lua): make your own lines for the "Before you go" card: an item you want to keep in stock (flasks, potions, a favourite food)
-- or a buff you want up. Each one can be paused, limited to dungeons and raids, or removed. Nothing runs by itself: the lines are worked out only when the card is built.
-- Differs from 4.6: the lines go on the 5.0 "Before you go" card (Checks), and hiding a built-in line is that card's own switch per line (Settings > Checks and reminders).
local ns = AzerothMentor5NS
local function P46() local p, o = AzerothMentor5DB.parked46 or {}, _G.MentorNextDB; return setmetatable({}, { __index = function(_, k) if p[k] ~= nil then return p[k] end if type(o) == "table" then return o[k] end end }) end   -- 4.6 data: the parked copy, else the 4.6 file itself (the park has a size cap)
local Cu = {}
ns.Custom = Cu
local S, A, W = ns.Settings, ns.Api, ns.Window
local MAX = 12

S.Define("custom", {
  { key = "show", default = true, kind = "check", label = "Before you go", tip = "Put my reminders on the Before you go card. Off: your reminders stay saved but the card does not list them.", tab = "Card" },
})
local function list()
  local m = AzerothMentor5DB.m
  m.customList = type(m.customList) == "table" and m.customList or {}
  if not m.customImported then   -- once: the reminders you made in 4.6 (the settings migration parks them)
    m.customImported = true
    local old = P46().custom
    if type(old) == "table" and #m.customList == 0 then
      for _, c in ipairs(old) do
        if type(c) == "table" and (c.kind == "item" or c.kind == "buff") and type(c.name) == "string" and c.name ~= "" and #m.customList < MAX then
          m.customList[#m.customList + 1] = { kind = c.kind, name = c.name, min = tonumber(c.min), where = c.where == "instance" and "instance" or "any", on = c.on ~= false }
        end
      end
    end
  end
  return m.customList
end
function Cu.List() return list() end

local function clean(name)   -- a shift-clicked link becomes the plain name
  name = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if name:find("|H", 1, true) then name = name:match("%[(.-)%]") or name end
  return name
end
-- how many of an item (by name or ID) are in your bags
function Cu.Count(name)
  local id = tonumber(name)
  if id then return A.ItemCount(id) end
  local want, n = tostring(name):lower(), 0
  local C2 = _G.C_Container
  for b = 0, (tonumber(_G.NUM_TOTAL_EQUIPPED_BAG_SLOTS) or 4) do
    local slots = (C2 and C2.GetContainerNumSlots and A.Safe(C2.GetContainerNumSlots, b)) or (_G.GetContainerNumSlots and A.Safe(_G.GetContainerNumSlots, b)) or 0
    for s = 1, tonumber(slots) or 0 do
      local info = C2 and C2.GetContainerItemInfo and A.Safe(C2.GetContainerItemInfo, b, s)
      local link, cnt
      if type(info) == "table" then link, cnt = info.hyperlink, info.stackCount else link, cnt = nil, nil end
      link = A.Str(link)
      local nm = link and link:match("%[(.-)%]")
      if nm and nm:lower() == want then n = n + (tonumber(cnt) or 1) end
    end
  end
  return n
end
local function hasBuff(name)
  if _G.C_UnitAuras and _G.C_UnitAuras.GetAuraDataBySpellName then local ok, d = pcall(_G.C_UnitAuras.GetAuraDataBySpellName, "player", name, "HELPFUL"); if ok then return type(d) == "table" end end
  if _G.AuraUtil and _G.AuraUtil.FindAuraByName then local ok, n = pcall(_G.AuraUtil.FindAuraByName, name, "player", "HELPFUL"); if ok then return n ~= nil end end
  return nil
end
local function applies(c)
  if c.on == false then return false end
  if c.where == "instance" then local i = A.Safe(_G.IsInInstance); return i == true end
  return true
end

-- lines for the Before you go card: add(key, state, text). A buff is only read out of combat (auras are hidden in a fight).
function Cu.Rows(add)
  if not ns.Modules.IsOn("custom") or not S.Get("custom", "show") then return 0 end
  local n = 0
  for _, c in ipairs(list()) do
    if applies(c) then
      if c.kind == "item" then
        local have, min = Cu.Count(c.name), tonumber(c.min) or 1
        if have < min then add("custom", have == 0 and "bad" or "warn", c.name .. ": " .. have .. " left (you wanted at least " .. min .. ")."); n = n + 1
        else add("custom", "good", c.name .. ": " .. have .. "."); end
      elseif c.kind == "buff" and not A.InCombat() then
        local up = hasBuff(c.name)
        if up == false then add("custom", "warn", c.name .. " is not on you."); n = n + 1
        elseif up == true then add("custom", "good", c.name .. " is up.") end
      end
    end
  end
  return n
end

-- ---------- window ----------
local draft = { kind = "item", name = "", min = "1", where = "any" }
local win
local function refreshCard() if ns.Checks and ns.Checks.Card and ns.Modules.IsOn("checks") then pcall(ns.Checks.Card, false) end end
local paint
local function iconOf(c)
  if c.kind == "buff" then return A.SpellIcon and A.SpellIcon(c.name) or "Interface\\Icons\\Spell_Holy_WordFortitude" end
  local ic = select(5, A.ItemFast(tonumber(c.name) or c.name)); return ic or "Interface\\Icons\\INV_Misc_Bag_10"
end
local GOOD, WARN, BAD, OFF = { .4, .9, .5 }, { 1, .72, .25 }, { 1, .42, .4 }, { .55, .57, .63 }
local function state(c)      -- ready?, the word at the right, its colour
  if c.on == false then return false, "paused", OFF end
  if c.kind == "item" then local have, min = Cu.Count(c.name) or 0, tonumber(c.min) or 1; return have >= min, have .. " / " .. min, have >= min and GOOD or have == 0 and BAD or WARN end
  if A.InCombat() then return false, "fight", OFF end
  local up = hasBuff(c.name); return up == true, up and "up" or "missing", up and GOOD or WARN
end
local function build()
  win = W.New({ key = "custom", title = "My reminders", w = 440, h = 400 })
  local b = win.body
  win.help = W.text(b, "GameFontHighlightSmall", "dim"); win.help:SetPoint("TOPLEFT", 4, -102); win.help:SetWidth(416); win.help:SetJustifyH("LEFT")
  win.help:SetText("New reminder")
  win.kindItem = W.Button(b, "Item count", function() draft.kind = "item"; paint() end, 110, 22); win.kindItem:SetPoint("TOPLEFT", 0, -120)
  win.kindBuff = W.Button(b, "Buff missing", function() draft.kind = "buff"; paint() end, 110, 22); win.kindBuff:SetPoint("LEFT", win.kindItem, "RIGHT", 6, 0)
  win.where = W.Button(b, "Anywhere", function() draft.where = draft.where == "any" and "instance" or "any"; paint() end, 170, 22); win.where:SetPoint("LEFT", win.kindBuff, "RIGHT", 6, 0)
  win.nl = W.text(b, "GameFontNormalSmall", "text"); win.nl:SetPoint("TOPLEFT", 2, -148); win.nl:SetWidth(262); win.nl:SetJustifyH("LEFT"); win.nl:SetWordWrap(false)
  win.name = _G.CreateFrame("EditBox", nil, b, "InputBoxTemplate"); win.name:SetSize(250, 20); win.name:SetPoint("TOPLEFT", 6, -164); win.name:SetAutoFocus(false)
  win.name:SetScript("OnTextChanged", function(s) draft.name = s:GetText() end)
  win.name:SetScript("OnEnterPressed", function(s) s:ClearFocus() end); win.name:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
  win.ml = W.text(b, "GameFontNormalSmall", "text"); win.ml:SetPoint("TOPLEFT", 270, -148); win.ml:SetText("Fewer than")
  win.min = _G.CreateFrame("EditBox", nil, b, "InputBoxTemplate"); win.min:SetSize(40, 20); win.min:SetPoint("TOPLEFT", 276, -164); win.min:SetAutoFocus(false); win.min:SetNumeric(true)
  win.min:SetScript("OnTextChanged", function(s) draft.min = s:GetText() end)
  win.min:SetScript("OnEnterPressed", function(s) s:ClearFocus() end); win.min:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
  win.add = W.Button(b, "Add", function()
    local nm = clean(draft.name)
    if nm == "" then ns.Say("Type a name first."); return end
    if #list() >= MAX then ns.Say("That is the most reminders (" .. MAX .. "). Remove one first."); return end
    table.insert(list(), { kind = draft.kind, name = nm, min = draft.kind == "item" and (tonumber(draft.min) or 1) or nil, where = draft.where, on = true })
    draft.name = ""; win.name:SetText(""); ns.Say("Added: " .. nm); refreshCard(); paint()
  end, 70, 22); win.add:SetPoint("LEFT", win.min, "RIGHT", 14, 0)
  W.Tip(win.name, "Name", "Shift-click an item to paste it, or type its name or ID. A buff: its name exactly as it shows on your buff bar.", "ANCHOR_TOP")
  win.rows = {}
  win.empty = W.text(b, "GameFontDisableSmall", "dim"); win.empty:SetPoint("TOPLEFT", 4, -200); win.empty:SetText("No reminders yet.")
end
function paint()
  win.kindItem:SetSelected(draft.kind == "item"); win.kindBuff:SetSelected(draft.kind == "buff")
  win.where:SetLabel(draft.where == "any" and "Anywhere" or "Only in dungeons and raids")
  win.nl:SetText(draft.kind == "item" and "Item (shift-click pastes it)" or "Buff name")
  win.ml:SetShown(draft.kind == "item"); win.min:SetShown(draft.kind == "item")
  if draft.kind == "item" then win.min:SetText(tostring(draft.min or "1")) end
  local l = list(); local ok, live = 0, 0
  win.empty:SetShown(#l == 0)
  for i = 1, math.max(#l, #win.rows) do
    local c, r = l[i], win.rows[i]
    if c and not r then
      r = _G.CreateFrame("Frame", nil, win.body); r:SetSize(424, 26); r.ico = r:CreateTexture(nil, "ARTWORK"); r.ico:SetSize(20, 20); r.ico:SetPoint("LEFT", 7, 0); r.ico:SetTexCoord(.07, .93, .07, .93)
      r.t = W.text(r, "GameFontHighlightSmall", "text"); r.t:SetPoint("LEFT", 33, 0); r.t:SetWidth(186); r.t:SetJustifyH("LEFT"); r.t:SetWordWrap(false)
      r.st = W.text(r, "GameFontNormalSmall", "text"); r.st:SetPoint("LEFT", 222, 0); r.st:SetWidth(66); r.st:SetJustifyH("RIGHT")
      r.on = W.Button(r, "On", nil, 54, 20); r.on:SetPoint("LEFT", 294, 0)
      r.rm = W.Button(r, "Remove", nil, 66, 20); r.rm:SetPoint("LEFT", r.on, "RIGHT", 6, 0)
      win.rows[i] = r
    end
    if c then
      r:ClearAllPoints(); r:SetPoint("TOPLEFT", win.body, "TOPLEFT", 0, -196 - (i - 1) * 28)
      local good, word, col = state(c)
      r.ico:SetTexture(iconOf(c)); r.ico:SetDesaturated(c.on == false); r.t:SetText((c.kind == "item" and tonumber(c.name) and A.Str((A.ItemInfo(tonumber(c.name)))) or c.name) .. (c.where == "instance" and "  |cff8a90a0dungeon|r" or "")); r.st:SetText(word); r.st:SetTextColor(col[1], col[2], col[3]); W.Dress(r, { i = i, edge = col })
      if good then ok = ok + 1 end if c.on ~= false then live = live + 1 end
      r.on:SetLabel(c.on ~= false and "On" or "Paused"); r.on:SetSelected(c.on ~= false)
      r.on:SetScript("OnClick", function() c.on = (c.on == false); refreshCard(); paint() end)
      r.rm:SetScript("OnClick", function() table.remove(l, i); refreshCard(); paint() end)
      r:Show()
    elseif r then r:Hide() end
  end
  W.Banner(win, { icon = "Interface\\Icons\\INV_Misc_Note_02", a = live == 0 and (#l == 0 and "No reminders" or "All paused") or (ok .. " of " .. live .. " ready"), b = "Lines on the Before you go card", bar = live > 0 and ok / live or 0, barl = #l .. " of " .. MAX .. " used", barr = "" })
  win.fullH = math.max(276, 236 + #l * 28); win:Apply()
end
function Cu.Open()
  if not win then build() end
  win:Show(); win:Raise(); win.name:SetText(draft.name or ""); paint()
end

function Cu.Report()
  local L = { "My reminders check", ("Module on: %s. On the card: %s"):format(tostring(ns.Modules.IsOn("custom")), tostring(S.Get("custom", "show"))) }
  for i, c in ipairs(list()) do
    local state
    if c.kind == "item" then state = Cu.Count(c.name) .. " in bags" else local up = hasBuff(c.name); state = up == nil and "cannot read now" or up and "up" or "missing" end
    L[#L + 1] = ("%d. %s %s%s  on=%s  applies now=%s  now: %s"):format(i, c.kind, c.name, c.min and (" <" .. c.min) or "", tostring(c.on ~= false), tostring(applies(c)), state)
  end
  if #list() == 0 then L[#L + 1] = "No reminders saved." end
  L[#L + 1] = "Not ported: hiding the 4.6 Supplies card lines (5.0 has a switch per line in Checks and reminders instead)."
  return table.concat(L, "\n")
end
function Cu.Preview()
  ns.Preview.Show("custom", "My reminders preview", function(p)
    p:Box(0, 0, 340, 66, .09, .09, .12, .96); p:Text(8, 6, "Ready", 1, .82, .3); p:Text(8, 24, "My reminders: Flask of the Titans: 0 left", 1, .38, .38, 320); p:Text(8, 42, "My reminders: Arcane Intellect is not on you.", 1, .82, .38, 320)
  end)
end

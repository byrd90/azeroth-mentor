-- Items: what is in your bags and what to do with it. Advice only: it never deletes or equips anything, and it sells only when you press Sell (or switch auto-sell on).
-- 5.0 rewrite of the 4.6 bag review: compact grouping (first match wins), read from the shared bag cache (ns.State.Items), tooltip line through ns.Tips,
-- vendor card through ns.Dock (right-click snooze), settings declared once. Ported later with marked placeholders: collection items, alt lists, roll advice, party compare.
local ns = AzerothMentor5NS
local I = {}
ns.Items = I
local W, S = ns.Window, ns.Settings

I.Groups = {
  { key = "keep",    label = "Keep",               color = { .3, 1, .4 },   help = "Your Hearthstone, quest items and items you chose to always keep (right-click a row)." },
  { key = "upgrade", label = "Upgrade for you",    color = { 1, .82, 0 },   help = "Gear that scores higher than what you wear, or fills an empty slot." },
  { key = "collect", label = "New for collection", color = { .75, .5, 1 },   help = "Looks, pets, mounts and recipes you don't have yet." },
  { key = "collector", label = "Collector",        color = { 1, .5, 0 },     help = "Famous or rare items. Nice to keep for fun." },
  { key = "later",   label = "Save for later",     color = { .55, .85, 1 }, help = "Gear you can use once you reach the level or learn the skill." },
  { key = "alt",     label = "Wrong class",        color = { .7, .6, 1 },   help = "Only another class can use it. Keep it for an alt, or sell it." },
  { key = "use",     label = "Use it",             color = { .4, .8, 1 },   help = "Food, potions, crafting goods, recipes and containers." },
  { key = "ah",      label = "Check the AH",       color = { .4, 1, .4 },  help = "Worth more than your limit at a vendor, so it may sell for more on the Auction House." },
  { key = "vendor",  label = "Vendor",             color = { 1, .68, .2 },  help = "No other use found. Sell it to any vendor." },
  { key = "junk",    label = "Junk",               color = { .75, .75, .75 }, help = "Gray items and things worth nothing." },
  { key = "unsure",  label = "Not sure",           color = { 1, .4, .7 },   help = "The game has not told Mentor enough yet (item still loading). Look at these yourself." },
}
I.Index = {}
for i, g in ipairs(I.Groups) do I.Index[g.key] = i end

local function keepDb() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.itemsData or {}; AzerothMentor5DB.m.itemsData = d; d.keep = d.keep or {}; return d.keep end
function I.Override(id) local v = id and keepDb()[id]; if v == true or v == "keep" then return "keep" elseif v == "sell" then return "sell" end return nil end
-- right-click cycle: nothing -> always keep -> always sell -> nothing
function I.ToggleKeep(id)
  if not id then return end
  local k, cur = keepDb(), I.Override(id)
  k[id] = (cur == nil and "keep") or (cur == "keep" and "sell") or nil
  I.dirty = true
end

-- ---------- Lock (5.0.729): an item you chose to keep is locked ----------
-- Alt+left-click it in your bags, or press the Lock key (Key Bindings) with the mouse on it. A locked item has a padlock, is never sold, attached or disenchanted by Mentor, and while a
-- vendor, the mail or the auction house is open its bag slot does not take clicks (Overlay.lua), so you cannot sell it by accident either.
function I.Locked(id) return S.Get("items", "lock") ~= false and I.Override(id) == "keep" end
function I.ToggleLock(link)
  local id = type(link) == "string" and tonumber(link:match("item:(%d+)")); if not id then return false end
  local on = I.Override(id) ~= "keep"; keepDb()[id] = on and "keep" or nil; I.dirty = true
  ns.Say((on and "Locked: " or "Unlocked: ") .. link .. (on and ". It will not be sold, mailed or disenchanted." or "."))
  if ns.Gear then ns.Gear.dirty = true end
  if I.PaintBags then ns.Ev.Coalesce("bagpaint2", .05, I.PaintBags) end
  if ns.Loaded.bags and ns.Bags.Redraw then ns.Bags.Redraw() end
  if I.win and I.win:IsShown() and I.Draw then I.Draw() end
  return true
end

-- group, reason, and the full verdict for one bag record (the rules are in Verdict.lua)
local function classify(rec, info)
  local v = ns.Verdict.Classify(rec, info)
  return v.group, v.reason, v
end

-- the review: entries sorted by group, then name. Cached until the bags change.
function I.Entries()
  if I.cache and not I.dirty then return I.cache end
  local out = {}
  for _, rec in ipairs(ns.State.Items()) do
    local info = ns.Api.ItemInfo(rec.link)
    local g, why, v = classify(rec, info)
    out[#out + 1] = { rec = rec, info = info, group = g, why = why, v = v, name = info and info.name or "?", value = (v and v.value) or (info and (info.sell or 0) * (rec.count or 1)) or 0 }
  end
  table.sort(out, function(a, b) if a.group ~= b.group then return I.Index[a.group] < I.Index[b.group] end return a.name < b.name end)
  I.cache, I.dirty = out, false
  return out
end
ns.State.OnChange("bags", "items", function() I.dirty = true; if ns.Gear then ns.Gear.dirty = true end if I.win and I.win:IsShown() then I.Draw() end end)
-- the bag record for a link (so a tooltip is judged from the real bag slot: only there does the game say Soulbound for an item that bound on equip/pickup)
function I.BagRec(link)
  if type(link) ~= "string" then return nil end
  for _, rec in ipairs(ns.State.Items()) do if rec.link == link then return rec end end
  return nil
end
function I.Counts() local c = {}; for _, e in ipairs(I.Entries()) do c[e.group] = (c[e.group] or 0) + 1 end return c end
function I.VendorValue(groups)   -- coin the vendor gives for the given groups
  local v = 0; for _, e in ipairs(I.Entries()) do if groups[e.group] then v = v + e.value end end return v
end

-- ---------- tooltip: one line for the group, and the sell price ----------
-- ONE verdict line, always the first Mentor line: "Mentor: <ACTION>[ - detail]". Green = keep, blue = use, orange/gold = sell, grey = check. Everything else Mentor adds sits under it, dimmer.
local GREEN, BLUE, GOLD, ORANGE, GREY = { .3, 1, .4 }, { .4, .8, 1 }, { 1, .82, .3 }, { 1, .6, .25 }, { .7, .7, .7 }
local VERDICT = {
  upgrade = { "UPGRADE - wear it", GREEN }, keep = { "KEEP", GREEN }, later = { "KEEP - for later", GREEN }, alt = { "KEEP - for an alt", GREEN },
  collect = { "KEEP - for your collection", GREEN }, collector = { "KEEP - collector's item", GREEN }, use = { "USE", BLUE },
  ah = { "SELL - Auction House", GREEN }, vendor = { "SELL - vendor", ORANGE }, junk = { "SELL - junk", ORANGE }, unsure = { "CHECK - not sure yet", GREY },
}
ns.Tips.Add("item", "items", function(tt, data, out)
  if not ns.Modules.TipOn("items") or not S.Get("items", "tooltip") then return end
  if not ns.Modules.IsOn("items") and tt and (ns.Tips.Shows("keep", tt) or ns.Tips.Shows("sell", tt)) then return end   -- another addon (Polestar) already says it
  local link = data and data.link; if type(link) ~= "string" then return end
  local id = tonumber(link:match("item:(%d+)")); if not id then return end
  local info = ns.Api.ItemInfo(link); if not info then return end
  local g, why, v = classify(I.BagRec(link) or { id = id, link = link, count = 1, quality = info.quality }, info)
  local vd = VERDICT[g]; if not vd then return end
  local act, col = vd[1], vd[2]
  do local pet = ns.Api.PetBook(info.name); if pet and g == "use" then act = "USE - teach your " .. pet elseif pet and g == "keep" then act = "KEEP - for your " .. pet end end
  if info.loc == "INVTYPE_TRINKET" and (g == "vendor" or g == "junk" or g == "ah") then act, col = "CHECK - trinket: judge its effect, worth a Need", GREY end   -- 5.0.543: a trinket works by its effect, a stat score cannot call it junk
  if S.Get("items", "petFood") ~= false then   -- hunter: food your own pet eats
    local PW = ns.PetWatch
    local ft = PW and PW.FoodType and PW.FoodType(info.name, info.classID, info.subID)
    local pd = ft and PW.PetDiet and PW.PetDiet()
    if pd then for _, d in ipairs(pd.diet or {}) do if d == ft then act, col = "USE - food for your " .. (pd.family or pd.name or "pet"), BLUE; break end end end
  end
  -- 5.0.508/509: any item with a use effect says whether it suits this character's class (stats, mana), or which of your other characters should use it instead
  if g == "use" and act == "USE" and S.Get("items", "statFit") ~= false and tt then
    local WORDS = { "Strength", "Agility", "Stamina", "Intellect", "Spirit", "Armor", "Mana" }
    local set, first, xp = {}, nil, nil
    local tn = (tt.GetName and tt:GetName()) or "GameTooltip"
    for i = 2, math.min(tt:NumLines() or 0, 16) do
      local fs = _G[tn .. "TextLeft" .. i]; local t = fs and fs:GetText()
      if type(t) == "string" and not ns.Api.IsSecret(t) and (t:find("^Use:") or t:find("^Equip:")) then
        xp = xp or t:lower():match("experience gained[%a ]- increased by (%d+)%%")
        for _, w in ipairs(WORDS) do if t:find(w, 1, true) or (w == "Mana" and t:lower():find("mana", 1, true)) then if not set[w] then set[w] = true; first = first or w end end end
      end
    end
    local NOMANA = { WARRIOR = true, ROGUE = true }
    local USEFUL = { WARRIOR = "Strength Agility Stamina Armor", PALADIN = "Strength Intellect Stamina Spirit Armor Mana", HUNTER = "Agility Stamina Intellect Armor Mana", ROGUE = "Agility Strength Stamina Armor",
      PRIEST = "Spirit Intellect Stamina Mana", SHAMAN = "Intellect Spirit Strength Agility Stamina Armor Mana", MAGE = "Intellect Spirit Stamina Mana", WARLOCK = "Intellect Stamina Spirit Mana", DRUID = "Spirit Intellect Agility Strength Stamina Armor Mana" }
    local function suits(k) if not (k and USEFUL[k]) then return false end for w in pairs(set) do if USEFUL[k]:find(w, 1, true) then return true end end return false end
    if first then
      local me = ns.State.Player().classKey; local loc = _G.LOCALIZED_CLASS_NAMES_MALE or {}
      if xp and (tonumber(ns.State.Player().level) or 1) >= (ns.Api.Num(ns.Api.Safe(_G.GetMaxPlayerLevel)) or 60) then xp = nil end
      if xp then act = "USE - +" .. xp .. "% XP from kills" .. (suits(me) and ", and good for your " .. (loc[me] or "class") or "")      -- food that speeds up levelling is never "sell"
      elseif suits(me) then act = "USE - good for your " .. (loc[me] or "class")
      else
        local mine = {}
        local gid = ns.Api.Safe(_G.UnitGUID, "player"); for k, r in pairs(AzerothMentor5DB.alts or {}) do if type(r) == "table" and r.name and suits(r.classKey) and k ~= gid and r.classKey ~= me then mine[#mine + 1] = r.name .. (r.name == ns.State.Player().name and " (" .. (loc[r.classKey] or r.classKey) .. ")" or "") end end
        table.sort(mine)
        if #mine > 0 then act = "USE - on " .. table.concat(mine, " or ", 1, math.min(#mine, 2)) .. (#mine > 2 and " ..." or "") .. " (" .. first .. " is no use to your " .. (loc[me] or "class") .. ")"
        else act, col = "SELL - " .. first .. " is no use to your " .. (loc[me] or "class"), ORANGE end
      end
    end
  end
  local ov = I.Override(id); if ov == "keep" then act, col = "KEEP - your choice", GREEN elseif ov == "sell" then act, col = "SELL - your choice", ORANGE end
  ns.Tips.Line(out, "Mentor: " .. act, nil, col[1], col[2], col[3])
  local gear = info.classID == 2 or info.classID == 4
  -- gear your class can't use: which classes can, and which of your characters (only when it can still change hands)
  if gear and v and v.bound == false and S.Get("items", "classes") ~= false and ns.PartyGear and ns.PartyGear.CanUse then
    local me = ns.State.Player().classKey
    if me and me ~= "" and ns.PartyGear.CanUse(me, info.classID, info.subID, 60) == false then
      local order = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
      local loc, names, can = _G.LOCALIZED_CLASS_NAMES_MALE or {}, {}, {}
      for _, k in ipairs(order) do
        if ns.PartyGear.CanUse(k, info.classID, info.subID, 60) == true then can[k] = true; names[#names + 1] = loc[k] or (k:sub(1, 1) .. k:sub(2):lower()) end
      end
      if #names > 0 and #names < 8 then
        ns.Tips.Line(out, "Classes that can use it: " .. table.concat(names, ", ") .. ".", nil, .75, .85, 1)
        local mine = {}
        for g, r in pairs(AzerothMentor5DB.alts or {}) do
          if type(r) == "table" and r.classKey and can[r.classKey] and r.name then mine[#mine + 1] = ns.Api.ClassText(("%s (%s %s)"):format(r.name, loc[r.classKey] or r.classKey, tostring(r.level or "?")), r.classKey) end
        end
        table.sort(mine)
        if #mine > 0 then ns.Tips.Line(out, "You have: " .. table.concat(mine, "; ") .. ".", nil, .5, 1, .6)
        else ns.Tips.Line(out, "None of your characters is one of those classes.", nil, .7, .7, .7) end
      end
    end
  end
  if why and why ~= "" and _G.IsShiftKeyDown and _G.IsShiftKeyDown() then
    -- the Gear line below already gives this reason (and its own Why) for gear, so it is not written twice
    if not (gear and ns.Modules.IsOn("gear") and S.Get("gear", "tip")) then ns.Tips.Line(out, "Why: " .. why, nil, .8, .8, .8) end
    if v and v.conf then ns.Tips.Line(out, "How sure: " .. (({ "just a guess", "pretty sure", "sure" })[v.conf] or "just a guess") .. (v.source and (" (" .. tostring(v.source) .. ")") or ""), nil, .6, .6, .6) end
  elseif why and why ~= "" and not gear then ns.Tips.Small(out, "Hold Shift for the reason", .5, .5, .55) end   -- gear has its own Shift hint from the Gear line
end, 5)

-- ---------- quest items: starts a quest / quest started / ready to turn in ----------
local function questOf(id)
  local CC = _G.C_Container; local f = (CC and CC.GetContainerItemQuestInfo) or _G.GetContainerItemQuestInfo; if not f then return nil end
  local out
  ns.Api.EachBagSlot(function(bag, slot, info)
    if out or info.id ~= id then return end
    local ok, q = pcall(f, bag, slot)
    if ok and type(q) == "table" and tonumber(q.questID) and q.questID > 0 then out = q end
  end)
  return out
end
ns.Tips.Add("item", "itemquest", function(tt, data, out)
  if not ns.Modules.IsOn("items") or not S.Get("items", "tooltip") then return end
  local link = data and data.link; if type(link) ~= "string" then return end
  local id = tonumber(link:match("item:(%d+)")); if not id then return end
  local q = questOf(id); if not q then return end
  local QL = _G.C_QuestLog
  local name = QL and QL.GetTitleForQuestID and ns.Api.Safe(QL.GetTitleForQuestID, q.questID)
  name = type(name) == "string" and name ~= "" and (": " .. name) or ""
  local inLog = q.isActive or (QL and QL.GetLogIndexForQuestID and (tonumber(ns.Api.Safe(QL.GetLogIndexForQuestID, q.questID)) or 0) > 0)
  if not inLog then ns.Tips.Line(out, "Mentor: starts a quest" .. name, nil, 1, .82, .1)
  elseif QL and QL.IsComplete and ns.Api.Safe(QL.IsComplete, q.questID) == true then ns.Tips.Line(out, "Mentor: quest ready to turn in" .. name, nil, .3, 1, .4)
  else ns.Tips.Line(out, "Mentor: quest started" .. name, nil, .6, .8, 1) end
end, 25)

-- ---------- bag review window ----------
local ROWH = 22
function I.Draw()
  local f = I.win; if not f then return end
  local counts, sel = I.Counts(), f.sel
  for i, g in ipairs(I.Groups) do
    local b = f.gb[i]
    local n = counts[g.key] or 0
    b:SetLabel(("%s |cff%02x%02x%02x%d|r"):format(g.label, g.color[1] * 255, g.color[2] * 255, g.color[3] * 255, n)); b:SetSelected(sel == g.key); b:SetAlpha((n > 0 or sel == g.key) and 1 or .5)
    b:SetColor((sel == g.key) and { g.color[1] * .45, g.color[2] * .45, g.color[3] * .45 } or nil)
  end
  local list = {}
  for _, e in ipairs(I.Entries()) do if not sel or e.group == sel then list[#list + 1] = e end end
  local n = math.min(#list, 200)
  for i = 1, n do
    local r = f.rows[i]
    if not r then
      r = CreateFrame("Button", nil, f.content); r:SetSize(488, ROWH); r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
      r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(18, 18); r.icon:SetPoint("LEFT", 7, 0); r.icon:SetTexCoord(.07, .93, .07, .93)
      r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.name:SetPoint("LEFT", 31, 0); r.name:SetWidth(186); r.name:SetJustifyH("LEFT"); r.name:SetWordWrap(false)
      r.why = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); r.why:SetPoint("LEFT", 222, 0); r.why:SetWidth(196); r.why:SetJustifyH("LEFT"); r.why:SetWordWrap(false)
      r.val = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.val:SetPoint("RIGHT", -4, 0)
      r:SetScript("OnEnter", function(s) if s.link and GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); GameTooltip:SetHyperlink(s.link); GameTooltip:AddLine(" ", 1, 1, 1)
        local v = s.v
        if v then
          GameTooltip:AddLine(("Why (%s, from %s):"):format(({ [1] = "a guess", [2] = "likely", [3] = "sure" })[v.conf] or "likely", v.source or "Mentor"), .9, .9, .9)
          for i, r in ipairs(v.reasons) do if i <= 5 then local g = I.Groups[I.Index[r.group]]; GameTooltip:AddLine((g and g.label or r.group) .. ": " .. r.text, .75, .75, .75, true) end end
        end
        local ov = I.Override(s.id)
        GameTooltip:AddLine("Right-click: " .. (ov == nil and "always keep it" or ov == "keep" and "always sell it" or "go back to Mentor's call") .. (ov and ("  (now: always " .. ov .. ")") or ""), .6, .8, 1); GameTooltip:Show() end end)
      r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
      r:SetScript("OnClick", function(s, btn) if btn == "RightButton" and s.id then I.ToggleKeep(s.id); I.Draw() end end)
      f.rows[i] = r
    end
    local e = list[i]
    r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -(i - 1) * ROWH); r.link, r.id, r.v = e.rec.link, e.rec.id, e.v
    r.icon:SetTexture(e.rec.icon or (e.info and e.info.icon)); r.name:SetText(e.info and e.info.link or e.name)
    local g = I.Groups[I.Index[e.group]]
    r.why:SetTextColor(g.color[1], g.color[2], g.color[3]); r.why:SetText(e.why or "")
    r.val:SetText(e.value > 0 and ns.Api.Money(e.value, "colour") or ""); W.Dress(r, { i = i, edge = g.color }); r:Show()
  end
  for i = n + 1, #f.rows do f.rows[i]:Hide() end
  f.content:SetHeight(math.max(10, n * ROWH))
  f.head2:SetText(sel and I.Groups[I.Index[sel]].help or "Everything in your bags, grouped by what to do with it.")
  local used, total = ns.State.Bags(); used, total = tonumber(used) or 0, tonumber(total) or 0
  local worth = ns.Api.Money(I.VendorValue({ junk = true, vendor = true }), "colour")
  local function chip(k, label) local g = I.Groups[I.Index[k]]; return { label, tostring(counts[k] or 0), nil, { g.label, g.help } } end
  W.Banner(f, { icon = "Interface\\Icons\\INV_Misc_Bag_08", a = used .. " / " .. total, b = "Sell: " .. worth, bar = total > 0 and used / total or 0, barl = (total - used) .. " slots free", barr = "", chips = { chip("upgrade", "Upgrade"), chip("vendor", "Vendor"), chip("junk", "Junk") } })
  f.foot:SetText(#list == 0 and "Nothing in this group." or (#list .. " items" .. (#list > n and (", the first " .. n .. " shown") or "")))
end
function I.Review()
  local f = I.win
  if not f then
    f = W.New({ key = "bagreview", title = "Bag review", w = 540, h = 600 })
    f.rows, f.gb = {}, {}
    f.head2 = W.text(f.body, "GameFontHighlightSmall", "dim"); f.head2:SetPoint("TOPLEFT", 4, -102); f.head2:SetWidth(506); f.head2:SetJustifyH("LEFT")
    for i, g in ipairs(I.Groups) do
      local b = W.Button(f.body, g.label, nil, 166, 20); b:SetPoint("TOPLEFT", ((i - 1) % 3) * 170, -120 - math.floor((i - 1) / 3) * 22)
      b:SetScript("OnClick", function() f.sel = (f.sel ~= g.key) and g.key or nil; I.Draw() end); f.gb[i] = b
    end
    f.scroll = CreateFrame("ScrollFrame", "AM5Scroll_bagreview", f.body, "UIPanelScrollFrameTemplate"); ns.Window.SkinScroll(f.scroll)
    f.scroll:SetPoint("TOPLEFT", 0, -(120 + math.ceil(#I.Groups / 3) * 22 + 6)); f.scroll:SetPoint("BOTTOMRIGHT", -24, 22)      -- below however many rows of group buttons there are. 5.0.830: the second point had slipped into this comment, so the list had no height and stayed empty
    f.inset = W.fill(f.scroll, "BACKGROUND", "inset"); f.inset:SetAllPoints()
    f.content = CreateFrame("Frame", nil, f.scroll); f.content:SetSize(488, 10); f.scroll:SetScrollChild(f.content)
    f.foot = W.text(f.body, "GameFontHighlightSmall", "dim"); f.foot:SetPoint("BOTTOMLEFT", 0, 2)
    f.fitW = nil
    I.win = f
  end
  I.dirty = true; f:Show(); f:Raise(); I.Draw()
end

-- ---------- make room: the cheapest things to get rid of, advice only ----------
local ORDER = { junk = 1, vendor = 2, alt = 3, ah = 4, unsure = 9 }
function I.MakeRoom()
  local f = I.room
  if not f then
    f = W.New({ key = "makeroom", title = "Make room", w = 380, h = 300 })
    f.rows = {}
    f.less = W.Button(f.body, "-", function() S.Set("items", "roomN", math.max(1, (tonumber(S.Get("items", "roomN")) or 4) - 1)); I.MakeRoom() end, 24, 20); f.less:SetPoint("TOPLEFT", 0, 0)
    f.more = W.Button(f.body, "+", function() S.Set("items", "roomN", math.min(20, (tonumber(S.Get("items", "roomN")) or 4) + 1)); I.MakeRoom() end, 24, 20); f.more:SetPoint("LEFT", f.less, "RIGHT", 4, 0)
    f.t = W.text(f.body, "GameFontHighlightSmall", "text"); f.t:SetPoint("LEFT", f.more, "RIGHT", 8, 0)
    f.lineTypes = { { key = "value", label = "Vendor value" } }
    I.room = f
  end
  local n = tonumber(S.Get("items", "roomN")) or 4
  local list = {}
  for _, e in ipairs(I.Entries()) do if ORDER[e.group] then list[#list + 1] = e end end
  table.sort(list, function(a, b) if ORDER[a.group] ~= ORDER[b.group] then return ORDER[a.group] < ORDER[b.group] end return a.value < b.value end)
  local used, total, free = ns.State.Bags()
  f.t:SetText(("Free %d slots (you have %d free)"):format(n, free or 0))
  local shown = math.min(#list, n)
  for i = 1, shown do
    local r = f.rows[i]; if not r then r = CreateFrame("Frame", nil, f.body); r:SetSize(360, 20); r.ico = r:CreateTexture(nil, "ARTWORK"); r.ico:SetSize(16, 16); r.ico:SetPoint("LEFT", 7, 0); r.ico:SetTexCoord(.07, .93, .07, .93)
      r.t = W.text(r, "GameFontHighlightSmall", "text"); r.t:SetJustifyH("LEFT"); r.t:SetPoint("LEFT", 28, 0); r.t:SetPoint("RIGHT", -6, 0); r.t:SetWordWrap(false); f.rows[i] = r end
    local e = list[i]; r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -28 - (i - 1) * 21); r.ico:SetTexture(e.rec.icon or (e.info and e.info.icon)); W.Dress(r, { i = i, edge = I.Groups[I.Index[e.group]].color })
    r.t:SetText((e.info and e.info.link or e.name) .. (W.LineOn("makeroom", "value") and ("  " .. ns.Api.Money(e.value, "colour")) or "") .. "  |cff9a9a9a" .. I.Groups[I.Index[e.group]].label .. "|r"); r:Show()
  end
  for i = shown + 1, #f.rows do f.rows[i]:Hide() end
  f.fullH = 70 + shown * 21; f:Apply(); f:Show(); f:Raise()
end

-- ---------- sell coin: the vendor card (what you can vendor, one button), and optional auto-sell of gray items ----------
local selling
local function merchantOpen() return _G.MerchantFrame and _G.MerchantFrame.IsShown and _G.MerchantFrame:IsShown() end
-- 5.0.843: only: a list of bag records to sell instead (a group you clicked in the smart bags); locked items are never in it
function I.Sell(groups, only)
  if selling or not merchantOpen() then return 0 end
  local list = {}
  if only then for _, r in ipairs(only) do if not I.Locked(r.id) then list[#list + 1] = { rec = r, value = 0 } end end
  else for _, e in ipairs(I.Entries()) do if groups[e.group] and e.value > 0 then list[#list + 1] = e end end end
  local C = _G.C_Container
  local use = (C and C.UseContainerItem) or _G.UseContainerItem
  if not use then return 0 end
  selling = true
  local i, sold = 0, 0
  local function step()
    i = i + 1
    local e = list[i]
    if not e or not merchantOpen() then selling = false; I.dirty = true; I.MerchantCard(); return end
    -- 5.0.594: sell only what is still in that slot (a bag sort, a move or new loot since the list was made must never sell something else)
    local gl = (C and C.GetContainerItemLink) or _G.GetContainerItemLink
    local now = gl and ns.Api.Safe(gl, e.rec.bag, e.rec.slot)
    if not e.rec.link or now == e.rec.link then pcall(use, e.rec.bag, e.rec.slot); sold = sold + e.value end
    ns.Sched.After(0.12, step)
  end
  step()
  return #list
end
function I.MerchantCard()
  if not S.Get("items", "sellCard") then return end
  local junk = I.VendorValue({ junk = true })
  local vend = I.VendorValue({ vendor = true })
  local auto = S.Get("items", "autoSell")
  ns.Dock.Show("sell", {
    title = "Sell", icon = "Interface\\Icons\\INV_Misc_Coin_01", w = 270,
    tip = "What your bags are worth at this vendor. Sell only sells what is listed; nothing else is touched.",
    lineTypes = { { key = "junk", label = "Junk total" }, { key = "vendor", label = "Vendor items total" }, { key = "auto", label = "Auto-sell note" } },
    rows = {
      { type = "junk", text = "Junk: " .. ns.Api.Money(junk, "colour") },
      { type = "vendor", text = "Vendor items: " .. ns.Api.Money(vend, "colour") },
      { type = "auto", text = auto == "junk" and "Auto-sell is ON: gray items sell when you open a vendor." or "Auto-sell is off (Items settings)." },
    },
    buttons = { { "Sell junk", function() I.Sell({ junk = true }) end }, { "Sell all", function() I.Sell({ junk = true, vendor = true }) end }, { "Review", function() I.Review() end } },
  })
end
function I.SellCoin() if merchantOpen() then I.MerchantCard() else I.Review() end end
function I.OnEvent(event, a)
  if event == "QUEST_COMPLETE" then return end      -- the quest reward card (QuestPick) listens to these itself
  if event == "START_LOOT_ROLL" or event == "LOOT_OPENED" or event == "MERCHANT_UPDATE" then ns.Rolls.OnEvent(event, a); return end
  if event == "PLAYER_LEVEL_UP" or event == "PLAYER_EQUIPMENT_CHANGED" then ns.Alts.OnEvent(event); return end
  if event == "MERCHANT_SHOW" then
    I.dirty = true
    if S.Get("items", "autoSell") == "junk" then ns.Sched.After(0.3, function() I.Sell({ junk = true }) end) end
    ns.Sched.After(0.2, I.MerchantCard); ns.Sched.After(0.3, function() ns.Rolls.Paint() end)
  elseif event == "MERCHANT_CLOSED" then
    if ns.Dock and ns.Dock.Hide then ns.Dock.Hide("sell") end
  end
end

-- ---------- preview: a tooltip drawn with the same providers that add the lines in game ----------
function I.Preview()
  -- the example is the bag item whose Mentor line says the most: an upgrade first, then any advice, and never "not an upgrade" when something better is in the bags
  local link, best, n = nil, 0, 0
  for _, rec in ipairs(ns.State.Items()) do
    n = n + 1; if n > 80 then break end
    local fast = select(4, ns.Api.ItemFast(rec.link))
    if fast and fast ~= "" then
      local score = 0
      local ok, ls = pcall(ns.Tips.Collect, "item", { link = rec.link })
      if ok and type(ls) == "table" and #ls > 0 then
        score = 1
        for _, l in ipairs(ls) do
          local t = tostring(l.left or ""):lower()
          if t:find("upgrade", 1, true) and not t:find("not an upgrade", 1, true) then score = 3 elseif not t:find("not an upgrade", 1, true) and score < 2 then score = 2 end
        end
      end
      if score > best then best, link = score, rec.link end
    end
  end
  if not link then for _, rec in ipairs(ns.State.Items()) do return I.PreviewShow(rec.link) end end
  return I.PreviewShow(link)
end
function I.PreviewShow(link)
  ns.Preview.Show("items", "Item tooltip preview", function(p)
    local lines = {}
    local info = link and ns.Api.ItemInfo(link)
    lines[1] = { info and info.name or "Worn Dagger (sample)", 1, 1, 1 }
    lines[#lines + 1] = { info and ((info.type or "") .. " " .. (info.sub or "")) or "One-Hand Dagger", .8, .8, .8 }
    if link then
      for _, l in ipairs(ns.Tips.Collect("item", { link = link })) do lines[#lines + 1] = { l.left, l.r, l.g, l.b } end
    else lines[#lines + 1] = { "Mentor: Upgrade +12% (sample: put an item in your bags to see yours)", .3, 1, .4 } end
    if not (link and p.RealTip and p:RealTip(link)) then p:Tooltip(lines) end      -- 5.0.432: the real game tooltip when there is an item to show
    -- a sample bag slot drawn with the same settings the real overlay uses
    local y = p.f.maxH + 12
    p:Text(0, y, "In your bags:", .7, .7, .7)
    local x = 90
    local function slot(x0, icon, arrow, coin, a)
      p:Box(x0, y - 4, 37, 37, .12, .12, .16, 1); p:Icon(x0 + 2, y - 2, 33, icon)
      if arrow then p:Icon(x0 + 37 - ns.Items.arrowSize(), y - 4, ns.Items.arrowSize(), "Interface\\AddOns\\AzerothMentor5_Items\\arrow") end
      if coin then p:Icon(x0 + 21, y + 19, 14, "Interface\\Icons\\INV_Misc_Coin_01") end
    end
    slot(x, "Interface\\Icons\\INV_Sword_04", S.Get("gear", "arrows"), false)
    slot(x + 44, "Interface\\Icons\\INV_Misc_Bone_01", false, S.Get("items", "sellIcon"))
  end)
end

S.Define("items", {
  { key = "tooltip", default = true, kind = "check", label = "Group line", tip = "Group line in item tooltips. Says what to do with an item: keep, vendor, sell on the AH...", tab = "Tooltip" },
  { key = "lock", default = true, kind = "check", label = "Lock", tip = "Alt+left-click an item in your bags to lock it. A locked item is never sold, attached to a letter or disenchanted by Mentor, and while a vendor, the mail or the auction house is open you cannot click it by accident. Do it again to unlock. A key for it is under Key Bindings.", tab = "Bags" },
  { key = "lockIcon", default = true, kind = "check", label = "Padlock", tip = "A small padlock on locked items in your bags.", tab = "Bags" },
  { key = "sellCard", default = true, kind = "check", label = "Sell card", tip = "Sell coin card at vendors. A card with what your bags are worth here. Right-click it to snooze.", tab = "Vendor" },
  { key = "autoSell", default = "off", kind = "choice", label = "Auto-sell", tip = "Auto-sell when a vendor opens. Sells your gray items the moment a vendor window opens. Off by default; the sell card shows what was sold.", choices = { { "off", "Off" }, { "junk", "Gray items" } }, tab = "Vendor" },
  { key = "ahLimit", default = 5, kind = "slider", min = 1, max = 100, step = 1, label = "AH check over", tip = "Check the AH over (silver). Items worth more than this at a vendor are listed under Check the AH.", tab = "Bags" },
  { key = "roomN", default = 4, kind = "slider", min = 1, max = 20, step = 1, label = "Slots to free", tip = "Make room: slots to free. How many bag slots the Make room list tries to clear.", tab = "Bags" },
  { key = "classes", default = true, kind = "check", label = "Classes", tip = "Classes that can use it. On gear your class can't use: which classes can, and which of your characters.", tab = "Tooltip" },
  { key = "statFit", default = true, kind = "check", label = "Scroll fit", tip = "A stat scroll or elixir says whether the stat suits your class, or which of your other characters should use it instead." },
  { key = "petFood", default = true, kind = "check", label = "Pet food", tip = "Hunter: say when it is your pet's food. The verdict says USE - food for your pet when your pet eats it.", tab = "Tooltip" },
  { key = "sellIcon", default = true, kind = "check", label = "Sell coin", tip = "Coin on sellable bag items. Bright coin = junk, dim coin = vendor items, green coin = worth a look on the Auction House.", tab = "Bags" },
})
ns.Mark("Items/Items")

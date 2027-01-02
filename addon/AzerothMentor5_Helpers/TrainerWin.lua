-- Trainer window (ported from the 4.6 Mentor Trainer window): a compact, spellbook-style list of what your class trainer teaches, from your own trainer notebook.
-- Sections: Available now (in learning order, with cost), Coming soon, Not yet available, Learned and Ignored (folded). Search box, right-click ignores a spell, shift-click links it.
-- Opens from a tab on the spellbook, beside the class trainer (if you switch that on) or from the Trainer actions. It listens to nothing by itself: the Trainer helper calls it.
local ns = AzerothMentor5NS
local TW = {}
ns.TrainerWin = TW
local S, A, W = ns.Settings, ns.Api, ns.Window
local T = ns.Trainer
local RH = 22
local view = { query = "", fold = { learned = true, ignored = true }, off = 0, src = "class", unavail = true }
local win, rows, items = nil, {}, {}
local function say(t)      -- no chat lines: the message replaces the summary line at the bottom of the window for a few seconds
  if win and win.sum then win.sum:SetText("|cffffd24a" .. t .. "|r"); ns.Sched.After(5, function() if win and win:IsShown() then TW.Refresh() end end) end
end
local function get(k) return S.Get("trainer", k) end
local function classTok() local _, c = A.Safe(_G.UnitClass, "player"); return A.Str(c) end
local function plevel() return A.Num(A.Safe(_G.UnitLevel, "player")) or 1 end
local function hide() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.trainerData or {}; AzerothMentor5DB.m.trainerData = d; d.hide = d.hide or {}; return d.hide end
local function money(c) return A.Money(c or 0, "colour") end
local COL = { skip = { .7, .7, .75 }, bag = { .4, .9, .45 }, now = { .4, .9, .45 }, soon = { .45, .7, 1 }, later = { 1, .6, .25 } }   -- state colours stay the same in every theme; text, dim and backgrounds follow the theme
local function tc(token) return ns.Theme.C(token) end
local TITLE = { bag = "In your bags", now = "Available now", skip = "Can wait", soon = "Coming soon", later = "Not yet available", learned = "Learned", ignored = "Ignored" }

-- the sections from the notebook (a plain function: the smoke test feeds it a fake book)
function TW.Sections(book, level, gold, query, soonN, hid)
  local sec = {}
  for _, k in ipairs({ "now", "bag", "skip", "soon", "later", "learned", "ignored" }) do sec[#sec + 1] = { key = k, title = TITLE[k], color = COL[k], rows = {}, sum = 0 } end
  local by = {}; for _, s in ipairs(sec) do by[s.key] = s end
  local q = (query or ""):lower()
  local order, num = T.Order(book, level, gold), {}
  for _, e in ipairs(order) do num[e.r] = e end
  local list = {}
  for k, e in pairs(book and book.spells or {}) do list[#list + 1] = { e = e, key = k } end
  table.sort(list, function(a, b) local x, y = num[a.e], num[b.e]; if x and y then return x.n < y.n end if x then return true end if y then return false end
    if (a.e.level or 0) ~= (b.e.level or 0) then return (a.e.level or 0) < (b.e.level or 0) end return (a.e.name or "") < (b.e.name or "") end)
  for _, it in ipairs(list) do
    local e = it.e
    if (q == "" or (e.name or ""):lower():find(q, 1, true)) then
      local s
      if e.inBag then s = by.bag elseif e.used then s = by.learned elseif hid and hid[it.key] then s = by.ignored
      elseif T.Ready(e, level) then s = e.skip and by.skip or by.now elseif (e.level or 0) <= level + soonN and e.kind ~= "unavailable" then s = by.soon else s = by.later end
      s.rows[#s.rows + 1] = { e = e, key = it.key, ord = num[e], sec = s.key }
      if s.key ~= "learned" and s.key ~= "ignored" and s.key ~= "bag" then s.sum = s.sum + (e.cost or 0) end
    end
  end
  return sec
end

local function rebuild()
  for i = #items, 1, -1 do items[i] = nil end
  local cls = classTok(); local book = cls and ((view.src == "demon" and ns.Demon) and ns.Demon.Book() or T.Book())
  if not book or not next(book.spells) then TW.empty = true; return end
  TW.empty = false
  local gold = A.Num(A.Safe(_G.GetMoney)) or 0
  local hid = {}; for k, v in pairs(hide()) do if v and k:sub(1, #cls + 1) == cls .. ":" then hid[k:sub(#cls + 2)] = true end end
  TW.gold = gold
  local q = (view.query or "") ~= ""
  -- the pet divider folds are kept between visits (account-wide) unless that option is off
  local saveFold = get("petFoldSave") ~= false
  local tdb = AzerothMentor5DB.m.trainerData
  if saveFold and tdb then tdb.pfold = tdb.pfold or {}; view.pfold = tdb.pfold else view.pfoldTmp = view.pfoldTmp or {}; view.pfold = view.pfoldTmp end
  -- the demon you have out comes first and opens by itself when you bring out a different one
  local active = A.Str(A.Safe(_G.UnitCreatureFamily, "pet")); if active == "Incubus" then active = "Succubus" end      -- the same Grimoires
  if not A.Yes(_G.UnitExists, "pet") then active = nil end
  if tdb and active ~= tdb.lastActive then
    tdb.lastActive = active
    if active then for k in pairs(view.pfold) do if k:sub(-#active - 1) == ":" .. active then view.pfold[k] = nil end end end
  end
  for _, s in ipairs(TW.Sections(book, plevel(), gold, view.query, tonumber(get("soon")) or 3, hid)) do
    if #s.rows > 0 and (view.unavail or s.key == "now" or s.key == "skip" or s.key == "bag" or s.key == "learned" or s.key == "ignored") then
      local fold = (s.key == "learned" or s.key == "ignored") and view.fold[s.key] and not q
      items[#items + 1] = { head = s, folded = fold }
      if not fold and view.src == "demon" then      -- one collapsible divider per demon inside each section
        local groups, order = {}, {}
        for _, r in ipairs(s.rows) do local k = r.e.pet or "Other"; if not groups[k] then groups[k] = {}; order[#order + 1] = k end local g = groups[k]; g[#g + 1] = r end
        local pets = ns.Demon and ns.Demon.PETS or {}
        table.sort(order, function(a, b) local x, y = 99, 99; for i, k in ipairs(pets) do if k == a then x = i end if k == b then y = i end end if a == active then x = 0 end if b == active then y = 0 end return x < y end)
        for _, k in ipairs(order) do
          local key = s.key .. ":" .. k; local fz = view.pfold[key]
          items[#items + 1] = { pet = { title = (k == "Succubus" and "Succubus / Incubus" or k) .. (k == active and " (out)" or ""), n = #groups[k], key = key, folded = fz, color = s.color } }
          if not fz then for _, r in ipairs(groups[k]) do items[#items + 1] = { r = r, sec = s } end end
        end
      elseif not fold then for _, r in ipairs(s.rows) do items[#items + 1] = { r = r, sec = s } end end
    end
  end
end

-- what a spell does: the game's own text for it. Tried in order: the spell's description (looked up by id, or by name), then the trainer's own tooltip for that row (the trainer shows the text even for a spell you have not learned)
local descMemo = {}
local scanTip
local function good(t) return type(t) == "string" and not A.IsSecret(t) and t ~= "" and t end
local function trainerText(e)
  if view.src == "demon" then return nil end
  local pf = _G.ClassTrainerFrame or _G.TrainerFrame; if not (pf and pf:IsShown() and _G.GetNumTrainerServices) then return nil end
  if not scanTip then scanTip = CreateFrame("GameTooltip", "AM5TrainerScan", UIParent, "GameTooltipTemplate") end
  local n = tonumber(A.Safe(_G.GetNumTrainerServices)) or 0
  for i = 1, n do
    local sv = T.Service(i)
    if sv and sv.name == e.name and (sv.rank == e.rank or not e.rank) and sv.kind ~= "header" then
      scanTip:SetOwner(UIParent, "ANCHOR_NONE"); scanTip:ClearLines()
      if not pcall(scanTip.SetTrainerService, scanTip, i) then return nil end
      local out = {}
      for k = 2, scanTip:NumLines() do
        local fs = _G["AM5TrainerScanTextLeft" .. k]; local t = fs and good(fs:GetText())
        -- the description is the long line: cost, level, rank and "Learn" lines are short or start with those words
        if t and #t > 40 and not t:find("^Requires") and not t:find("^Cost") then out[#out + 1] = t end
      end
      scanTip:Hide()
      if #out > 0 then return table.concat(out, "\n") end
      return nil
    end
  end
end
-- the rank you already know of this spell: its description, or nil when you do not know the spell
local function knownText(e)
  local C2 = _G.C_Spell; if not (C2 and C2.GetSpellInfo and C2.GetSpellDescription) then return nil end
  local ok, inf = pcall(C2.GetSpellInfo, e.name)
  local id = ok and type(inf) == "table" and not A.IsSecret(inf.spellID) and tonumber(inf.spellID) or nil
  if not id then return nil end
  local known = (_G.IsPlayerSpell and A.Safe(_G.IsPlayerSpell, id)) or (_G.IsSpellKnown and A.Safe(_G.IsSpellKnown, id))
  if known ~= true then return nil end
  local ok2, d = pcall(C2.GetSpellDescription, id); return ok2 and good(d) or nil
end
-- the new rank's text with the known rank beside it: "reduced by 4 (|green|6|r) for 2 min". Only when both texts read the same apart from their numbers; otherwise nothing is guessed.
-- split a text into pieces: { text, number, text, number, ... text } (a number is digits, with a decimal part when one follows: 7.5, 1,500)
local function pieces(t)
  local out, pos = {}, 1
  while true do
    local a, b = t:find("%d+", pos)
    if not a then out[#out + 1] = t:sub(pos); break end
    while true do      -- 7.5 and 1,500 are one number; a full stop or comma at the end of a sentence is not part of it
      local c, d = t:find("^[%.,]%d+", b + 1)
      if c then b = d else break end
    end
    out[#out + 1] = t:sub(pos, a - 1); out[#out + 1] = t:sub(a, b); pos = b + 1
  end
  return out
end
local function withCompare(old, new)
  if not (old and new) or old == new then return new end
  local po, pn = pieces(old), pieces(new)
  if #po ~= #pn then return new end
  for i = 1, #pn, 2 do if po[i] ~= pn[i] then return new end end      -- the words differ: the texts are not the same spell text, nothing is guessed
  local out, any = {}, false
  for i = 1, #pn do
    if i % 2 == 0 and po[i] ~= pn[i] then any = true; out[#out + 1] = po[i] .. " |cff40ff60(" .. pn[i] .. ")|r" else out[#out + 1] = pn[i] end
  end
  return any and table.concat(out) or new
end
local function descText(e)
  local key = tostring(e.name) .. "|" .. tostring(e.rank)
  if descMemo[key] then return descMemo[key] end
  local txt
  if not ns.AbilityText and ns.Modules and ns.Modules.Load then pcall(ns.Modules.Load, "classguide") end
  local fromTrainer
  -- 5.0.268: a spell you can train a new rank of: the trainer's own text is for the NEW rank, so it comes first (the guide text is the rank you already know)
  if not e.used and not e.inBag and get("rankcmp") ~= false and knownText(e) then local tt = trainerText(e); if tt then txt, fromTrainer = tt, true end end
  if not txt and ns.AbilityText then txt = good(ns.AbilityText(e.name)) end
  if not txt then txt = trainerText(e); fromTrainer = txt ~= nil end      -- the trainer's own text is for THIS rank; looking the name up gives the rank you already know
  if not txt then
    local C2 = _G.C_Spell
    local id = tonumber(e.spellID or e.spell or e.id)
    if not id and C2 and C2.GetSpellInfo then local ok, inf = pcall(C2.GetSpellInfo, e.name); if ok and type(inf) == "table" and not A.IsSecret(inf.spellID) then id = tonumber(inf.spellID) end end
    if id and C2 and C2.GetSpellDescription then
      local ok, d = pcall(C2.GetSpellDescription, id); txt = ok and good(d) or nil
      if not txt and C2.RequestLoadSpellData then pcall(C2.RequestLoadSpellData, id) end      -- the text arrives a moment later: the next hover has it
    end
  end
  if txt and fromTrainer and not e.used and not e.inBag and get("rankcmp") ~= false then txt = withCompare(knownText(e), txt) end
  if txt then descMemo[key] = txt end
  return txt
end
-- the rank you know of this spell ("Rank 3"), or nil
local function knownRank(e)
  local C2 = _G.C_Spell; if not (C2 and C2.GetSpellInfo) then return nil end
  local ok, inf = pcall(C2.GetSpellInfo, e.name)
  local id = ok and type(inf) == "table" and not A.IsSecret(inf.spellID) and tonumber(inf.spellID) or nil
  if not id then return nil end
  local known = (_G.IsPlayerSpell and A.Safe(_G.IsPlayerSpell, id)) or (_G.IsSpellKnown and A.Safe(_G.IsSpellKnown, id))
  if known ~= true then return nil end
  local sub = C2.GetSpellSubtext and A.Safe(C2.GetSpellSubtext, id) or (_G.GetSpellSubtext and A.Safe(_G.GetSpellSubtext, id))
  return good(sub) or "known"
end
local function tip(b)
  local r = b.item and b.item.r; if not (r and GameTooltip) then return end
  local e = r.e
  GameTooltip:SetOwner(b, "ANCHOR_RIGHT"); GameTooltip:SetText(e.name .. (e.rank and ("  (" .. e.rank .. ")") or ""))
  do
    local txt = descText(e)
    if txt then GameTooltip:AddLine(txt, 1, 1, 1, true) end
    if not e.used and not e.inBag and get("rankcmp") ~= false then   -- 5.0.268: what you have now against what this rank gives
      local kr = knownRank(e)
      if kr then
        local now = (kr ~= "known") and kr or "your current rank"
        GameTooltip:AddLine(("Rank: %s  >  %s"):format(now, e.rank or "a higher rank"), .4, .9, .45)
        local old = knownText(e)
        if old and not (txt and txt:find("|cff40ff60(", 1, true)) then GameTooltip:AddLine("You have now: " .. old, .6, .6, .65, true) end
      end
    end
  end
  if e.inBag then GameTooltip:AddLine("Bought: this Grimoire is in your bags. Use it with that demon out to teach it the spell.", .4, .9, .45, true)
  elseif e.used then GameTooltip:AddLine("You know this spell.", .4, .9, .45)
  else
    GameTooltip:AddLine("Needs level " .. (e.level or 0), 1, 1, 1)
    GameTooltip:AddDoubleLine("Training cost", money(e.cost), 1, 1, 1, 1, .82, .2)
    if r.ord then
      local t = T.TIER[r.ord.tier]
      GameTooltip:AddLine(("Learn #%d: %s%s"):format(r.ord.n, t and t[1] or "", r.ord.up and " (a stronger rank of a spell you use)" or ""), .7, .7, .75, true)
      if not r.ord.afford then GameTooltip:AddLine("Save up " .. money(r.ord.need) .. " more.", 1, .6, .25) end
    end
    if e.worth and ns.Demon then GameTooltip:AddLine(ns.Demon.WORTHTEXT[e.worth], .62, .85, 1, true) end
    if view.src == "demon" and get("demonbest") ~= false and e.rank and e.rank ~= "Rank 1" then GameTooltip:AddLine("You do not need the lower ranks.", .7, .7, .75, true) end
    if r.sec == "now" or r.sec == "skip" then GameTooltip:AddLine(view.src == "demon" and "Click twice to buy (at the demon trainer)." or "Click twice to train (at the trainer).", .4, .9, .45) end
    GameTooltip:AddLine((r.sec == "ignored" and "Right-click to bring it back." or "Right-click to ignore this spell.") .. "  Shift-click links it.", .58, .6, .67, true)
  end
  GameTooltip:Show()
end
-- train or buy one spell from the window that is open (class trainer: BuyTrainerService; demon trainer: BuyMerchantItem). Only on a click you made, only while that window is open.
function TW.Buy(e, quiet)
  if view.src == "demon" then
    -- the game's own window is only hidden while this one is open, so what counts is whether the trainer's goods are there to buy from
    local nItems = tonumber(A.Safe(_G.GetMerchantNumItems)) or 0
    local i = nItems > 0 and ns.Demon and ns.Demon.Index(e) or nil
    if nItems == 0 then say("The demon trainer closed. Talk to the demon trainer again (the list stays here)."); return end
    if not i then say("This Grimoire is not in the demon trainer's goods right now."); return end
    pcall(_G.BuyMerchantItem, i, 1)
  else
    local pf = _G.ClassTrainerFrame or _G.TrainerFrame
    if not (pf and pf:IsShown() and _G.BuyTrainerService) then say("Open your class trainer first."); return end
    local n = tonumber(A.Safe(_G.GetNumTrainerServices)) or 0
    for i = 1, n do local sv = T.Service(i); if sv and sv.name == e.name and sv.rank == e.rank and sv.kind ~= "header" then pcall(_G.BuyTrainerService, i); break end end
  end
  if quiet then return end
  ns.Sched.After(0.6, function() if view.src == "demon" and ns.Demon then ns.Demon.OnEvent() else T.Scan() end TW.Refresh() end)
  ns.Sched.After(1.8, TW.Refresh)      -- the bought Grimoire reaches the bags a moment later: the list takes it off Available now
end
-- Train all: every spell under Available now that you can pay for, one after another (a short wait between, the list moves when one is learned). Press twice: the first press says what it will cost.
local function readyList()
  local book = classTok() and ((view.src == "demon" and ns.Demon) and ns.Demon.Book() or T.Book()); if not book then return {}, 0 end
  local out, cost = {}, 0
  local h, cls, off = hide(), classTok(), {}; for k, e in pairs(book.spells) do if h[cls .. ":" .. k] then off[e] = true end end      -- what you ignored is not bought
  for _, o in ipairs(T.Order(book, plevel(), A.Num(A.Safe(_G.GetMoney)) or 0)) do if not off[o.r] then out[#out + 1] = o.r; cost = cost + (o.r.cost or 0) end end
  return out, cost
end
local function openNow()
  if view.src == "demon" then return (tonumber(A.Safe(_G.GetMerchantNumItems)) or 0) > 0 end
  local pf = _G.ClassTrainerFrame or _G.TrainerFrame; return pf and pf:IsShown()
end
function TW.TrainAll()
  if not openNow() then say(view.src == "demon" and "Open the demon trainer first." or "Open your class trainer first."); return end
  local list, cost = readyList()
  if #list == 0 then return end
  if not TW.allArmed then
    TW.allArmed = true; win.all:SetLabel("Sure? " .. A.Money(cost))
    say(("Train all: %d spells, %s. Press again."):format(#list, A.Money(cost)))
    ns.Sched.After(4, function() TW.allArmed = nil; if win then win.all:SetLabel("Train all") end end); return
  end
  TW.allArmed = nil; win.all:SetLabel("Train all")
  local i = 0
  local function step()
    i = i + 1; local e = list[i]
    if not e or not openNow() then ns.Sched.After(0.4, function() if view.src == "demon" and ns.Demon then ns.Demon.OnEvent() else T.Scan() end TW.Refresh() end); return end
    if (e.cost or 0) <= (A.Num(A.Safe(_G.GetMoney)) or 0) then TW.Buy(e, true) end
    ns.Sched.After(0.5, step)
  end
  step()
end
-- Replace the trainer window: while What's training is open at a trainer, the game's own trainer / merchant window is made invisible (it stays open underneath, so training and buying still work) and shows again when you close What's training.
local hidden = {}
function TW.Restore() for f in pairs(hidden) do hidden[f] = nil; if f.SetAlpha then f:SetAlpha(1) end if f.EnableMouse then f:EnableMouse(true) end end end
function TW.Replacing() return get("replace") and ((win and win:IsShown()) or TW.pending) and true or false end
local hooked = {}
function TW.Replace()
  TW.Restore()
  if not TW.Replacing() then return end
  local f = view.src == "demon" and _G.MerchantFrame or (_G.ClassTrainerFrame or _G.TrainerFrame)
  if f and f:IsShown() then hidden[f] = true; f:SetAlpha(0); f:EnableMouse(false) end
  if f and not hooked[f] and f.HookScript then hooked[f] = true; pcall(f.HookScript, f, "OnShow", function() TW.Replace() end) end      -- the game's window opening is hidden in the same moment, not a second later
  if ns.Trainer and ns.Trainer.Badges then pcall(ns.Trainer.Badges) end      -- the numbers over the game's rows go with it
end
local function click(b, btn)
  local it = b.item; if not it then return end
  if it.head then local k = it.head.key; if k == "learned" or k == "ignored" then view.fold[k] = not view.fold[k]; TW.Refresh() end return end
  if it.pet then view.pfold[it.pet.key] = (not view.pfold[it.pet.key]) or nil; TW.Refresh(); return end
  local r = it.r
  if btn == "LeftButton" and (r.sec == "now" or r.sec == "skip") and not (IsShiftKeyDown and IsShiftKeyDown()) then
    -- the row is told apart by its name and rank, not by the row object: the list is rebuilt whenever your money, bags or spells change, which made the second click look like a new row
    local id = tostring(r.key or (r.e.name .. ":" .. tostring(r.e.rank)))
    if TW.armed ~= id then
      TW.armed = id; TW.armStamp = (_G.GetTime and _G.GetTime()) or 0; local stamp = TW.armStamp
      say("Click again to " .. (view.src == "demon" and "buy " or "train ") .. r.e.name .. " (" .. A.Money(r.e.cost or 0) .. ")")
      ns.Sched.After(6, function() if TW.armed == id and TW.armStamp == stamp then TW.armed = nil end end); return end
    TW.armed = nil; TW.Buy(r.e); return
  end
  if btn == "RightButton" then
    if r.e.used then return end
    local h, k = hide(), classTok() .. ":" .. r.key
    h[k] = (not h[k]) or nil
    TW.Refresh()
  elseif IsShiftKeyDown and IsShiftKeyDown() and _G.ChatEdit_InsertLink then
    local link = ns.Api.Old.GetSpellLink and A.Safe(ns.Api.Old.GetSpellLink, r.e.name, r.e.rank)
    if type(link) == "string" then pcall(_G.ChatEdit_InsertLink, link) end
  end
end
local function paint(b)
  local it = b.item
  b.icon:Hide(); b.num:SetText(""); b.bg:SetColorTexture(0, 0, 0, 0)
  if not it then return end
  if not it.head then local s = it.r and it.r.sec; W.Dress(b, { i = b.am5i or 0, edge = s == "now" and { .4, .9, .45 } or s == "bag" and { .4, .8, 1 } or nil }) end
  if it.head then
    local s = it.head; local c = s.color
    if not c then local r, g, bl = tc("dim"); c = { r, g, bl } end
    W.Dress(b, { head = true, rgb = c })
    b.name:SetText(s.title .. "  |cff9a9eac" .. #s.rows .. "|r" .. ((s.key == "learned" or s.key == "ignored") and (it.folded and "  (click to show)" or "  (click to hide)") or ""))
    b.name:SetTextColor(c[1], c[2], c[3])
    b.right:SetText((s.key == "now" or s.key == "skip" or s.key == "soon" or s.key == "later") and s.sum > 0 and money(s.sum) or ""); b.right:SetTextColor(1, .82, .2)
    return
  end
  if it.pet then
    local c = it.pet.color or { .7, .7, .75 }
    b.bg:SetColorTexture(c[1], c[2], c[3], .05)
    b.name:SetText((it.pet.folded and "+ " or "- ") .. it.pet.title .. "  |cff9a9eac" .. it.pet.n .. "|r"); b.name:SetTextColor(tc("text")); b.right:SetText("")
    local ic = A.DEMONICON[it.pet.key:match(":(.+)$") or ""]; if ic then b.icon:Show(); b.icon:SetTexture(ic); b.icon:SetDesaturated(false) end
    return
  end
  local r = it.r; local e = r.e
  b.icon:Show(); b.icon:SetTexture(e.icon or "Interface\\Icons\\INV_Misc_QuestionMark"); b.icon:SetDesaturated(r.sec == "learned" or r.sec == "ignored")
  b.name:SetText(e.name .. (e.rank and ("  |cff8d92a0" .. e.rank .. "|r") or ""))
  if r.sec == "now" then
    if r.ord then b.num:SetText(r.ord.n); b.num:SetTextColor(.4, .9, .45) end
    b.name:SetTextColor(tc("text"))
    b.right:SetText((e.cost or 0) == 0 and (view.src == "demon" and "..." or "Free") or money(e.cost)); b.right:SetTextColor(1, .82, .2)
  elseif r.sec == "skip" then
    b.name:SetTextColor(tc("dim")); b.right:SetText((e.cost or 0) == 0 and "..." or money(e.cost)); b.right:SetTextColor(tc("dim"))
  elseif r.sec == "bag" then
    b.name:SetTextColor(tc("text")); b.right:SetText("In bags"); b.right:SetTextColor(.4, .9, .45)
  elseif r.sec == "learned" or r.sec == "ignored" then
    b.name:SetTextColor(tc("dim")); b.right:SetText(r.sec == "ignored" and "Ignored" or ""); b.right:SetTextColor(tc("dim"))
  else
    b.name:SetTextColor(tc("dim")); b.right:SetText((e.kind == "unavailable" and (e.level or 0) <= plevel()) and (view.src == "demon" and "Not usable yet" or "Needs an earlier one") or ("Level " .. (e.level or 0))); b.right:SetTextColor(1, .82, .2)
  end
end

local function build()
  if win then return win end
  win = W.New({ key = "trainerwin", title = "What's training", w = 340, h = 440 })
  win.lineTypes = nil
  local box = CreateFrame("EditBox", nil, win.body); box:SetAutoFocus(false); box:SetFontObject("ChatFontNormal"); box:SetTextInsets(8, 8, 0, 0); box:SetHeight(24); box:SetMaxLetters(30)
  box:SetPoint("TOPLEFT", 0, 0); box:SetPoint("TOPRIGHT", -150, 0)
  box.bg = box:CreateTexture(nil, "BACKGROUND"); box.bg:SetAllPoints(); ns.Theme.Fill(box.bg, "inset")
  box.hint = box:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); box.hint:SetPoint("LEFT", 8, 0); box.hint:SetText("Search spells (Enter)"); ns.Theme.Text(box.hint, "dim")
  box:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
  box:SetScript("OnTextChanged", function(s) s.hint:SetShown((s:GetText() or "") == "") end)
  box:SetScript("OnEnterPressed", function(s) s:ClearFocus(); view.query = s:GetText() or ""; view.off = 0; TW.Refresh() end)
  win.box = box
  win.bSrc = W.Button(win.body, "Class", function() view.src = (view.src == "demon") and "class" or "demon"; view.off = 0; TW.Refresh() end, 70, 24); win.bSrc:SetPoint("TOPRIGHT", 0, 0)
  win.bAv = W.Button(win.body, "Unavail", function() view.unavail = not view.unavail; view.off = 0; TW.Refresh() end, 74, 24); win.bAv:SetPoint("RIGHT", win.bSrc, "LEFT", -4, 0);
  W.Tip(win.bSrc, "Class or Demon", "Switches the list between your class trainer's spells and the Grimoires the demon trainer sells (Warlock). Each shows what you wrote down at the last visit.")
  W.Tip(win.bAv, "Not available", "Shows or hides what you cannot learn yet. Spells you already know sit under Learned, folded.")
  win.all = W.Button(win.body, "Train all", function() TW.TrainAll() end, 84, 20); win.all:SetPoint("BOTTOMRIGHT", 0, 0)
  W.Tip(win.all, "Train all", "Trains every spell under Available now that you can pay for, one after another. Press twice: the first press shows the cost. At the demon trainer it buys only the best rank of each Grimoire, and leaves what is under Can wait or Ignored. Needs the trainer window open.", "ANCHOR_TOP")
  win.sum = win.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); win.sum:SetPoint("BOTTOMLEFT", 2, 0); win.sum:SetPoint("BOTTOMRIGHT", -90, 0); win.sum:SetJustifyH("LEFT"); ns.Theme.Text(win.sum, "dim")
  win.list = CreateFrame("Frame", nil, win.body); win.list:SetPoint("TOPLEFT", 0, -30); win.list:SetPoint("BOTTOMRIGHT", 0, 18); win.list:EnableMouseWheel(true)
  win.list:SetScript("OnMouseWheel", function(_, d) view.off = math.max(0, view.off - d * 3); TW.Refresh() end)
  win.empty = win.list:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); win.empty:SetPoint("TOPLEFT", 4, -4); win.empty:SetPoint("TOPRIGHT", -4, -4); win.empty:SetJustifyH("LEFT")
  win.empty:SetText("Nothing written down yet. Open your class trainer once and Mentor writes down what it teaches.")
  ns.Theme.Watch(win.empty, function(fs) local r, g, b = tc("dim"); fs:SetTextColor(r, g, b) end)
  ns.Theme.Watch(win.list, function() TW.Refresh() end)   -- a new theme or accent repaints the rows
  win:HookScript("OnShow", function() TW.Refresh(); TW.Replace() end)
  win:HookScript("OnHide", function() TW.Restore() end)
  return win
end
local function row(i)
  local b = rows[i]; if b then return b end
  b = CreateFrame("Button", nil, win.list); b:SetHeight(RH); b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:SetPoint("TOPLEFT", 0, -(i - 1) * RH); b:SetPoint("TOPRIGHT", 0, -(i - 1) * RH)
  b.bg = b:CreateTexture(nil, "BACKGROUND"); b.bg:SetAllPoints()
  b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetSize(18, 18); b.icon:SetPoint("LEFT", 6, 0); b.icon:SetTexCoord(.07, .93, .07, .93)
  b.num = b:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall"); b.num:SetPoint("BOTTOMRIGHT", b.icon, "BOTTOMRIGHT", 3, -1)
  b.right = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.right:SetPoint("RIGHT", -6, 0); b.right:SetJustifyH("RIGHT")
  b.name = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.name:SetPoint("LEFT", b.icon, "RIGHT", 6, 0); b.name:SetPoint("RIGHT", b.right, "LEFT", -6, 0); b.name:SetJustifyH("LEFT"); b.name:SetWordWrap(false)
  b:SetScript("OnEnter", function(s) tip(s) end)
  b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  b:SetScript("OnClick", click)
  rows[i] = b; b.am5i = i
  return b
end
function TW.Refresh()
  if not (win and win:IsShown()) then return end
  local hasDemon = ns.Demon and ns.Demon.Book() ~= nil and classTok() == "WARLOCK"
  if not hasDemon then view.src = "class" end
  win.bSrc:SetShown(hasDemon and true or false); win.bSrc:SetLabel(view.src == "demon" and "Demon" or "Class"); win.bSrc:SetSelected(view.src == "demon")
  win.bAv:SetLabel(view.unavail and "Unavail: On" or "Unavail: Off"); win.bAv:SetSelected(view.unavail)
  win.box:SetPoint("TOPRIGHT", hasDemon and -150 or -78, 0)
  rebuild()
  win.title:SetText(view.src == "demon" and "What's training: demon trainer" or "What's training")
  win.empty:SetShown(TW.empty and true or false)
  -- the window is as tall as its rows (at least 6, at most 18), so a short list leaves no empty space
  local vis = math.max(6, math.min(#items, 18))
  win.fullH = 32 + 30 + vis * RH + 30 + 8; win:Apply()
  local rl = readyList(); win.all:SetShown(#rl > 0 and true or false); win.all:SetAlpha(openNow() and 1 or .45)
  view.off = math.max(0, math.min(view.off, math.max(0, #items - vis)))
  for i = 1, vis do
    local b = row(i); local it = items[view.off + i]
    b.item = it; b:SetShown(it ~= nil); if it then paint(b) end
  end
  for i = vis + 1, #rows do rows[i]:Hide() end
  local book = classTok() and ((view.src == "demon" and ns.Demon) and ns.Demon.Book() or T.Book()); local p = book and T.Plan(book, plevel(), TW.gold or 0)
  win.sum:SetText(p and (("|cff66e673%d|r ready for %s%s   Still to come: %d"):format(#p.now, #p.now > 0 and money(p.cost) or "nothing", (#p.now > 0 and not p.enough) and ("  |cffff6655(short " .. money(p.short) .. ")|r") or "", #p.next)) or "")
end
function TW.Open(force) if not force and not (ns.Modules.IsOn("trainer") and get("win")) then return end build(); win:Show(); win:Raise(); TW.pending = nil; TW.Refresh(); TW.Replace() end
function TW.Close() if win then win:Hide() end end
function TW.IsOpen() return win ~= nil and win:IsShown() end
function TW.Toggle() if win and win:IsShown() then win:Hide() else TW.Open() end end
function TW.OnEvent(ev)
  if ev == "demon" then
    if get("win") and get("auto") then if not (win and win:IsShown()) then TW.auto = true end view.src = "demon"; TW.Open() else TW.Refresh() end
  elseif ev == "merchantclosed" then if TW.auto and view.src == "demon" then TW.auto = nil; TW.Close() end view.src = "class"; TW.Restore()
  elseif ev == "TRAINER_SHOW" then view.src = "class";
    TW.pending = (get("win") and get("auto") and not A.Yes(_G.IsTradeskillTrainer)) or nil      -- What's training is about to open: the game's window is hidden from its first frame
    ns.Sched.After(3, function() if TW.pending and not (win and win:IsShown()) then TW.pending = nil; TW.Restore(); if ns.Trainer and ns.Trainer.Badges then pcall(ns.Trainer.Badges) end end end)
    ns.Sched.After(0, TW.Replace); ns.Sched.After(0.1, TW.Replace); ns.Sched.After(0.7, TW.Replace); ns.Sched.After(1.5, TW.Replace)      -- the game builds its trainer window late and can show it again: hide it again
    if get("win") and get("auto") and not A.Yes(_G.IsTradeskillTrainer) then ns.Sched.After(0.5, function() if not (win and win:IsShown()) then TW.auto = true end TW.Open() end) end
  elseif ev == "TRAINER_CLOSED" then TW.pending = nil; if TW.auto then TW.auto = nil; TW.Close() end
  else TW.Refresh(); TW.Replace() end
end

-- a tab on the side of the spellbook, like the school tabs
local tab
local function place()
  local sb = _G.SpellBookFrame; if not (tab and sb) then return end
  tab:ClearAllPoints()
  local last
  for i = 1, 12 do local t = _G["SpellBookSkillLineTab" .. i]; if t and t:IsShown() then last = t end end
  if last then tab:SetPoint("TOPLEFT", last, "BOTTOMLEFT", 0, -17) else tab:SetPoint("TOPLEFT", sb, "TOPRIGHT", -32, -60) end
  tab:SetShown(get("tab") and get("win") and ns.Modules.IsOn("trainer") and true or false)
end
function TW.Tab()
  local sb = _G.SpellBookFrame
  if not sb then return end
  if not tab then
    if not (get("tab") and get("win")) then return end
    tab = CreateFrame("CheckButton", "AM5TrainerTab", sb); tab:SetSize(32, 32)
    tab.ic = tab:CreateTexture(nil, "ARTWORK"); tab.ic:SetPoint("TOPLEFT", 2, -2); tab.ic:SetPoint("BOTTOMRIGHT", -2, 2); tab.ic:SetTexture("Interface\\Icons\\INV_Misc_Book_09"); tab.ic:SetTexCoord(.07, .93, .07, .93)
    if tab.SetCheckedTexture then tab:SetCheckedTexture("Interface\\Buttons\\CheckButtonHilight") end
    if tab.SetHighlightTexture then tab:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD") end
    tab:SetScript("OnClick", function(s) TW.Toggle(); s:SetChecked(win and win:IsShown() or false) end)
    W.Tip(tab, "What's training", "Spells your class trainer teaches: what you can learn now, what is coming, with costs.")
    sb:HookScript("OnShow", function() place(); ns.Sched.After(0.2, place) end)
  end
  place()
end
ns.Ev.Login("trainerwin", function() ns.Sched.After(3, TW.Tab) end)

function TW.Report()
  local L = { ("Trainer window: on=%s auto=%s tab=%s open=%s items=%d empty=%s"):format(tostring(get("win")), tostring(get("auto")), tostring(get("tab")), tostring(win and win:IsShown() or false), #items, tostring(TW.empty)) }
  for _, it in ipairs(items) do if it.head then L[#L + 1] = "  " .. it.head.title .. " (" .. #it.head.rows .. ")" end end
  return table.concat(L, "\n")
end
ns.Mark("Helpers/TrainerWin")

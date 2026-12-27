-- Crafts (ported from the 4.6 Crafts): "you have the reagents to craft ... now". Mentor reads your recipes whenever you open a profession window (the game only shows them then),
-- remembers what each one needs, and counts your bags live. One card per profession, with the profession's own icon. Advice only: it never crafts anything.
local ns = AzerothMentor5NS
local C = {}
ns.Crafts = C
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("crafts", k) end
local function str(v) return type(v) == "string" and v ~= "" and not A.IsSecret(v) end
local function num(v) return type(v) == "number" and not A.IsSecret(v) end
local function store() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; AzerothMentor5DB.m.crafts = AzerothMentor5DB.m.crafts or {}; return AzerothMentor5DB.m.crafts end
local function hasProf(name) local m = ns.State.Professions(); for n in pairs(m) do if n:lower() == tostring(name or ""):lower() then return true end end return next(m) == nil end
local function idOf(link) if not str(link) then return nil end return tonumber(link:match("item:(%d+)")) end
local OLD = { optimal = 0, medium = 1, easy = 2, trivial = 3 }   -- how much skill a recipe still gives: 0 orange, 1 yellow, 2 green, 3 gray

-- ---------- reading the recipes ----------
local function newApi()
  local T = _G.C_TradeSkillUI
  if not (T and T.GetAllRecipeIDs and T.GetRecipeInfo and T.GetRecipeSchematic) then return nil end
  local ok, ids = pcall(T.GetAllRecipeIDs)
  if not (ok and type(ids) == "table" and #ids > 0) then return nil end
  local prof
  if T.GetBaseProfessionInfo then local o, p = pcall(T.GetBaseProfessionInfo); if o and type(p) == "table" and str(p.professionName) then prof = p.professionName end end
  if not prof and T.GetTradeSkillLine then local o, _, nm = pcall(T.GetTradeSkillLine); if o and str(nm) then prof = nm end end
  local list = {}
  for i = 1, math.min(#ids, 600) do
    local o, info = pcall(T.GetRecipeInfo, ids[i])
    if o and type(info) == "table" and info.learned ~= false and str(info.name) then
      local o2, sch = pcall(T.GetRecipeSchematic, ids[i], false)
      local reagents, okAll = {}, false
      if o2 and type(sch) == "table" and type(sch.reagentSlotSchematics) == "table" then
        okAll = true
        for _, slot in ipairs(sch.reagentSlotSchematics) do
          local basic = slot.reagentType == nil or slot.reagentType == 1 or (_G.Enum and _G.Enum.CraftingReagentType and slot.reagentType == _G.Enum.CraftingReagentType.Basic)
          local first = type(slot.reagents) == "table" and slot.reagents[1]
          if basic and first and num(first.itemID) and num(slot.quantityRequired) and slot.quantityRequired > 0 then reagents[#reagents + 1] = { first.itemID, slot.quantityRequired }
          elseif basic and not first then okAll = false end
        end
      end
      if okAll and #reagents > 0 then
        local reqs   -- tools and places a recipe asks for; they are not used up, so they are not reagents
        if T.GetRecipeRequirements then
          local o3, rq = pcall(T.GetRecipeRequirements, ids[i])
          if o3 and type(rq) == "table" then for _, q in ipairs(rq) do if str(q.name) then reqs = reqs or {}; reqs[#reqs + 1] = q.name end end end
        end
        list[#list + 1] = { name = info.name, skill = num(info.relativeDifficulty) and info.relativeDifficulty or nil, reagents = reagents, requires = reqs, it = num(sch.outputItemID) and sch.outputItemID or nil }
      end
    end
  end
  return prof, list
end
local function oldApi()
  if not (_G.GetNumTradeSkills and _G.GetTradeSkillInfo and _G.GetTradeSkillNumReagents and _G.GetTradeSkillReagentInfo) then return nil end
  local n = A.Safe(_G.GetNumTradeSkills); if not (num(n) and n > 0) then return nil end
  local prof = _G.GetTradeSkillLine and A.Safe(_G.GetTradeSkillLine)
  local list = {}
  for i = 1, math.min(n, 600) do
    local name, kind = A.Safe(_G.GetTradeSkillInfo, i)
    if str(name) and kind ~= "header" and kind ~= "subheader" then
      local count = A.Safe(_G.GetTradeSkillNumReagents, i)
      local reagents, okAll = {}, num(count) and count > 0
      for j = 1, okAll and count or 0 do
        local _, _, need = A.Safe(_G.GetTradeSkillReagentInfo, i, j)
        local id = idOf(_G.GetTradeSkillReagentItemLink and A.Safe(_G.GetTradeSkillReagentItemLink, i, j))
        if id and num(need) and need > 0 then reagents[#reagents + 1] = { id, need } else okAll = false end
      end
      if okAll then list[#list + 1] = { name = name, skill = OLD[kind], reagents = reagents, it = idOf(_G.GetTradeSkillItemLink and A.Safe(_G.GetTradeSkillItemLink, i)) } end
    end
  end
  return str(prof) and prof or nil, list
end
-- Era's Enchanting uses the older "craft" window
local function craftApi()
  if not (_G.GetNumCrafts and _G.GetCraftInfo and _G.GetCraftNumReagents and _G.GetCraftReagentInfo) then return nil end
  local n = A.Safe(_G.GetNumCrafts); if not (num(n) and n > 0) then return nil end
  local prof = _G.GetCraftDisplaySkillLine and A.Safe(_G.GetCraftDisplaySkillLine)
  local list = {}
  for i = 1, math.min(n, 400) do
    local name, _, kind = A.Safe(_G.GetCraftInfo, i)
    if str(name) and kind ~= "header" then
      local count = A.Safe(_G.GetCraftNumReagents, i)
      local reagents, okAll = {}, num(count) and count > 0
      for j = 1, okAll and count or 0 do
        local _, _, need = A.Safe(_G.GetCraftReagentInfo, i, j)
        local id = idOf(_G.GetCraftReagentItemLink and A.Safe(_G.GetCraftReagentItemLink, i, j))
        if id and num(need) and need > 0 then reagents[#reagents + 1] = { id, need } else okAll = false end
      end
      if okAll then list[#list + 1] = { name = name, skill = OLD[kind], reagents = reagents, it = idOf(_G.GetCraftItemLink and A.Safe(_G.GetCraftItemLink, i)) } end
    end
  end
  return str(prof) and prof or "Enchanting", list
end
-- profession trainers: what they teach and which item each recipe makes, read when their window is open (so the gear list can say "learn this one")
local scanTip
local function learnStore() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; AzerothMentor5DB.m.craftLearn = AzerothMentor5DB.m.craftLearn or {}; return AzerothMentor5DB.m.craftLearn end
function C.ScanTrainer()
  if not A.Yes(_G.IsTradeskillTrainer) or not _G.GetNumTrainerServices then return 0 end
  local n = A.Num(A.Safe(_G.GetNumTrainerServices)); if not n or n < 1 then return 0 end
  if not scanTip then scanTip = CreateFrame("GameTooltip", "AM5CraftScan", UIParent, "GameTooltipTemplate") end
  local trainer, zone = A.Str(A.Safe(_G.UnitName, "npc")), A.Str(A.Safe(_G.GetZoneText))
  local by, found = {}, 0
  for i = 1, n do
    local name, _, kind = A.Safe(_G.GetTrainerServiceInfo, i)
    if str(name) and kind ~= "header" and kind ~= "used" then
      local link = _G.GetTrainerServiceItemLink and A.Safe(_G.GetTrainerServiceItemLink, i)
      if not str(link) and scanTip.SetTrainerService then
        scanTip:SetOwner(UIParent, "ANCHOR_NONE")
        if pcall(scanTip.SetTrainerService, scanTip, i) then local _, l = scanTip:GetItem(); link = l end
        scanTip:Hide()
      end
      local id = idOf(link)
      local sk, skl = A.Safe(_G.GetTrainerServiceSkillReq or function() end, i)
      if id and str(sk) then
        local l = by[sk] or {}; by[sk] = l
        l[#l + 1] = { name = name, it = id, cost = A.Num(A.Safe(_G.GetTrainerServiceCost, i)) or 0, skill = A.Num(skl), lvl = A.Num(A.Safe(_G.GetTrainerServiceLevelReq, i)) or 0, kind = kind }
        found = found + 1
      end
    end
  end
  local d = learnStore()
  for prof, l in pairs(by) do d[prof] = { list = l, trainer = trainer, zone = zone } end
  return found
end
function C.Scan()
  local d = store()
  local prof, list
  for _, fn in ipairs({ newApi, oldApi, craftApi }) do
    local ok, p, l = pcall(fn)
    if ok and type(l) == "table" and #l > 0 then prof, list = p, l; break end
  end
  if not list then return nil end
  prof = str(prof) and prof or "Profession"
  d[prof] = { list = list, by = A.Safe(_G.UnitGUID, "player") }
  local me = d[prof].by      -- what each character can make: so another one can ask it (Wanted)
  if type(me) == "string" and not A.IsSecret(me) then
    local K = AzerothMentor5DB.canMake or {}; AzerothMentor5DB.canMake = K; K[me] = K[me] or {}
    local m = {}; for _, r in ipairs(list) do if tonumber(r.it) then m[tonumber(r.it)] = true end end; K[me][prof] = m
  end
  return prof, #list
end

-- ---------- what you can craft right now ----------
local function have(id) return A.ItemCount(id) end
function C.Craftable()
  local out = {}
  for prof, data in pairs(store()) do
    if type(data) == "table" and type(data.list) == "table" and hasProf(prof) then
      for _, r in ipairs(data.list) do
        local n = math.huge
        for _, rg in ipairs(r.reagents or {}) do n = math.min(n, math.floor(have(rg[1]) / rg[2])) end
        if n ~= math.huge and n >= 1 then
          local missing   -- a tool you do not have: still listed, with a note
          for _, rq in ipairs(r.requires or {}) do if have(rq) == 0 then missing = missing or {}; missing[#missing + 1] = rq end end
          out[#out + 1] = { prof = prof, name = r.name, n = n, skill = r.skill, missing = missing, it = r.it, reagents = r.reagents, reagent = r.reagents and r.reagents[1] and r.reagents[1][1] }
        end
      end
    end
  end
  table.sort(out, function(a, b) local sa, sb = a.skill or 4, b.skill or 4; if sa ~= sb then return sa < sb end if a.n ~= b.n then return a.n > b.n end return a.name < b.name end)
  return out
end
-- every recipe you know that makes an item, with what it needs and how many you could make from your bags right now: { prof, name, it, skill, reagents, n }
function C.Recipes()
  local out = {}
  for prof, data in pairs(store()) do
    if type(data) == "table" and type(data.list) == "table" and hasProf(prof) then
      for _, r in ipairs(data.list) do
        if r.it then
          local n = math.huge
          for _, rg in ipairs(r.reagents or {}) do n = math.min(n, math.floor(have(rg[1]) / rg[2])) end
          out[#out + 1] = { prof = prof, name = r.name, it = r.it, skill = r.skill, reagents = r.reagents, n = n == math.huge and 0 or n }
        end
      end
    end
  end
  return out
end
-- gear you can make that would improve what you wear (compared the same way as loot and vendor items). Needs the item ids read when a profession window was opened.
-- returns list, readCount (recipes that make an item), pending (item data still loading)
function C.Gear(only)
  local out, seen, pending = {}, 0, 0
  if not (ns.Gear and ns.Gear.Compare) and ns.Load then ns.Load("items") end
  local G = ns.Gear; if not (G and G.Compare) then return out, 0, 0 end
  for prof, data in pairs(store()) do
    if type(data) == "table" and type(data.list) == "table" and hasProf(prof) and (not only or prof:lower() == only:lower()) then
      for _, r in ipairs(data.list) do
        if r.it then
          seen = seen + 1
          local ok, c = pcall(G.Compare, "item:" .. r.it)
          if ok and type(c) == "table" then
            if c.kind == "pending" then pending = pending + 1; A.ItemInfo(r.it)
            elseif (c.kind == "upgrade" and not c.close) or c.kind == "empty" then
              local n = math.huge
              for _, rg in ipairs(r.reagents or {}) do n = math.min(n, math.floor(have(rg[1]) / rg[2])) end
              local info = A.ItemInfo(r.it)
              if not info then pending = pending + 1 end
              local lack
              if n < 1 then for _, rg in ipairs(r.reagents or {}) do local h = have(rg[1]); if h < rg[2] then local it = A.ItemInfo(rg[1]); lack = lack or {}; lack[#lack + 1] = ("%d %s"):format(rg[2] - h, it and it.name or ("item " .. rg[1])) end end end
              out[#out + 1] = { prof = prof, name = r.name, it = r.it, pct = c.pct, empty = c.kind == "empty", n = n == math.huge and 0 or n, lack = lack, q = info and info.quality or 1, loc = info and info.loc, skill = r.skill, reagents = r.reagents }
            end
          end
        end
      end
    end
  end
  for prof, data in pairs(learnStore()) do
    if type(data) == "table" and type(data.list) == "table" and hasProf(prof) and (not only or prof:lower() == only:lower()) then
      for _, r in ipairs(data.list) do
        local ok, c = pcall(G.Compare, "item:" .. r.it)
        if ok and type(c) == "table" then
          if c.kind == "pending" then pending = pending + 1; A.ItemInfo(r.it)
          elseif (c.kind == "upgrade" and not c.close) or c.kind == "empty" then
            local info = A.ItemInfo(r.it)
            out[#out + 1] = { prof = prof, name = r.name, it = r.it, pct = c.pct, empty = c.kind == "empty", n = 0, q = info and info.quality or 1, loc = info and info.loc,
              learn = { cost = r.cost, skill = r.skill, lvl = r.lvl, trainer = data.trainer, zone = data.zone, kind = r.kind } }
          end
        end
      end
    end
  end
  table.sort(out, function(a, b)
    if (a.n > 0) ~= (b.n > 0) then return a.n > 0 end
    if (a.learn ~= nil) ~= (b.learn ~= nil) then return a.learn == nil end
    if a.q ~= b.q then return a.q > b.q end
    local pa, pb = a.empty and 999 or (a.pct or 0), b.empty and 999 or (b.pct or 0)
    if pa ~= pb then return pa > pb end
    return a.name < b.name
  end)
  return out, seen, pending
end
-- does this character already know a recipe that makes this (by the crafted item's name)? nil when no profession window has been read yet
function C.Knows(name)
  local n = tostring(name or ""):lower(); local any
  for _, data in pairs(store()) do
    if type(data) == "table" and type(data.list) == "table" then any = true; for _, r in ipairs(data.list) do if tostring(r.name or ""):lower() == n then return true end end end
  end
  if any then return false end
  return nil
end
function C.Known() local n = 0; for prof, data in pairs(store()) do if type(data) == "table" and type(data.list) == "table" and hasProf(prof) then n = n + 1 end end return n end
-- Why a recipe does or does not show: one line per recipe with what it needs and what the bags say
function C.Explain(max)
  local lines = {}
  local profs = {}; for prof in pairs(store()) do profs[#profs + 1] = prof end; table.sort(profs)
  for _, prof in ipairs(profs) do
    local data = store()[prof]
    for _, r in ipairs(type(data) == "table" and data.list or {}) do
      local parts, ok = {}, true
      for _, rg in ipairs(r.reagents or {}) do
        local h = have(rg[1]); local it = A.ItemInfo(rg[1])
        parts[#parts + 1] = ("%s %d/%d"):format(it and it.name or ("item " .. rg[1]), h, rg[2])
        if h < rg[2] then ok = false end
      end
      lines[#lines + 1] = ("%s - %s: %s%s"):format(prof, r.name, table.concat(parts, ", "), ok and " (can craft)" or "")
      if max and #lines >= max then return lines end
    end
  end
  return lines
end

-- ---------- the dock cards: one per profession, with the profession's own icon ----------
local I = "Interface\\Icons\\"
local PROF_ICON = {
  ["first aid"] = I .. "Spell_Holy_SealOfSacrifice", cooking = I .. "INV_Misc_Food_15", alchemy = I .. "Trade_Alchemy", blacksmithing = I .. "Trade_BlackSmithing",
  enchanting = I .. "Trade_Engraving", engineering = I .. "Trade_Engineering", leatherworking = I .. "Trade_LeatherWorking", tailoring = I .. "Trade_Tailoring",
  mining = I .. "Trade_Mining", smelting = I .. "Spell_Fire_FlameBlades", herbalism = I .. "Trade_Herbalism", skinning = I .. "INV_Misc_Pelt_Wolf_01",
  fishing = I .. "Trade_Fishing", poisons = I .. "Ability_Poisons", jewelcrafting = I .. "INV_Misc_Gem_01", inscription = I .. "INV_Inscription_Tradeskill01",
}
local SKILLWORD = { [0] = "raises your skill a lot", [1] = "can still raise your skill", [2] = "raises your skill rarely", [3] = "no skill gain" }
function C.IconFor(prof, e)
  local st, ic = get("icon") or "prof"
  if st == "item" and e and e.reagent then local _, _, _, _, tex = A.ItemFast(e.reagent); ic = tex elseif st == "scroll" then ic = I .. "INV_Scroll_03" end
  return ic or PROF_ICON[tostring(prof):lower()] or (I .. "INV_Misc_Note_01")
end
-- 5.0.385: hover a craft line: the item it makes (when known), how many you can make, what it uses and how much skill it gives
local function tipFor(e)
  local t = {}
  if e.it then t[1] = "|cffffffff|Hitem:" .. e.it .. ":::::::::::::|h[" .. tostring(e.name) .. "]|h|r" else t[1] = tostring(e.name) end
  t[#t + 1] = ("You can make %d now."):format(e.n or 0)
  local parts = {}
  for _, rg in ipairs(e.reagents or {}) do
    local info = ns.Api and ns.Api.ItemInfo and ns.Api.ItemInfo("item:" .. rg[1])
    parts[#parts + 1] = ("%d x %s"):format(rg[2] or 1, info and info.name or ("item " .. rg[1]))
  end
  if #parts > 0 then t[#t + 1] = "Uses: " .. table.concat(parts, ", ") end
  if e.skill and SKILLWORD[e.skill] then t[#t + 1] = "Skill: " .. SKILLWORD[e.skill] .. "." end
  if e.missing then t[#t + 1] = "You also need " .. table.concat(e.missing, " and ") .. "." end
  return t
end
local function rows(list, max)
  local out = {}
  for i = 1, math.min(#list, max) do
    local e = list[i]
    out[#out + 1] = { type = "recipe", tip = tipFor(e), text = ("%d x %s%s%s"):format(e.n, e.name, (get("skillWord") ~= false and e.skill and SKILLWORD[e.skill]) and (" (" .. SKILLWORD[e.skill] .. ")") or "", e.missing and (", you also need " .. table.concat(e.missing, " and ")) or "") }
  end
  if #list > max then out[#out + 1] = { type = "recipe", text = ("and %d more"):format(#list - max) } end
  return out
end
local shown, lastSig = {}, {}
function C.Notify(force)
  if not ns.Modules.IsOn("crafts") or get("dock") == false then for p in pairs(shown) do ns.Dock.Hide("craft_" .. p) end shown = {}; return end
  if C.Known() == 0 then return end
  local by = {}
  for _, e in ipairs(C.Craftable()) do by[e.prof] = by[e.prof] or {}; table.insert(by[e.prof], e) end
  for prof in pairs(shown) do if not by[prof] then ns.Dock.Hide("craft_" .. prof); shown[prof] = nil; lastSig[prof] = nil end end
  for prof, l in pairs(by) do
    local sig = {}
    for _, e in ipairs(l) do sig[#sig + 1] = e.name .. ":" .. e.n end
    sig = table.concat(sig, "|") .. "#" .. tostring(get("icon")) .. tostring(get("skillWord"))
    if sig ~= lastSig[prof] or force then
      lastSig[prof] = sig
      ns.Dock.Show("craft_" .. prof, { icon = C.IconFor(prof, l[1]), title = prof .. ": you can craft", w = 330, rows = rows(l, 8),
        buttons = { { "Open Professions", function() if ns.Professions then ns.Professions.Open() end end } },
        tip = "You have the reagents for these " .. prof .. " recipes. Mentor never crafts for you. Right-click to snooze.", lineTypes = { { key = "recipe", label = "Recipes" } } })
      shown[prof] = true
    end
  end
end
local soon
local function notifySoon(d)
  if soon then return end
  soon = true
  ns.Sched.After(d or 2, function() soon = nil; pcall(C.Notify) end)
end
function C.Report()
  local L = { ("Crafts | module %s | professions read: %d | craftable now: %d"):format(ns.Modules.StatusText("crafts"), C.Known(), #C.Craftable()) }
  local g, seen, pend = C.Gear()
  L[#L + 1] = ("Gear that beats what you wear: %d (recipes with an item read: %d, item data pending: %d)"):format(#g, seen, pend)
  for _, e in ipairs(g) do L[#L + 1] = ("  %s [%s] %s, %s%s"):format(e.name, e.prof, e.empty and "empty slot" or ("+" .. math.floor((e.pct or 0) + .5) .. "%"), e.learn and ("to learn from " .. tostring(e.learn.trainer)) or ("can make " .. e.n), e.lack and (", missing " .. table.concat(e.lack, ", ")) or "") end
  local nl = 0; for prof, d in pairs(learnStore()) do if type(d) == "table" and type(d.list) == "table" then nl = nl + #d.list; L[#L + 1] = ("Trainer list read for %s: %d recipes (%s)"):format(prof, #d.list, tostring(d.trainer)) end end
  if nl == 0 then L[#L + 1] = "No profession trainer read yet: open a profession trainer window once so recipes you could learn are checked too." end
  for _, l in ipairs(C.Explain(25)) do L[#L + 1] = "  " .. l end
  return table.concat(L, "\n")
end
function C.Preview()
  ns.Preview.Show("crafts", "Craft now preview", function(p) p:Box(0, 0, 320, 56, .09, .09, .12, .96); p:Icon(6, 6, 20, PROF_ICON.cooking); p:Text(32, 6, "Cooking: you can craft", 1, 1, 1); p:Text(8, 30, "12 x Boiled Clams (can still raise your skill)", .8, .8, .85, 300) end)
end

-- ---------- Gather plan: what the recipes you know still need, and where to get it (vendor, creature drops by zone, chests, what you gathered yourself) ----------
local planWin
local function zoneOf(m)
  local Cm = _G.C_Map; if not (m and Cm and Cm.GetMapInfo) then return m end
  for _ = 1, 4 do local i = A.Safe(Cm.GetMapInfo, m); if type(i) == "table" and num(i.mapType) and i.mapType > 3 and num(i.parentMapID) and i.parentMapID > 0 then m = i.parentMapID else break end end
  return m
end
local function mapNm(m) local i = m and _G.C_Map and _G.C_Map.GetMapInfo and A.Safe(_G.C_Map.GetMapInfo, m); return type(i) == "table" and str(i.name) and i.name or nil end
local function needs()      -- { [itemId] = { id, need, recipes = { names } } } for recipes still worth making (not grey) that your bags cannot make
  local out, n = {}, 0
  for prof, data in pairs(store()) do
    if type(data) == "table" and type(data.list) == "table" and hasProf(prof) then
      for _, r in ipairs(data.list) do
        if (r.skill or 0) < 3 then
          for _, rg in ipairs(r.reagents or {}) do
            local id, q = rg[1], rg[2] or 1
            if num(id) and id > 0 then
              local lack = q - have(id)
              if lack > 0 then
                local e = out[id]; if not e then e = { id = id, need = 0, recipes = {} }; out[id] = e; n = n + 1 end
                e.need = math.max(e.need, lack); if #e.recipes < 4 then e.recipes[#e.recipes + 1] = r.name end
              end
            end
          end
        end
      end
    end
  end
  return out, n
end
function C.PlanRows()
  local F = ns.FDB; local D = F and F.Db(true)
  local need, n = needs()
  if next(store()) == nil then return { { a = "Open each profession window once so Mentor can read your recipes.", b = "" } } end
  if n == 0 then return { { a = "Your bags already have what your recipes need.", b = "" } } end
  local lvl = A.Num(A.Safe(_G.UnitLevel, "player")) or 1
  local own = AzerothMentor5DB.m and AzerothMentor5DB.m.worthData and AzerothMentor5DB.m.worthData.src or {}
  local objSrc
  if D and D.odrop then      -- chests and finds that hold one of these items
    objSrc = {}
    for oid, e in ns.FDB.Each(D.odrop) do for i = 1, #e - 1, 2 do local it = e[i]; if need[it] then local l = objSrc[it] or {}; objSrc[it] = l; l[#l + 1] = { obj = oid, chance = (tonumber(e[i + 1]) or 0) / 10000 } end end end
  end
  local list = {}
  for id, e in pairs(need) do list[#list + 1] = e end
  table.sort(list, function(a, b) if a.need ~= b.need then return a.need > b.need end return a.id < b.id end)
  local rows = { { head = true, a = "What your recipes still need" } }
  for k, e in ipairs(list) do
    if k > 30 then break end
    local info = A.ItemInfo(e.id); local di = D and rawget(D, "item"); di = type(di) == "table" and di[e.id]
    local nm = info and info.name or (type(di) == "table" and type(di[1]) == "string" and di[1]); if not nm then nm = "Loading"; C.waits = (C.waits or 0) + 1 end      -- the game sends the name of an item it has not seen yet a moment later
    local lines, best, wp = { nm, ("Need %d more for: %s"):format(e.need, table.concat(e.recipes, ", ")) }, nil, nil
    -- 1. a vendor
    local v = D and D.vend and D.vend[e.id]
    if type(v) == "table" and #v > 0 then
      for i = 1, math.min(2, #v) do local vn = F.Npc(v[i]); local m, x, y = F.Where("c", v[i]); if vn then lines[#lines + 1] = ("Buy from %s%s%s"):format(vn, mapNm(zoneOf(m)) and (", " .. mapNm(zoneOf(m))) or "", (x and y) and (" (%.0f, %.0f)"):format(x, y) or ""); if not wp and m then wp = { m, x, y, vn } end end end
      best = "Vendor"
    end
    -- 2. what you gathered yourself: a node with the same name as the item
    local lname = nm:lower(); local zs = {}
    for _, ent in pairs(own) do if (ent.k == "herb" or ent.k == "mine" or ent.k == "skin") and ent.name and ent.n and ent.n > 0 and ent.z and (lname:find(ent.name:lower(), 1, true) or ent.name:lower():find(lname, 1, true)) then zs[ent.z] = (zs[ent.z] or 0) + ent.n end end
    local zl = {}; for z, c in pairs(zs) do zl[#zl + 1] = { z = z, c = c } end; table.sort(zl, function(a, b) return a.c > b.c end)
    for i = 1, math.min(2, #zl) do lines[#lines + 1] = ("You gathered it in %s (%d times)"):format(zl[i].z, zl[i].c) end
    if #zl > 0 then best = best or zl[1].z end
    -- 3. creatures that drop it, grouped by zone, the zones closest to your level first
    local dr = F and F.Sources(e.id)
    if dr and #dr > 0 then
      local byz = {}
      for _, d in ipairs(dr) do
        local mn, lo, hi = F.Npc(d.npc); local m = F.Where("c", d.npc); local z = m and zoneOf(m)
        if mn and z then local g = byz[z]; if not g then g = { z = z, chance = 0, name = mn, id = d.npc, lo = tonumber(lo) or 0, hi = tonumber(hi) or 0 }; byz[z] = g end if d.chance > g.chance then g.chance, g.name, g.id, g.lo, g.hi = d.chance, mn, d.npc, tonumber(lo) or 0, tonumber(hi) or 0 end end
      end
      local zl2 = {}; for _, g in pairs(byz) do g.gap = (lvl >= g.lo and lvl <= g.hi) and 0 or math.min(math.abs(lvl - g.lo), math.abs(lvl - g.hi)); zl2[#zl2 + 1] = g end
      table.sort(zl2, function(a, b) if a.gap ~= b.gap then return a.gap < b.gap end return a.chance > b.chance end)
      for i = 1, math.min(3, #zl2) do
        local g = zl2[i]; local c = g.chance * 100
        lines[#lines + 1] = ("Dropped by %s (level %s) in %s, %s"):format(g.name, g.lo == g.hi and g.lo or (g.lo .. "-" .. g.hi), mapNm(g.z) or "?", c >= 10 and ("%d%%"):format(math.floor(c + .5)) or ("%.1f%%"):format(c))
        if i == 1 then local m, x, y = F.Where("c", g.id); if not wp and m then wp = { m, x, y, g.name } end; best = best or (mapNm(g.z) or "Drop") end
      end
    end
    -- 4. chests and finds
    local os = objSrc and objSrc[e.id]
    if os and #os > 0 then
      table.sort(os, function(a, b) return a.chance > b.chance end)
      local on = F.ObjName(os[1].obj); local m = F.Where("o", os[1].obj)
      lines[#lines + 1] = ("Found in %s%s (%.1f%%)"):format(on or "a chest", mapNm(m and zoneOf(m)) and (", " .. mapNm(zoneOf(m))) or "", os[1].chance * 100)
      best = best or "Find"
    end
    if #lines == 2 then lines[#lines + 1] = "No source known yet. Gather or loot it once and Mentor writes it down." end
    local wpf = wp
    rows[#rows + 1] = { a = ("%s  |cff9a9a9aneed %d|r"):format(nm, e.need), b = best or "?", icon = info and info.icon, tip = lines,
      click = wpf and function() local W = ns.Worth; if W and W.SetWay then W.SetWay(wpf[1], wpf[2] or 50, wpf[3] or 50, wpf[4]) end end or nil }
  end
  if n > 30 then rows[#rows + 1] = { a = ("%d more items not shown."):format(n - 30), b = "" } end
  return rows
end
function C.OpenPlan()
  if not ns.Modules.IsOn("crafts") then return end
  if not ns.LineWin then ns.Load("extras") end
  if not planWin then
    planWin = ns.LineWin.New({ key = "gatherplan", compact = true, title = "Gather", w = 420, rows = 14, aw = 280, empty = "Open each profession window once so Mentor can read your recipes.",
      foot = { { "Refresh", function() C.PlanFill() end } } })
    planWin:HookScript("OnShow", function() C.PlanFill() end)
    function C.PlanFill(try)
      C.waits = 0; planWin:Set(C.PlanRows(), not try and 0 or nil); try = (try or 0) + 1
      if C.waits > 0 and try <= 4 then ns.Sched.After(.7, function() if planWin:IsShown() then C.PlanFill(try) end end) end
    end
  end
  planWin:Show(); planWin:Raise(); C.PlanFill()
end
function C.PlanReport()
  local need, n = needs(); local F = ns.FDB
  local L = { ("Gather check\nProfessions read: %d | items still needed: %d | ForeverDB: %s"):format(C.Known(), n, tostring(F and F.Installed())) }
  local k = 0
  for id, e in pairs(need) do k = k + 1; if k > 12 then break end local info = A.ItemInfo(id); L[#L + 1] = ("  %s x%d for %s"):format(info and info.name or ("item " .. id), e.need, table.concat(e.recipes, ", ")) end
  return table.concat(L, "\n")
end
local wait, more
local function scanSoon()
  if not ns.Modules.IsOn("crafts") or wait then return end
  wait = true
  ns.Sched.After(0.5, function() wait = nil; pcall(C.Scan); notifySoon(1) end)
end
-- the two events that open a profession window are always on; the update events join only once a profession window has been opened (fewer events at login)
for _, e in ipairs({ "TRAINER_SHOW", "TRAINER_UPDATE" }) do
  ns.Ev.On(e, "crafts", function() ns.Ev.Coalesce("craftlearn", 0.6, function() pcall(C.ScanTrainer) end) end)
end
for _, e in ipairs({ "TRADE_SKILL_SHOW", "CRAFT_SHOW" }) do
  ns.Ev.On(e, "crafts", function()
    if not more then more = true; for _, e2 in ipairs({ "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_DATA_SOURCE_CHANGED", "CRAFT_UPDATE" }) do ns.Ev.On(e2, "crafts", scanSoon) end end
    scanSoon()
  end)
end
ns.Ev.On("BAG_UPDATE_DELAYED", "crafts", function() if ns.Modules.IsOn("crafts") then notifySoon(3) end end)
ns.Ev.Login("crafts", function() notifySoon(8) end)
S.Define("crafts", {
  { key = "dock", default = true, kind = "check", label = "Cards", tip = "A card for each profession you can craft now. One card per profession when your bags hold the reagents for a recipe you know.", tab = "Cards" },
  { key = "icon", default = "prof", kind = "choice", label = "Card icon", tip = "Profession icon, the icon of the first reagent, or a recipe scroll.", choices = { { "prof", "Profession" }, { "item", "Reagent" }, { "scroll", "Scroll" } }, tab = "Cards", preview = true },
  { key = "skillWord", default = true, kind = "check", label = "Skill gain", tip = "Say how much skill a recipe gives. After each recipe: raises your skill a lot, can still raise it, rarely, or not at all.", tab = "Cards", preview = true },
})
S.OnChange("crafts", "crafts", function() C.Notify(true) end)
ns.Mark("Extras/Crafts")

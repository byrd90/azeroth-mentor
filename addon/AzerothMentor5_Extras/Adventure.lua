-- Adventure guide: one window of things you can do right now, what is coming up, and (soon) sights worth seeing. It only READS what other Mentor features already know
-- (profession planner, craft profit, gear you can craft, quest / zone / dungeon steps, the dungeon journal) and never acts for you. Nothing runs until the window is open; no events are listened to.
local ns = AzerothMentor5NS
local AD = {}
ns.Adventure = AD
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("adventure", k) ~= false end
local function money(c) return A.Money(c, "colour") end
local GOLD, GREEN, GREY = { 1, .82, .3 }, { .38, .9, .38 }, { .6, .62, .68 }
local function me()
  local lvl = A.Num((A.Safe(_G.UnitLevel, "player"))) or 1
  local _, class = A.Safe(_G.UnitClass, "player"); class = A.Str(class)
  local faction = A.Str((A.Safe(_G.UnitFactionGroup, "player")))
  local zone = A.Str((A.Safe(_G.GetRealZoneText)))
  return lvl, class, faction, zone
end
local function head(t) return { head = true, a = t } end
local function openProf() if ns.Load then pcall(ns.Load, "professions") end if ns.ProfPlan then ns.ProfPlan.Open() end end

-- what you can do now ------------------------------------------------------------
function AD.Now()
  local rows = {}
  local lvl, class, faction, zone = me()
  if get("prof") then
    if not ns.ProfPlan and ns.Load then pcall(ns.Load, "professions") end
    local PP = ns.ProfPlan
    local list = {}
    if PP then
      for _, h in ipairs(PP.Keys()) do
        local ok, plan = pcall(PP.Plan, h.key)
        if ok and plan then
          local st = plan.steps[1]
          if st then
            list[#list + 1] = { a = ("Craft %d x %s"):format(st.crafts or 0, tostring(st.r)), b = ("%s %d to %d"):format(plan.name, st.from, st.to) .. (st.known and st.cost and st.cost > 0 and ("  " .. money(st.cost)) or ""),
              icon = "Interface\\Icons\\INV_Misc_Gear_01", accent = GOLD, tip = { "Level " .. plan.name, "Crafting this takes you from " .. st.from .. " to " .. st.to .. ".", "Click for the full plan with a shopping list." }, click = openProf }
          elseif plan.trainer then
            list[#list + 1] = { a = ("Visit your %s trainer"):format(plan.name), b = "next rank", icon = "Interface\\Icons\\INV_Misc_Book_06", accent = GOLD, tip = { plan.name, "Your skill is high enough for the next trainer step." }, click = openProf }
          end
        end
      end
    end
    if #list > 0 then rows[#rows + 1] = head("Level a profession"); for _, r in ipairs(list) do rows[#rows + 1] = r end end
  end
  if get("profit") and ns.Profit and ns.Profit.List then
    local ok, list = pcall(ns.Profit.List)
    local n = 0
    if ok and type(list) == "table" then
      for _, e in ipairs(list) do
        if e.profit and e.profit > 0 and n < 3 then
          if n == 0 then rows[#rows + 1] = head("Craft for profit") end
          n = n + 1
          rows[#rows + 1] = { a = tostring(e.name), b = "|cff60d060+" .. money(e.profit) .. "|r", icon = e.icon, link = e.it and ("item:" .. e.it) or nil, accent = GREEN,
            tip = { tostring(e.name), ("Sells for about %s, materials cost %s."):format(money(e.value or 0), money(e.cost or 0)), "Prices come from your own Auction House scans or the vendor." } }
        end
      end
    end
  end
  if get("gear") and ns.Crafts and ns.Crafts.Gear then
    local ok, list = pcall(ns.Crafts.Gear)
    local n = 0
    if ok and type(list) == "table" then
      table.sort(list, function(a, b) return (a.pct or 0) > (b.pct or 0) end)
      for _, e in ipairs(list) do
        if n < 3 and (e.n or 0) > 0 then
          if n == 0 then rows[#rows + 1] = head("Craft an upgrade") end
          n = n + 1
          rows[#rows + 1] = { a = tostring(e.name), b = e.empty and "|cff60d060fills an empty slot|r" or ("|cff60d060+" .. math.floor((e.pct or 0) + .5) .. "% better|r"), link = e.it and ("item:" .. e.it) or nil, accent = GREEN,
            tip = { tostring(e.name), "You can make this now from your bags and it beats what you wear." } }
        end
      end
    end
  end
  if get("steps") and ns.NextData and ns.NextData.Steps then
    local ok, steps = pcall(ns.NextData.Steps, lvl, class, faction, zone)
    if ok and type(steps) == "table" and #steps > 0 then
      rows[#rows + 1] = head("Quests, zones and dungeons")
      local ICON = { talents = "Interface\\Icons\\Ability_Marksmanship", quest = "Interface\\Icons\\INV_Misc_Note_01", zone = "Interface\\Icons\\INV_Misc_Map_01", dungeon = "Interface\\Icons\\INV_Misc_Book_06" }
      for _, st in ipairs(steps) do rows[#rows + 1] = { a = tostring(st.text), icon = ICON[st.kind], accent = GOLD, tip = { "Step", tostring(st.text) } } end
    end
  end
  if get("dungeon") and ns.Journal and ns.Journal.Dungeons then
    local best = {}
    for _, e in ipairs(ns.Journal.Dungeons()) do
      local ok, u = pcall(ns.Journal.Upgrades, e.d, lvl, AD.packs)
      if ok and u and (u.now or 0) > 0 then best[#best + 1] = { d = e.d, slug = e.slug, n = u.now } end
    end
    table.sort(best, function(a, b) return a.n > b.n end)
    for i = 1, math.min(3, #best) do
      if i == 1 then rows[#rows + 1] = head("Dungeon gear") end
      local b = best[i]
      rows[#rows + 1] = { a = tostring(b.d.name), b = ("%d drop%s beat what you wear"):format(b.n, b.n == 1 and "" or "s"), icon = "Interface\\Icons\\INV_Misc_Book_06", accent = GREEN,
        tip = { tostring(b.d.name), "Boss drops you can already use that beat your gear.", "Click for the dungeon journal." }, click = function() ns.Journal.Open(b.slug) end }
    end
  end
  if #rows == 0 then rows[1] = { a = "Nothing to suggest right now. Open a profession window once so Mentor can read your recipes.", dim = true } end
  return rows
end

-- what is coming up ----------------------------------------------------------------
function AD.Soon()
  local rows = {}
  local lvl, class, faction, zone = me()
  if get("steps") and ns.NextData and ns.NextData.Steps then
    local ok, now = pcall(ns.NextData.Steps, lvl, class, faction, zone)
    local seen = {}; if ok and type(now) == "table" then for _, st in ipairs(now) do seen[st.text] = true end end
    local ok2, soon = pcall(ns.NextData.Steps, lvl + 5, class, faction, zone)
    local n = 0
    if ok2 and type(soon) == "table" then
      for _, st in ipairs(soon) do
        if not seen[st.text] and st.kind ~= "talents" then
          if n == 0 then rows[#rows + 1] = head("Around level " .. (lvl + 5)) end
          n = n + 1
          rows[#rows + 1] = { a = tostring(st.text), icon = "Interface\\Icons\\INV_Misc_Spyglass_02", accent = GOLD, tip = { "Coming up", tostring(st.text) } }
        end
      end
    end
  end
  if get("dungeon") and ns.Journal and ns.Journal.Dungeons then
    local by = {}
    for _, e in ipairs(ns.Journal.Dungeons()) do
      local ok, u = pcall(ns.Journal.Upgrades, e.d, lvl, AD.packs)
      if ok and u then for _, it in ipairs(u.ahead or {}) do by[#by + 1] = { req = it.req, d = e.d, slug = e.slug, name = it.name, id = it.id, boss = it.boss } end end
    end
    table.sort(by, function(a, b) if a.req ~= b.req then return a.req < b.req end return tostring(a.d.name) < tostring(b.d.name) end)
    local seen, n = {}, 0
    for _, b in ipairs(by) do
      local k = b.req .. b.slug
      if not seen[k] and n < 5 then
        seen[k] = true; n = n + 1
        if n == 1 then rows[#rows + 1] = head("Dungeon gear to look forward to") end
        rows[#rows + 1] = { a = tostring(b.d.name), b = ("level %d: %s"):format(b.req, tostring(b.name or "?")), icon = "Interface\\Icons\\INV_Misc_Book_06", link = b.id and ("item:" .. b.id) or nil, accent = GOLD,
          tip = { tostring(b.d.name), ("%s from %s unlocks at level %d."):format(tostring(b.name or "An item"), tostring(b.boss or "a boss"), b.req), "Click for the dungeon journal." }, click = function() ns.Journal.Open(b.slug) end }
      end
    end
  end
  if get("prof") and ns.ProfPlan then
    local n = 0
    for _, h in ipairs(ns.ProfPlan.Keys()) do
      local ok, plan = pcall(ns.ProfPlan.Plan, h.key)
      if ok and plan and plan.target and plan.steps[1] then
        n = n + 1; if n == 1 then rows[#rows + 1] = head("Professions") end
        local capped = plan.skill >= plan.max
        rows[#rows + 1] = { a = capped and ("%s: see your trainer to raise the cap"):format(plan.name) or ("%s: train again at %d"):format(plan.name, plan.target), b = ("now %d/%d"):format(plan.skill, plan.max), icon = "Interface\\Icons\\INV_Misc_Book_06", accent = GOLD, tip = { plan.name, "Craft up to this skill, then visit your trainer for the next rank." }, click = openProf }
      end
    end
  end
  if #rows == 0 then rows[1] = { a = "Nothing ahead that Mentor knows about yet.", dim = true } end
  return rows
end

-- things worth seeing: the rare creatures on the map you are on, for your level, best prizes first. From the shipped game data plus what you have looted. Click one for an arrow.
local KINDS = { legend = { 6, "|cffff8000Legendary|r" }, mount = { 5, "|cffffd100Mount|r" }, pet = { 5, "|cff40e0d0Pet|r" }, epic = { 4, "|cffa335eeEpic|r" }, recipe = { 2, "|cffc8a050Recipe|r" }, rare = { 1, "|cff0070ddRare item|r" } }
local KORDER = { "legend", "mount", "pet", "epic", "recipe", "rare" }
function AD.Sights()
  local rows = {}
  if not get("sights") then return { { a = "Sights are switched off in Adventure settings.", dim = true } } end
  local lvl = me()
  local F = ns.FDB
  local map = A.Num((A.Safe(_G.C_Map and _G.C_Map.GetBestMapForUnit, "player")))
  if not (F and F.Db and F.Db()) or not map then
    return { head("Rare creatures"), { a = "Needs the game data (ForeverDB) and a known map. Walk into a zone and open this again.", dim = true } }
  end
  if not ns.UnitTip and ns.Load then pcall(ns.Load, "helpers") end
  local here = F.OnMap(map)
  local found = {}
  for _, id in ipairs(here and here.c or {}) do
    local name, lo, hi, rank = F.Npc(id)
    lo, hi = tonumber(lo), tonumber(hi)
    if name and (rank == 2 or rank == 4) and lo and hi and lo <= lvl + 6 and hi >= lvl - 12 then
      local k = ns.UnitTip and ns.UnitTip.Notable and ns.UnitTip.Notable(id) or nil
      local score, best = 0, nil
      if k then for _, kind in ipairs(KORDER) do if k[kind] then score = score + KINDS[kind][1]; best = best or k[kind] end end end
      found[#found + 1] = { id = id, name = name, lo = lo, hi = hi, rank = rank, k = k, score = score, icon = best and best.icon, d = math.abs((lo + hi) / 2 - lvl) }
    end
  end
  table.sort(found, function(a, b) if a.score ~= b.score then return a.score > b.score end if a.d ~= b.d then return a.d < b.d end return a.name < b.name end)
  rows[#rows + 1] = head(("Rare creatures here (%d)"):format(#found))
  for i = 1, math.min(10, #found) do
    local e = found[i]
    local prizes = {}
    if e.k then for _, kind in ipairs(KORDER) do if e.k[kind] then prizes[#prizes + 1] = KINDS[kind][2] end end end
    local m, x, y = F.Where("c", e.id)
    rows[#rows + 1] = { a = e.name, b = ("level %s%s"):format(e.lo == e.hi and e.lo or (e.lo .. "-" .. e.hi), #prizes > 0 and ("  " .. table.concat(prizes, ", ")) or ""), icon = e.icon or "Interface\\Icons\\INV_Misc_Head_Dragon_01", accent = (e.score >= 5) and GOLD or GREY,
      tip = { e.name, (e.rank == 2 and "Rare elite" or "Rare") .. ", level " .. (e.lo == e.hi and e.lo or (e.lo .. " to " .. e.hi)) .. ".",
        #prizes > 0 and ("Can drop: " .. table.concat(prizes, ", ")) or "No notable drops known yet. Loot it and Mentor learns.", x and "Click for an arrow to where it spawns." or "Spawn spot not known." },
      click = (x and ns.Places and ns.Places.Lead) and function() ns.Places.Lead({ label = e.name, map = m, get = function() return x, y end }) end or nil }
  end
  if #found == 0 then rows[#rows + 1] = { a = "No rare creatures known on this map for your level.", dim = true } end
  rows[#rows + 1] = head("Places and NPCs to see")
  rows[#rows + 1] = { a = "Coming soon: scenic spots, unusual NPCs and zones worth a visit for your level.", dim = true, tip = { "Coming soon", "Needs a list of notable places and NPCs, which Mentor does not collect yet." } }
  return rows
end

local win
function AD.Paint()
  if not win then return end
  local f = win.tab == "soon" and AD.Soon or win.tab == "sights" and AD.Sights or AD.Now
  win:Set(f(), 0)
end
function AD.Open()
  if not ns.Modules.IsOn("adventure") then return end
  if not win then
    win = ns.LineWin.New({ key = "adventure", title = "Adventure", banner = { icon = "Interface\\Icons\\INV_Misc_Map_01", noun = "place", b = "Where to go at your level", tint = { .4, .82, .75 } }, w = 520, rows = 14, rh = 28, aw = 280, empty = "Nothing to show yet.",
      tabs = { { "now", "Now", "Interface\\Icons\\INV_Misc_Note_01" }, { "soon", "Soon", "Interface\\Icons\\INV_Misc_Spyglass_02" }, { "sights", "Sights", "Interface\\Icons\\INV_Misc_Map_01" } },
      onTab = function(k) win.tab = k; AD.Paint() end })
    win:HookScript("OnShow", AD.Paint)
  end
  win:Show(); win:Raise(); AD.Paint()
  -- 5.0.632: the upgrade counts and the Sights tab read the item and map data packs. They are asked for once when the window opens (one pack at a time,
  -- never in a fight) and the window repaints when they are in, so nothing hitches and nothing is loaded until this window is used.
  local F = ns.FDB
  if F and F.Need and not AD.asked then
    AD.asked = true
    F.Need({ "npc", "item", "spm" }, function(ok) AD.packs = ok and true or nil; if win and win:IsShown() then AD.Paint() end end)
  end
end
function AD.Toggle() if win and win:IsShown() then win:Hide() else AD.Open() end end
function AD.Report()
  local out = { "Adventure guide" }
  for _, p in ipairs({ { "Now", AD.Now }, { "Soon", AD.Soon }, { "Sights", AD.Sights } }) do
    out[#out + 1] = "== " .. p[1]
    for _, r in ipairs(p[2]()) do out[#out + 1] = (r.head and "# " or "  ") .. tostring(r.a) .. (r.b and ("  " .. tostring(r.b)) or "") end
  end
  return table.concat(out, "\n")
end
function AD.Preview()
  ns.Preview.Show("adventure", "Adventure preview", function(p)
    p:Box(0, 0, 360, 104, .09, .09, .12, .96)
    p:Text(8, 6, "Level a profession", 1, .82, .3)
    p:Text(8, 24, "Craft 12 x Linen Bag   Tailoring 112 to 124", .9, .9, .9)
    p:Text(8, 44, "Craft for profit", 1, .82, .3)
    p:Text(8, 62, "Heavy Linen Bandage   +35s", .9, .9, .9)
    p:Text(8, 80, "Dungeon: Gnomeregan (29-38)", .9, .9, .9)
  end)
end
S.Define("adventure", {
  { key = "prof", default = true, kind = "check", label = "Professions", tip = "What to craft to level each profession, and when to see the trainer." },
  { key = "profit", default = true, kind = "check", label = "Profit", tip = "Your best recipes to craft and sell.", preview = true },
  { key = "gear", default = true, kind = "check", label = "Upgrades", tip = "Gear you can craft right now that beats what you wear." },
  { key = "steps", default = true, kind = "check", label = "Quests", tip = "Class quests, the zone for your level and talent points." },
  { key = "sights", default = true, kind = "check", label = "Sights", tip = "Rare creatures on your map that fit your level, with what they can drop and an arrow to where they spawn." },
  { key = "dungeon", default = true, kind = "check", label = "Dungeons", tip = "Dungeons whose bosses drop gear that beats yours, now and in the next levels." },
})
ns.Mark("Extras/Adventure")

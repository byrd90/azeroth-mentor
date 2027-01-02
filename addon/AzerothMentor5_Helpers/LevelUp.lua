-- Level-up card: when you gain a level, one docked card says what is new for you now: spells to train (and the cost against your gold), talent points, upgrades waiting in your bags,
-- dungeons that open at this level, and a profession that has reached the top of its rank. Each line type has its own switch on the card. It only looks things up when you level
-- (or when you press Show the card); between levels nothing runs. The module's own file is not even loaded until the first level-up.
local ns = AzerothMentor5NS
local L = {}
ns.LevelUp = L
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("levelup", k) end
local function level() local P = ns.State and ns.State.Player and ns.State.Player() or {}; return tonumber(P.level) or 1 end
-- when each rank of a profession can be raised, by the highest skill of the rank before it
local NEXT_AT = { [75] = 10, [150] = 20, [225] = 35, [300] = 50 }
local PROFS = { Alchemy = 1, Blacksmithing = 1, Enchanting = 1, Engineering = 1, Herbalism = 1, Leatherworking = 1, Mining = 1, Skinning = 1, Tailoring = 1, Cooking = 1, ["First Aid"] = 1, Fishing = 1 }

local function loaded(key) if ns.Modules.IsOn(key) then return ns.Modules.Load(key) end return false end

-- the spells your class gets at or before this level that you do not have yet, by the level they open (shipped class data; a name finds any rank)
function L.Opens(lvl)
  local _, tok = A.Safe(_G.UnitClass, "player"); tok = A.Str(tok)
  if not ns.ClassData then pcall(ns.Load, "cdata") end
  local d = tok and ns.ClassData and ns.ClassData.classes and ns.ClassData.classes[tok]
  local out = {}
  local _, race = A.Safe(_G.UnitRace, "player"); race = A.Str(race)
  local function mine(e) if not e.races then return true end for _, r in ipairs(e.races) do if r == race then return true end end return false end      -- a priest's own two spells go by race
  for _, e in ipairs(d and d.abilities or {}) do
    local lv = tonumber(e.level)
    if not e.talent and e.name ~= "Shadow Word: Death" and mine(e) and lv and lv > 1 and lv <= lvl and type(e.name) == "string" and A.SpellName(e.name) == nil then out[#out + 1] = { n = e.name, l = lv } end
  end
  table.sort(out, function(a, b) if a.l ~= b.l then return a.l > b.l end return a.n < b.n end)
  local names = {}; for i, o in ipairs(out) do names[i] = o.n .. " (" .. o.l .. ")" end
  return names
end

-- where your class trainer is: the nearest one in this zone (name, place, yards), else the capital cities. { place, zone, yards } or nil. Needs the Places data (loads it once).
local CAPITALS = { 1453, 1455, 1457, 1454, 1458, 1456 }
local function trainerSpot()
  if not ns.Places then pcall(ns.Load, "world") end
  local P = ns.Places; if not (P and P.Nearest and P.List) then return nil end
  local ok, rows, m = pcall(P.Nearest, "trainer", 1)
  if ok and rows and rows[1] then return rows[1].s, P.MapName(rows[1].s.map or m), rows[1].d end
  for _, mid in ipairs(CAPITALS) do local ok2, l = pcall(P.List, mid, "trainer"); if ok2 and l and l[1] then return l[1], P.MapName(mid), nil end end
  return nil
end
local function trainerLine(s, zone, d)      -- s[5] is "<title> - <town>" for most spots: the zone is only added when it is not in there already
  local where = tostring(s[5] or "")
  if zone and where ~= "" and not where:find(tostring(zone), 1, true) then where = where .. ", " .. zone elseif where == "" then where = tostring(zone or "?") end
  return ("Your class trainer: %s, %s%s"):format(tostring(s[4] or "?"), where, d and (", about %d yards"):format(math.floor(d + .5)) or "")
end
local function lead(s) if ns.Places and ns.Places.LeadTo then ns.Places.LeadTo(s) end end

function L.Rows(lvl)
  lvl = lvl or level()
  local rows = {}      -- the level is in the card title
  local buttons
  -- spells to train, from your own trainer notebook
  local book = loaded("trainer") and ns.Trainer and ns.Trainer.Book and ns.Trainer.Book()
  if book and next(book.spells or {}) then
    local money = A.Num(A.Safe(_G.GetMoney)) or 0
    local p = ns.Trainer.Plan(book, lvl, money)
    if #p.now > 0 then
      local tip = { "New spells to train" }      -- hover: every spell with its rank and price
      for i, e in ipairs(p.now) do if i > 14 then tip[#tip + 1] = ("+ %d more"):format(#p.now - 14); break end tip[#tip + 1] = ("%s%s  %s"):format(e.name or "?", e.rank and (" " .. e.rank) or "", (e.cost or 0) > 0 and A.Money(e.cost, "colour") or "free") end
      local ts, tz, td = trainerSpot()
      local row = { type = "train", text = ("Trainer: %d new spell%s for %s%s"):format(#p.now, #p.now == 1 and "" or "s", A.Money(p.cost, "colour"), p.enough and "" or (" (save up " .. A.Money(p.short, "colour") .. " more)")), tip = tip }
      if ts then
        row.click = function() lead(ts) end
        row.clickTip = trainerLine(ts, tz, td) .. "\nClick: an arrow leads you there.\n\n" .. table.concat(tip, "\n")
      else tip[#tip + 1] = " "; tip[#tip + 1] = "Your class trainer: not on the list for this zone. Try your capital city." end
      rows[#rows + 1] = row
    end
    local n = p.next[1]
    if n then rows[#rows + 1] = { type = "next", text = ("Next new spell: %s at level %d"):format(n.name .. (n.rank and (" " .. n.rank) or ""), n.level or 0) } end
  else
    -- no trainer notebook yet: say which spells this level opens, from the shipped class data (a spell you already know is left out)
    local names, tip = L.Opens(lvl), nil
    if #names > 0 then
      tip = { "Learn these at your class trainer" }
      for i, n in ipairs(names) do if i > 14 then tip[#tip + 1] = ("+ %d more"):format(#names - 14); break end tip[#tip + 1] = n end
      local shown = {}; for i = 1, math.min(#names, 4) do shown[i] = names[i] end
      local row = { type = "train", text = ("Trainer: %s%s"):format(table.concat(shown, ", "), #names > 4 and (" +" .. (#names - 4) .. " more") or ""), tip = tip }
      local ts, tz, td = trainerSpot()
      if ts then row.click = function() lead(ts) end; row.clickTip = trainerLine(ts, tz, td) .. "\nClick: an arrow leads you there.\n\n" .. table.concat(tip, "\n")
      else tip[#tip + 1] = " "; tip[#tip + 1] = "Your class trainer: not on the list for this zone. Try your capital city." end
      rows[#rows + 1] = row
    else
      local row = { type = "train", text = "Visit your class trainer for new spells." }
      local ts, tz, td = trainerSpot()
      if ts then row.click = function() lead(ts) end; row.clickTip = trainerLine(ts, tz, td) .. "\nClick: an arrow leads you there." end
      rows[#rows + 1] = row
    end
  end
  -- talents
  local un = A.Num((A.Safe(_G.GetUnspentTalentPoints))) or 0
  if un > 0 then
    local pick = loaded("talents") and ns.Talents and ns.Talents.NextPick and select(1, ns.Talents.NextPick())
    rows[#rows + 1] = { type = "talent", text = ("%d talent point%s to spend%s"):format(un, un == 1 and "" or "s", pick and (", next in your build: " .. pick) or "") }
    buttons = { { "Talents", function() if ns.Talents and ns.Talents.Open then ns.Talents.Open() end end } }
  end
  -- gear waiting in the bags
  if loaded("gear") and ns.Gear and ns.Gear.Upgrades then
    local ok, ups = pcall(ns.Gear.Upgrades)
    if ok and type(ups) == "table" then
      for i, c in ipairs(ups) do      -- one line per upgrade: the item, how much better it is and which stats make the difference
        if i > 4 then rows[#rows + 1] = { type = "gear", text = ("+ %d more upgrades in your bags"):format(#ups - 4) }; break end
        local nm = type(c.link) == "string" and c.link:match("%[(.-)%]") or "Item"
        local why = c.link and ns.Gear.Why and ns.Gear.Why(c.link, c)
        local tip = { nm }; local tx = ns.Gear.Text and ns.Gear.Text(c); if tx then tip[#tip + 1] = tx end; if why then tip[#tip + 1] = why end
        rows[#rows + 1] = { type = "gear", text = c.kind == "empty" and ("%s: fills an empty slot"):format(nm) or ("%s: |cff60d060+%d%%|r%s"):format(nm, math.floor((c.pct or 0) + .5), why and ("  " .. why) or ""), tip = tip }
      end
    end
  end
  -- dungeons that open at this level, and the ones that suit it
  if loaded("journal") and ns.Journal and ns.Journal.Dungeons then
    local ok, list = pcall(ns.Journal.Dungeons)
    if ok and type(list) == "table" then
      local fresh, fit = {}, {}
      for _, e in ipairs(list) do
        local lo, hi = tonumber(e.d.lo), tonumber(e.d.hi)
        if lo == lvl then fresh[#fresh + 1] = e.d.name elseif lo and hi and lo <= lvl and lvl <= hi and #fit < 3 then fit[#fit + 1] = e.d.name end
      end
      local function where(names)      -- one line per dungeon: its levels, the zone and the spot
        local t = { names[1] and "Where" or "" }
        for _, nm in ipairs(names) do
          for _, e in ipairs(list) do
            if e.d.name == nm then t[#t + 1] = ("%s (levels %s-%s): %s%s"):format(nm, tostring(e.d.lo or "?"), tostring(e.d.hi or "?"), tostring(e.d.zone or "zone not listed"), (e.d.place and e.d.place ~= "") and (", " .. e.d.place) or "") end
          end
        end
        return t
      end
      if #fresh > 0 then rows[#rows + 1] = { type = "dungeon", text = "New dungeon: " .. table.concat(fresh, ", "), tip = where(fresh) } end
      if #fit > 0 then rows[#rows + 1] = { type = "dungeon", text = "Dungeons for your level: " .. table.concat(fit, ", "), tip = where(fit) } end
    end
  end
  -- a profession at the top of its rank
  local pr = ns.State and ns.State.Professions and ns.State.Professions() or {}
  for name, t in pairs(pr) do
    if PROFS[name] and type(t) == "table" and t.max and t.max > 0 and t.rank >= t.max and NEXT_AT[t.max] and lvl >= NEXT_AT[t.max] then
      local RK = { [75] = "Journeyman", [150] = "Expert", [225] = "Artisan" }
      local rank, key = RK[t.max], name:upper():gsub("%s", "")
      local row = { type = "skill", text = ("%s %d/%d: your trainer can teach the next rank"):format(name, t.rank, t.max) }
      local PR = loaded("professions") and ns.Professions
      if PR and rank then
        local src = PR.Source and PR.Source(key, rank)
        if src and src.npc then      -- a book or a quest on Forever, not a trainer
          row.text = ("%s %d/%d: %s %s"):format(name, t.rank, t.max, src.how == "book" and "buy the book" or "do the quest", src.item)
          local n = src.npc
          row.clickTip = ("%s %s: %s %s\n%s, %s%s (%s)\nNeeds %s.\nClick: an arrow leads you there."):format(rank, name, src.how == "book" and "the book" or "the quest", src.item, n[1], n[3], n[4] ~= "" and (", " .. n[4]) or "", n[5], src.req)
          row.click = function() if PR.LeadTrainer then PR.LeadTrainer({ name = n[1], zone = n[3], where = n[5] }) end end
        else
          local tr = PR.Trainers and PR.Trainers(key, rank) or {}
          if tr[1] then
            local lines = { ("%s %s trainers"):format(rank, name) }
            for i, x in ipairs(tr) do if i > 3 then break end lines[#lines + 1] = ("%s, %s (%s)"):format(x.name, tostring(x.zone), tostring(x.where)) end
            row.clickTip = table.concat(lines, "\n") .. "\nClick: an arrow leads you to the first."
            row.click = function() if PR.LeadTrainer then PR.LeadTrainer(tr[1]) end end
          end
        end
      end
      rows[#rows + 1] = row
    end
  end
  return rows, buttons
end
local LINES = { { key = "train", label = "Trainer" }, { key = "next", label = "Next spell" }, { key = "talent", label = "Talents" }, { key = "gear", label = "Gear" }, { key = "dungeon", label = "Dungeons" }, { key = "skill", label = "Skills" } }

local hideTok = 0
function L.Show(force, lvl, fresh)
  -- the title and the rows use the level the game says you are now (the cached player data can still hold the old one for a moment after a level-up)
  local live = A.Num(A.Safe(_G.UnitLevel, "player"))
  lvl = live or tonumber(lvl) or level()
  local rows, buttons = L.Rows(lvl)
  if #rows < 1 and not force then return end
  ns.Dock.Show("levelup", { force = force or fresh, title = "Level " .. lvl, icon = "Interface\\Icons\\Spell_Holy_SurgeOfLight", w = 340, rows = rows, buttons = buttons, lineTypes = LINES,
    tip = "What is new for you at this level: spells to train, talent points, gear in your bags, dungeons and professions. Right-click to snooze." })
  hideTok = hideTok + 1; local my = hideTok
  ns.Sched.After(900, function() if my == hideTok then ns.Dock.Hide("levelup") end end)    -- it goes away by itself after a quarter of an hour (a newer card keeps its own full time)
end
function L.OnEvent(ev, lvl)
  if ev ~= "PLAYER_LEVEL_UP" or not get("card") then return end
  local n = A.Num(lvl)
  ns.Sched.After(3, function() L.Show(false, n, true) end)              -- a new level is new news: it shows even if the last level's card was closed. A moment later, so the new spells and points are known
end
function L.Report()
  local rows = L.Rows(); local out = {}
  for _, r in ipairs(rows) do out[#out + 1] = r.text end
  return table.concat(out, "\n")
end
function L.Preview()
  ns.Preview.Show("levelup", "Level up preview", function(p)
    p:Box(0, 0, 340, 112, .09, .09, .12, .96)
    local y = 6
    for _, t in ipairs({ "|cff60d060Level 12!|r", "Trainer: 3 new spells for 1g 20s", "Next new spell: Fireball Rank 3 at level 14", "1 talent point to spend", "New dungeon: Ragefire Chasm", "Mining 75/75: your trainer can teach the next rank" }) do p:Text(8, y, t, .85, .9, 1, 324); y = y + 17 end
  end)
end
S.Define("levelup", {
  { key = "card", default = true, kind = "check", label = "Card", tip = "Show the Level up card when you gain a level. Off: nothing happens at level-up (you can still open it with the button)." },
})
ns.Mark("Helpers/LevelUp")

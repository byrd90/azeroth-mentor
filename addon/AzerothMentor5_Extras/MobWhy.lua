-- Creature tooltips (ported from the 4.6 MobWhy): a "Mentor: worth killing?" line on enemy tooltips. It uses only what Mentor can know for sure: your quest objectives, items this
-- creature has dropped for you before, how much XP its level is worth to you, rare or elite, whether another player tagged it, how many you killed, and how your fights against it went.
-- Short by default; hold Shift for every line. Not ported: the Facts layer (sightings, XP seen and usual drops from the shipped seed), the quest lines of party members read from other
-- addons' tooltip text, the tooltip size and width sliders.
local ns = AzerothMentor5NS
local M = {}
ns.MobWhy = M
local S, A = ns.Settings, ns.Api
local function clean(v) if type(v) == "string" and not A.IsSecret(v) then return v end end
local function num(v) if type(v) == "number" and not A.IsSecret(v) then return v end end
function M.GrayLevel(p)
  if p <= 5 then return 0 elseif p <= 39 then return p - math.floor(p / 10) - 5 elseif p <= 59 then return p - math.floor(p / 5) - 1 end
  return p - 9
end
local XPC = { none = { .62, .62, .62 }, low = { 1, .88, .3 }, good = { .4, 1, .5 }, great = { .35, .8, 1 } }

-- items this creature has dropped for you (green or better), from the loot card's own log: { { name, count } }
local function drops(name)
  local d = AzerothMentor5DB.m and AzerothMentor5DB.m.lootData; local lg = d and d.log
  if type(lg) ~= "table" then return nil end
  local t, list = {}, {}
  for _, e in ipairs(lg) do if e.from == name and e.link then t[e.link] = (t[e.link] or 0) + (tonumber(e.count) or 1) end end
  for link, c in pairs(t) do
    local nm, _, q = A.Safe(ns.Api.Old.GetItemInfo, link)
    if type(nm) == "string" and type(q) == "number" and q >= 2 then list[#list + 1] = { nm, c } end
  end
  table.sort(list, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
  return list
end
local function killsOf(name)
  local H = ns.History; local h = H and H.Store and H.Store()
  local e = h and h.kills and h.kills[name]
  return e and tonumber(e.n) or 0
end
-- quests in your log that this creature belongs to: a kill objective names it ("Dust Devil slain: 0/10")
local function needFor(name)
  local QL = _G.C_QuestLog; if not (QL and QL.GetNumQuestLogEntries and QL.GetInfo and QL.GetQuestObjectives) then return nil end
  local low = name:lower()
  local n = tonumber((A.Safe(QL.GetNumQuestLogEntries))) or 0
  for i = 1, n do
    local q = A.Safe(QL.GetInfo, i)
    if type(q) == "table" and not q.isHeader and q.questID and not (QL.ReadyForTurnIn and A.Yes(QL.ReadyForTurnIn, q.questID)) then
      local objs = A.Safe(QL.GetQuestObjectives, q.questID)
      if type(objs) == "table" then
        for _, o in ipairs(objs) do
          if type(o) == "table" and o.type == "monster" and type(o.text) == "string" and not o.finished and o.text:lower():find(low, 1, true) then return { title = q.title or "a quest", how = "kill" } end
        end
      end
    end
  end
end
-- is a quest line for this creature already on the tooltip (the game, Questie, Polestar)? then it is not repeated, it only decides the verdict
local function questShown(tt)
  local nm = tt.GetName and tt:GetName(); if not nm then return false end
  local n = tonumber(A.Safe(tt.NumLines, tt)) or 0
  for k = 2, n do
    local fs = _G[nm .. "TextLeft" .. k]; local t = fs and A.Safe(fs.GetText, fs)
    if type(t) == "string" and not A.IsSecret(t) and t:match("%d+/%d+") then return true end
  end
  return false
end

-- info = { name, level (-1 skull), plevel, class, tapped, drops, kills, grouped, need, quest (a quest line is already shown), mine = { n, d, dur, tk } }
-- returns lines { text, r, g, b, kind } the first one is the verdict
function M.Build(i)
  local out, good, bad = {}, {}, {}
  local lv, pl, cls = i.level, i.plevel or 1, i.class or "normal"
  local elite = (cls == "elite" or cls == "rareelite" or cls == "worldboss")
  local xp, tier
  if i.tapped then bad[#bad + 1] = "another player already tagged it: no XP or loot for you"
  elseif lv == nil then
  elseif lv < 0 or lv >= pl + 5 then bad[#bad + 1] = "far too strong for you right now" .. (lv < 0 and " (skull level)" or "")
  elseif lv <= M.GrayLevel(pl) then bad[#bad + 1] = "grey: it gives no XP"; tier = "none"
  elseif lv <= pl - 3 then xp = "ok XP"; tier = "low"
  elseif lv >= pl + 3 then xp = "excellent XP, hard fight"; tier = "great"
  else xp = "good XP"; tier = "good" end
  if i.drops and #i.drops > 0 and not i.tapped then
    local t = {}; for k = 1, math.min(3, #i.drops) do t[#t + 1] = i.drops[k][1] .. (i.drops[k][2] > 1 and (" x" .. i.drops[k][2]) or "") end
    good[#good + 1] = "has dropped for you: " .. table.concat(t, ", ")
  end
  if i.need and not i.quest then good[#good + 1] = "a kill objective of your quest \"" .. i.need.title .. "\"" end
  if cls == "rare" or cls == "rareelite" then good[#good + 1] = "a rare monster: usually better drops" end
  if elite and not i.tapped then
    if cls == "worldboss" then bad[#bad + 1] = "a world boss: needs a big group"
    elseif not i.grouped then bad[#bad + 1] = "an elite: about double XP, but much tougher, best with a group" else good[#good + 1] = "an elite: about double XP" end
  end
  local xpIdx
  if xp and not i.tapped then good[#good + 1] = xp .. (i.grouped and ", shared with your group" or ""); xpIdx = #good end
  local head
  local hasQuest = i.quest or i.need ~= nil
  if i.tapped or (#bad > 0 and not hasQuest) then head = { "Mentor: skip it", 1, .55, .4 }
  elseif #bad > 0 and i.need and not i.quest then head = { "Mentor: needed for a quest, but risky", 1, .85, .4 }
  elseif hasQuest or (i.drops and #i.drops > 0) or cls == "rare" or cls == "rareelite" then head = { "Mentor: worth killing" .. (i.quest and " (quest objective, see above)" or ""), .4, 1, .5 }
  elseif xp then
    local c = XPC[tier] or XPC.none
    head = { "Mentor: " .. xp .. (i.grouped and ", shared with your group" or ""), c[1], c[2], c[3] }
    if xpIdx and #good == 1 then good = {} end
  else head = { "Mentor: nothing special here", .7, .7, .75 } end
  head[5] = "head"; out[1] = head
  for _, g in ipairs(good) do out[#out + 1] = { "  + " .. g, .65, .95, .7, "good" } end
  for _, b in ipairs(bad) do out[#out + 1] = { "  - " .. b, 1, .7, .55, "bad" } end
  if i.kills and i.kills > 0 then out[#out + 1] = { "  You have killed " .. i.kills .. " of these.", .6, .6, .65, "kills", n = i.kills } end
  local m = i.mine
  if m then
    local txt = ("  Your fights: won %d/%d, about %ds each"):format(m.n - m.d, m.n, math.floor(m.dur + .5)) .. (m.tk > 0 and (", ~%d damage taken"):format(math.floor(m.tk + .5)) or "")
    out[#out + 1] = { txt .. (m.d > 0 and (". You died %d time%s."):format(m.d, m.d == 1 and "" or "s") or "."), m.d > 0 and 1 or .6, m.d > 0 and .7 or .6, m.d > 0 and .55 or .65, "fights", mine = m }
  end
  if not (_G.IsShiftKeyDown and _G.IsShiftKeyDown()) and not S.Get("mobwhy", "full") then return M.Compact(out) end
  return out
end
function M.Compact(full)
  local head, reasons, bits, bad = nil, {}, {}, false
  for _, l in ipairs(full) do
    local k = l[5]
    if k == "head" then head = l
    elseif k == "good" or k == "bad" then reasons[#reasons + 1] = l; if k == "bad" then bad = true end
    elseif k == "fights" and l.mine then local m = l.mine
      bits[#bits + 1] = ("%swon %d/%d|r%s, ~%ds"):format(m.d > 0 and "|cffffb04a" or "|cff66ff80", m.n - m.d, m.n, m.d > 0 and (", |cffff6655died " .. m.d .. "|r") or "", math.floor(m.dur + .5)) end
  end
  if not head then return full end
  local out = {}
  -- 5.0.784: the short form says the same with fewer words (the full sentences are behind Shift)
  local function strip(t) return (t:gsub("^%s*[%+%-]%s*", ""):gsub("^has dropped for you: ", "dropped: "):gsub(", shared with your group", ", shared"):gsub("^another player already tagged it: no XP or loot for you", "tagged: no XP or loot")
    :gsub("^far too strong for you right now", "far too strong"):gsub("^grey: it gives no XP", "grey: no XP"):gsub("^a kill objective of your quest ", "quest: "):gsub("^a rare monster: usually better drops", "rare: better drops")
    :gsub("^an elite: about double XP, but much tougher, best with a group", "elite: 2x XP, bring a group"):gsub("^an elite: about double XP", "elite: 2x XP"):gsub("^a world boss: needs a big group", "world boss: big group")) end
  head = { (head[1]:gsub(" %(quest objective, see above%)", " (quest)"):gsub(", shared with your group", ", shared"):gsub("needed for a quest, but risky", "quest, but risky")), head[2], head[3], head[4] }
  if #reasons == 1 then out[1] = { head[1] .. " - " .. strip(reasons[1][1]), head[2], head[3], head[4] }
  else out[1] = { head[1], head[2], head[3], head[4] }; for _, r in ipairs(reasons) do out[#out + 1] = { "  " .. (r[5] == "bad" and "- " or "+ ") .. strip(r[1]), r[2], r[3], r[4] } end end
  if #bits > 0 then out[#out + 1] = { "  " .. table.concat(bits, "  -  "), .6, .6, .65 } end
  if S.Get("mobwhy", "hint") ~= false then out[#out + 1] = { "  Shift: details", .45, .45, .5 } end
  return out
end
-- long lines are cut at word breaks (hanging indent) so the tooltip does not get wider than the game's own lines
function M.Wrap(lines)
  local out, max = {}, tonumber(S.Get("mobwhy", "width")) or 56
  for _, l in ipairs(lines) do
    local text = tostring(l[1] or ""); local ind = text:match("^(%s*)") or ""
    while max > 0 and #text > max do
      local cut = text:sub(1, max):match("^.*()%s") or max
      if cut < 20 then cut = max end
      out[#out + 1] = { (text:sub(1, cut):gsub("%s+$", "")), l[2], l[3], l[4] }
      text = ind .. "  " .. text:sub(cut + 1):gsub("^%s+", "")
    end
    out[#out + 1] = { text, l[2], l[3], l[4] }
  end
  return out
end
function M.Read(tt)
  local u = "mouseover"
  if not A.Yes(_G.UnitExists, u) or A.Yes(_G.UnitIsPlayer, u) or A.Yes(_G.UnitIsDead, u) or not A.Yes(_G.UnitCanAttack, "player", u) then return nil end
  local name = clean(A.Safe(_G.UnitName, u)); if not name then return nil end
  local ct = clean(A.Safe(_G.UnitCreatureType, u)); if ct == "Critter" or ct == "Non-combat Pet" then return nil end
  local info = { name = name, level = num((A.Safe(_G.UnitLevel, u))), plevel = num((A.Safe(_G.UnitLevel, "player"))) or 1, class = clean(A.Safe(_G.UnitClassification, u)) or "normal",
    tapped = A.Yes(_G.UnitIsTapDenied, u), drops = drops(name), kills = killsOf(name), need = needFor(name), quest = tt and questShown(tt), grouped = A.Yes(_G.IsInGroup) }
  if ns.Stats and ns.Stats.MobRecord and ns.Modules.IsOn("stats") then info.mine = ns.Stats.MobRecord(name) end
  return info
end
function M.Sample() return { name = "Mangy Wolf", level = 18, plevel = 18, class = "normal", kills = 14, grouped = false, mine = { n = 6, d = 1, dur = 14, tk = 210 }, drops = { { "Wolf Fang", 2 } } } end
function M.Report()
  local lines = M.Build(M.Sample()); local t = {}
  for _, l in ipairs(M.Wrap(lines)) do t[#t + 1] = l[1] end
  return ("Creature tooltips | module %s | full list %s | width %s | Shift held %s\nSample (a made-up wolf):\n%s"):format(ns.Modules.StatusText("mobwhy"), tostring(S.Get("mobwhy", "full")), tostring(S.Get("mobwhy", "width")), tostring(_G.IsShiftKeyDown and _G.IsShiftKeyDown() or false), table.concat(t, "\n"))
end
function M.Preview()
  ns.Preview.Show("mobwhy", "Creature tooltip preview", function(p) p:Box(0, 0, 330, 74, .02, .02, .04, .94); p:Text(8, 6, "Mangy Wolf", 1, .82, 0); p:Text(8, 22, "Level 18 Beast", 1, 1, 1); p:Text(8, 38, "Mentor: good XP", .4, 1, .5); p:Text(8, 54, "6 fights, won 5, ~14s   Hold Shift for the details", .6, .6, .65) end)
end
ns.Tips.Add("unit", "mobwhy", function(tt, _, out)
  if not ns.Modules.IsOn("mobwhy") then return end
  local info = M.Read(tt); if not info then return end
  for _, l in ipairs(M.Wrap(M.Build(info))) do ns.Tips.Line(out, l[1], nil, l[2], l[3], l[4]) end
end, 60)
S.Define("mobwhy", {
  { key = "full", default = false, kind = "check", label = "Full list", tip = "Always show the full list. Off: a short summary, Shift for details. On: always everything." },
  { key = "hint", default = true, kind = "check", label = "Show the \"Hold Shift\" hint", tip = "The small grey line under the short summary." },
  { key = "width", default = 56, kind = "slider", min = 24, max = 120, step = 2, label = "Width", tip = "Max width (characters per line). Long Mentor lines wrap at this width so the tooltip does not grow." },
})
ns.Mark("Extras/MobWhy")

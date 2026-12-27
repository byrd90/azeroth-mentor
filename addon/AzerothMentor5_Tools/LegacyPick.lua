-- Tools/LegacyPick: the Legacy perk picker for the Camping and Legacy window. Four quick questions (what you play, what sounds fun, what annoys you, main or alt) pick the perks to spend points on.
-- Perk text is from public Forever guides (build 1.60.1.70862 per the source) and not checked in game; six more perk slots are still "to be added" by the game.
local ns = AzerothMentor5NS
local L = ns.Legacy
local P = {}
L.Pick = P

-- tree, key, name, max rank, gate (points needed in the tree), parent perk, tags, effect text
P.PERKS = {
  { "Professions", "WO", "Working Overtime", 5, 0, nil, { "craft", "gather" }, "Skill-up chance +4/8/12/16/20%." },
  { "Professions", "BH", "Bountiful Harvest", 5, 0, nil, { "gather", "gold" }, "+20/40/60/80/100% Scarce material finds from Mining, Herbalism and Skinning." },
  { "Professions", "MC", "Master Chef", 5, 5, nil, { "cook" }, "Cooking recipes give an extra result at 10/20/30/40/50%." },
  { "Professions", "BA", "Bartering", 2, 5, nil, { "gold" }, "Vendor gold cost -5/-10%." },
  { "Professions", "PB", "Performance Bonus", 3, 5, "BH", { "gold" }, "5/10/15% chance per crate turn-in for +100% Merchant's Favor." },
  { "Professions", "LM", "Luremaster", 2, 5, nil, { "fish" }, "While a lure is active, 25/50% chance for an extra fish." },
  { "Professions", "DS", "Dedicated Study", 1, 10, "BA", { "craft" }, "+1 skill in your lowest tradeskill. At 300 in all your professions it also gives 2-4 random Elemental Essence. 25 sec cast, 23 hour cooldown." },
  { "Adventure", "WR", "Well Rested", 5, 0, nil, { "level" }, "Rested XP builds 4/8/12/16/20% faster and its cap rises by the same amount." },
  { "Adventure", "TA", "Thrill of Adventure", 5, 0, nil, { "level", "survive" }, "Killing blows on non-trivial enemies restore 1/2/3/4/5% of max Health and Mana over 10 sec. Not in dungeons, raids or battlegrounds." },
  { "Adventure", "HA", "High Alert", 2, 5, nil, { "pvp", "survive" }, "Detect stealthed targets as if your level were 1 or 2 higher. Not in battlegrounds." },
  { "Adventure", "TL", "Talented", 5, 5, "WR", { "level" }, "Class talent points start at level 9/8/7/6/5 instead of 10 (total still capped at 51)." },
  { "Adventure", "FG", "Field Guide", 3, 5, nil, { "camp" }, "Camping feature cooldown -8/17/25%." },
  { "Adventure", "FF", "Frequent Flier", 1, 10, "FG", { "travel" }, "Flight paths cost 50% less and flight mounts are 20% faster." },
  { "Adventure", "FM", "Field Medicine", 2, 5, nil, { "survive" }, "Recently Bandaged is 5/10 sec shorter. Not in dungeons, raids or battlegrounds." },
  { "Resourcefulness", "GO", "Gourmand", 3, 0, nil, { "cook", "camp" }, "Food buff duration +33/67/100%." },
  { "Resourcefulness", "QD", "The Quick and the Dead", 2, 0, nil, { "survive", "dungeon" }, "Move 5/10% faster while dead. After resurrecting, helpful spells cost nothing for 1 or 2 min, or until combat." },
  { "Resourcefulness", "RE", "Reinforce", 5, 0, nil, { "survive", "gold" }, "8/16/24/32/40% less durability loss on death." },
  { "Resourcefulness", "FH", "For Great Honor", 5, 5, nil, { "pvp" }, "Honor gain +2/4/6/8/10%." },
  { "Resourcefulness", "DI", "Diplomat", 5, 5, nil, { "rep" }, "Reputation gain +2/4/6/8/10%." },
  { "Resourcefulness", "PE", "Permanence", 2, 5, "GO", { "camp" }, "Long party and raid class buffs and camp rest benefits last 50/100% longer." },
  { "Resourcefulness", "RC", "Reagent Economy", 1, 10, "QD", { "gold", "camp" }, "Class abilities need no vendor reagents, and Tier 1 camp features cost no reagents to craft." },
}
P.TREES = { "Professions", "Adventure", "Resourcefulness" }
local I = "Interface\\Icons\\"
local TAGICON = { level = I .. "INV_Misc_Map_01", gather = I .. "INV_Pick_02", craft = I .. "INV_Hammer_20", cook = I .. "INV_Misc_Food_15", fish = I .. "Trade_Fishing", pvp = I .. "INV_Sword_27",
  dungeon = I .. "INV_Misc_Key_03", camp = I .. "Spell_Fire_Fire", travel = I .. "Ability_Mount_RidingHorse", gold = I .. "INV_Misc_Coin_01", survive = I .. "INV_Shield_05", rep = I .. "INV_Misc_Note_01" }
local TREEICON = { Professions = I .. "INV_Hammer_20", Adventure = I .. "INV_Misc_Map_01", Resourcefulness = I .. "INV_Misc_Bag_08" }
local TAGWORD = { level = "levelling", gather = "gathering", craft = "crafting", cook = "cooking", fish = "fishing", pvp = "PvP", dungeon = "dungeons", camp = "camping", travel = "travel", gold = "gold", survive = "staying alive", rep = "reputation" }

-- the questions: { id, text, multi, options = { { label, tags } } }
P.QUESTIONS = {
  { "q1", "What will you mostly do?", true, { { "Level up", { "level" } }, { "Gather", { "gather" } }, { "Craft", { "craft" } }, { "Cook or fish", { "cook", "fish" } }, { "PvP", { "pvp" } }, { "Dungeons and raids", { "dungeon" } }, { "Camp and rest", { "camp" } } } },
  { "q2", "What sounds most fun?", false, { { "Exploring the world", { "level", "travel" } }, { "Making gold", { "gold", "gather" } }, { "Fighting players", { "pvp" } }, { "Running dungeons", { "dungeon", "survive" } }, { "Cosy camp life", { "camp", "cook" } }, { "Mastering professions", { "craft", "gather" } } } },
  { "q3", "What annoys you most?", true, { { "Slow levelling", { "level" } }, { "Dying costs", { "survive" } }, { "Expensive flights", { "travel" } }, { "Reputation grind", { "rep" } }, { "Gold and reagents", { "gold" } }, { "Slow skill-ups", { "craft" } } } },
  { "q4", "Is this character a main or an alt?", false, { { "Main", { "level", "survive", "gold" } }, { "Levelling alt", { "level", "travel" } }, { "Gathering alt", { "gather", "craft", "gold" } }, { "Camp helper", { "camp", "cook" } } } },
}
local WEIGHT = { q1 = 3, q2 = 4, q3 = 3, q4 = 2 }

local function db()
  AzerothMentor5DB.m = AzerothMentor5DB.m or {}
  local d = AzerothMentor5DB.m.legacyPick or {}; AzerothMentor5DB.m.legacyPick = d
  d.ans = d.ans or {}; d.step = d.step or 1; d.pts = tonumber(d.pts) or 16
  return d
end
function P.TagWeights(ans)
  local w = {}
  for _, q in ipairs(P.QUESTIONS) do
    local chosen = ans[q[1]] or {}
    for i, o in ipairs(q[4]) do
      if chosen[i] then for _, t in ipairs(o[2]) do w[t] = (w[t] or 0) + WEIGHT[q[1]] end end
    end
  end
  return w
end
local function perkValue(p, w)
  local v = 0; for _, t in ipairs(p[7]) do v = v + (w[t] or 0) end
  return v
end
-- is a rank vector legal: parents taken, and a gate needs that many points already in the tree from lower gates
local function legal(perks, r)
  local idx = {}; for i, p in ipairs(perks) do idx[p[2]] = i end
  for i, p in ipairs(perks) do
    if r[i] > 0 then
      if p[6] and (r[idx[p[6]]] or 0) < 1 then return false end
      if p[5] > 0 then
        local have = 0; for j, q in ipairs(perks) do if q[5] < p[5] then have = have + r[j] end end
        if have < p[5] then return false end
      end
    end
  end
  return true
end
-- best build per number of points for one tree: best[n] = { value, ranks }
local function treeBest(tree, w, cap)
  local perks = {}; for _, p in ipairs(P.PERKS) do if p[1] == tree then perks[#perks + 1] = p end end
  local best, r = {}, {}
  local function rec(i, pts, val)
    if i > #perks then
      if (not best[pts] or val > best[pts][1]) and legal(perks, r) then local c = {}; for k = 1, #r do c[k] = r[k] end; best[pts] = { val, c } end
      return
    end
    local p = perks[i]; local per = perkValue(p, w)
    for k = 0, p[4] do
      if pts + k > cap then break end
      r[i] = k; rec(i + 1, pts + k, val + per * k * (1 - 0.04 * math.max(0, k - 1)) + (k > 0 and 0.001 or 0))
    end
    r[i] = 0
  end
  rec(1, 0, 0)
  return best, perks
end
-- the suggested build for a point budget: { { tree, perk, rank }, ... } and total value
function P.Build(w, budget)
  local per = {}
  for _, t in ipairs(P.TREES) do local b, perks = treeBest(t, w, budget); per[#per + 1] = { tree = t, best = b, perks = perks } end
  local top, pick = -1, nil
  for a = 0, budget do
    for b = 0, budget - a do
      for c = 0, budget - a - b do
        local A, B, C = per[1].best[a], per[2].best[b], per[3].best[c]
        if A and B and C then local v = A[1] + B[1] + C[1]; if v > top + 1e-9 then top = v; pick = { A, B, C } end end
      end
    end
  end
  local out = {}
  if pick then
    for ti = 1, 3 do for i, p in ipairs(per[ti].perks) do local k = pick[ti][2][i]; if k > 0 then out[#out + 1] = { tree = per[ti].tree, perk = p, rank = k } end end end
  end
  return out, top
end

local function H(t) return { head = true, a = t } end
local function wrapRows(text, out, width)
  width = width or 84
  local line = ""
  for word in tostring(text):gmatch("%S+") do
    if #line + #word + 1 > width and line ~= "" then out[#out + 1] = { a = line }; line = word else line = (line == "" and word or (line .. " " .. word)) end
  end
  if line ~= "" then out[#out + 1] = { a = line } end
end
local function ranksText(p, k)
  return k .. "/" .. p[4]
end
local function rankWord(n) return n .. (n == 1 and " rank" or " ranks") end
local function reasons(p, w)
  local t = {}; for _, tag in ipairs(p[7]) do if (w[tag] or 0) > 0 then t[#t + 1] = TAGWORD[tag] or tag end end
  return #t > 0 and ("Fits: " .. table.concat(t, ", ")) or "No match with your answers"
end

function P.PickRows(paint)
  local d = db(); local out = {}
  local step = d.step
  if step <= #P.QUESTIONS then
    local q = P.QUESTIONS[step]
    out[#out + 1] = H(("Question %d of %d: %s"):format(step, #P.QUESTIONS, q[2]))
    out[#out + 1] = { a = q[3] and "Pick any number." or "Pick one.", tip = "Your answers only weigh the suggestion. You can retake the quiz at any time." }
    local chosen = d.ans[q[1]] or {}
    for i, o in ipairs(q[4]) do
      out[#out + 1] = { a = o[1], icon = TAGICON[o[2][1]] or TAGICON.level, sel = chosen[i] and true or nil, b = chosen[i] and "|cff66dd66Picked|r" or nil, tip = "Counts toward: " .. (function() local t = {}; for _, g in ipairs(o[2]) do t[#t + 1] = TAGWORD[g] or g end; return table.concat(t, ", ") end)(),
        click = function()
          local c = d.ans[q[1]] or {}; d.ans[q[1]] = c
          if q[3] then c[i] = not c[i] or nil else for k in pairs(c) do c[k] = nil end c[i] = true end
          paint()
        end }
    end
    local any = next(chosen) ~= nil
    out[#out + 1] = { btn = true, a = step < #P.QUESTIONS and (any and "Next  >" or "Next  >   (skip)") or "Show my build  >", tip = "Go on to the next step.", click = function() d.step = step + 1; paint() end }
    if step > 1 then out[#out + 1] = { btn = true, a = "<  Back", click = function() d.step = step - 1; paint() end } end
    return out
  end
  local w = P.TagWeights(d.ans)
  local any = next(w) ~= nil
  out[#out + 1] = H("Your suggested Legacy build")
  out[#out + 1] = { btn = true, a = "Points to spend: " .. d.pts .. "   (click to change: 4, 8, 12, 16)", tip = "Each character can spend up to 16 Legacy points at launch. Points are earned account-wide.",
    click = function() d.pts = d.pts >= 16 and 4 or (d.pts + 4); paint() end }
  if not any then
    out[#out + 1] = { a = "You skipped every question, so there is nothing to match yet. Retake the quiz." }
  else
    local build, val = P.Build(w, d.pts)
    local spent, byTree = 0, {}
    for _, e in ipairs(build) do spent = spent + e.rank; byTree[e.tree] = (byTree[e.tree] or 0) + e.rank end
    local lastTree
    for _, e in ipairs(build) do
      if e.tree ~= lastTree then lastTree = e.tree; out[#out + 1] = { head = true, a = e.tree, b = (byTree[e.tree] or 0) .. " points" } end
      out[#out + 1] = { a = e.perk[3], icon = TREEICON[e.tree], b = ranksText(e.perk, e.rank), tip = e.perk[3] .. " (" .. e.rank .. " of " .. e.perk[4] .. " ranks)\n" .. e.perk[8] .. "\n" .. reasons(e.perk, w) .. (e.perk[5] > 0 and ("\nNeeds " .. e.perk[5] .. " points in " .. e.tree .. " first") or "") .. (e.perk[6] and ("\nNeeds a rank in " .. e.perk[6]) or "") }
    end
    if #build == 0 then out[#out + 1] = { a = "No perk matches your answers well. Retake the quiz." } end
    out[#out + 1] = { a = ("Uses %d of %d points."):format(spent, d.pts), tip = "Mentor spends points where your answers matter most. It assumes a gate counts points from lower perks of the same tree, which is how the guides describe it. Check it in the Legacy window." }
  end
  out[#out + 1] = { btn = true, a = "Retake the quiz", click = function() d.step = 1; d.ans = {}; paint() end }
  out[#out + 1] = { btn = true, a = "Change my answers", click = function() d.step = 1; paint() end }
  out[#out + 1] = { a = "Perk text comes from public guides and is not checked in game. Six perk slots are not released yet." }
  return out
end

function P.PerksRows(paint)
  local d = db(); local w = P.TagWeights(d.ans)
  local build = next(w) and P.Build(w, d.pts) or {}
  local mark = {}; for _, e in ipairs(build) do mark[e.perk[2]] = e.rank end
  local out, last = {}, nil
  for _, p in ipairs(P.PERKS) do
    if p[1] ~= last then last = p[1]; out[#out + 1] = H(p[1]) end
    out[#out + 1] = { a = (mark[p[2]] and "* " or "") .. p[3], b = (mark[p[2]] and (mark[p[2]] .. " of ") or "") .. rankWord(p[4]), tip = p[8] .. (p[5] > 0 and ("\nNeeds " .. p[5] .. " points in " .. p[1] .. " first") or "\nNo requirement") .. (p[6] and ("\nNeeds a rank in " .. p[6]) or "") .. (mark[p[2]] and "\n* In your suggested build" or "") }
  end
  out[#out + 1] = { a = "* marks your suggested build (Pick tab). Hover a perk for what it does." }
  return out
end

function P.Report()
  local d = db(); local w = P.TagWeights(d.ans)
  local t = { ("Legacy picker: step %d, points %d, perks known %d"):format(d.step, d.pts, #P.PERKS) }
  local tags = {}; for k, v in pairs(w) do tags[#tags + 1] = k .. "=" .. v end; table.sort(tags)
  t[#t + 1] = "answers weigh: " .. (#tags > 0 and table.concat(tags, ", ") or "nothing")
  if next(w) then
    local build, val = P.Build(w, d.pts)
    for _, e in ipairs(build) do t[#t + 1] = ("  %s: %s %d/%d"):format(e.tree, e.perk[3], e.rank, e.perk[4]) end
  end
  return table.concat(t, "\n")
end
ns.Mark("Tools/LegacyPick")

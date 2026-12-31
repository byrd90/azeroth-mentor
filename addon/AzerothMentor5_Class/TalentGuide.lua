-- Class/TalentGuide: a short summary of every talent you have taken ("Shadow Mastery increases Shadow damage by 10%"), what the build is good for, and the play style it makes.
-- Opens beside the game's talent window. Reads the talent texts the game gives (classic talent calls, or the trait tree); wording it cannot summarise is shown in the game's own words.
local ns = AzerothMentor5NS
local S, A = ns.Settings, ns.Api
local G = {}
ns.TalentGuide = G

local function clean(s) s = tostring(s or ""); s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("%s+", " "); return (s:gsub("^ ", ""):gsub(" $", "")) end
local function num(v) v = tonumber(v); return v end

-- one talent text -> one line + a kind. Returns line, kind, parsed
local function nice(n) n = tostring(n):gsub("%.0$", ""); return n end
function G.Summarize(name, desc)
  local d = clean(desc); if d == "" then return name .. ": no text from the game", "other", false end
  if d:find("[^%d%.]0%%") then
    local first0 = (d:match("^(.-[%.!])%s") or d):gsub("%s*by 0%%", ""):gsub("%.$", "")
    local a, v, sp = first0:match("[Ii]ncreases the amount of (.-) (%a+) by your (.-) spell")
    if a then return ("%s: more %s %s by %s (the game shows no number yet)"):format(name, a:lower(), v, sp), "utility", true end
    return name .. ": " .. first0 .. " (the game shows no number yet)", "other", false
  end
  do
    local a, v, sp, pc = d:match("[Ii]ncreases the amount of (.-) (%a+) by your (.-) spell by (%d+%.?%d*)%%")
    if a then return ("%s: %s%% more %s %s by %s"):format(name, nice(pc), a:lower(), v, sp), "utility", true end
    local who, pc3 = d:match("[Ii]ncreases all damage done by your (.-) by (%d+%.?%d*)%%")
    if who then return ("%s increases %s damage by %s%%"):format(name, who:find("Imp") and "your demon's" or "your pet's", nice(pc3)), "damage", true end
    local ct, mc = d:match("[Yy]our next .- [Ss]ummon spell has its casting time reduced by (%d+%.?%d*) sec and its Mana cost reduced by (%d+)%%")
    if ct then return ("%s: next demon summon is %s sec faster and %s%% cheaper"):format(name, nice(ct), mc), "haste", true end
    local ef, pc4 = d:match("[Ii]ncreases the effectiveness of (.-) by (%d+%.?%d*)%%")
    if ef then return ("%s increases %s by %s%%"):format(name, ef:gsub("^your ", ""):sub(1, 60), nice(pc4)), "survive", true end
  end
  local function tgt(s) s = s:gsub("^your ", ""):gsub("^the ", ""); return s end
  local x, n, u
  x, n, u = d:match("[Rr]educes the cast time of your (.-) by (%d+%.?%d*) (sec)")
  if not x then x, n, u = d:match("[Rr]educes the casting time of your (.-) by (%d+%.?%d*) (sec)") end
  if x then return ("%s reduces cast time of %s by %s sec"):format(name, tgt(x), nice(n)), "haste", true end
  x, n, u = d:match("[Rr]educes the cooldown of your (.-) by (%d+%.?%d*) (%a+)")
  if x then return ("%s reduces cooldown of %s by %s %s"):format(name, tgt(x), nice(n), u), "haste", true end
  x, n = d:match("[Rr]educes the (%a+) cost of your (.-) by (%d+%.?%d*)%%")
  local res, tg, pc = d:match("[Rr]educes the (%a+) cost of your (.-) by (%d+%.?%d*)%%")
  if res then return ("%s reduces %s cost of %s by %s%%"):format(name, res, tgt(tg), nice(pc)), "cost", true end
  res, tg, pc = d:match("[Rr]educes the (%a+) cost of (.-) by (%d+%.?%d*)%%")
  if res then return ("%s reduces %s cost of %s by %s%%"):format(name, res, tgt(tg), nice(pc)), "cost", true end
  local kind, who, pc2 = d:match("[Ii]ncreases the (damage) done by your (.-) by (%d+%.?%d*)%%")
  if not kind then kind, who, pc2 = d:match("[Ii]ncreases the (healing) done by your (.-) by (%d+%.?%d*)%%") end
  if not kind then kind, who, pc2 = d:match("[Ii]ncreases the (damage) of your (.-) by (%d+%.?%d*)%%") end
  if not kind then kind, who, pc2 = d:match("[Ii]ncreases the (healing) of your (.-) by (%d+%.?%d*)%%") end
  if kind then return ("%s increases %s %s by %s%%"):format(name, tgt(who), kind, nice(pc2)), kind == "healing" and "heal" or "damage", true end
  who, kind, pc2 = d:match("[Ii]ncreases (.-) (damage) by (%d+%.?%d*)%%")
  if not who then who, kind, pc2 = d:match("[Ii]ncreases (.-) (healing) by (%d+%.?%d*)%%") end
  if who and #who < 40 then return ("%s increases %s %s by %s%%"):format(name, tgt(who), kind, nice(pc2)), kind == "healing" and "heal" or "damage", true end
  who, pc2 = d:match("[Ii]ncreases the critical strike chance of your (.-) by (%d+%.?%d*)%%")
  if not who then who, pc2 = d:match("[Ii]ncreases your critical strike chance with (.-) by (%d+%.?%d*)%%") end
  if who then return ("%s increases crit chance of %s by %s%%"):format(name, tgt(who), nice(pc2)), "crit", true end
  who, pc2 = d:match("[Ii]ncreases your critical strike chance by (%d+%.?%d*)%%")
  if who then return ("%s increases your crit chance by %s%%"):format(name, nice(who)), "crit", true end
  who, n = d:match("[Ii]ncreases the duration of your (.-) by (%d+%.?%d*) sec")
  if who then return ("%s increases duration of %s by %s sec"):format(name, tgt(who), nice(n)), "damage", true end
  who, pc2 = d:match("[Rr]educes (.-) damage taken by (%d+%.?%d*)%%")
  if not who then who, pc2 = d:match("[Rr]educes (.-) damage taken by (%d+%.?%d*)%%") end
  if who then return ("%s reduces %s damage taken by %s%%"):format(name, who, nice(pc2)), "survive", true end
  who, pc2 = d:match("[Ii]ncreases your (.-) by (%d+%.?%d*)%%")
  if who and #who < 36 then
    local k = "utility"; local lw = who:lower()
    if lw:find("hit") or lw:find("haste") or lw:find("critical") or lw:find("attack power") or lw:find("spell power") then k = "damage"
    elseif lw:find("dodge") or lw:find("parry") or lw:find("armor") or lw:find("health") or lw:find("stamina") or lw:find("block") or lw:find("resist") then k = "survive"
    elseif lw:find("mana") or lw:find("spirit") or lw:find("intellect") or lw:find("regen") then k = "cost" end
    return ("%s increases your %s by %s%%"):format(name, who, nice(pc2)), k, true
  end
  pc2, who = d:match("(%d+%.?%d*)%% chance to (.-)[%.,]")
  if pc2 and who then
    local lw = who:lower(); local k = (lw:find("dodge") or lw:find("absorb") or lw:find("heal") or lw:find("block")) and "survive" or (lw:find("stun") or lw:find("silence") or lw:find("slow") or lw:find("snare") or lw:find("interrupt")) and "utility" or "damage"
    return ("%s gives a %s%% chance to %s"):format(name, nice(pc2), who:sub(1, 60)), k, true
  end
  local first = d:match("^(.-[%.!])%s") or d
  if #first > 80 then first = first:sub(1, 77) .. "..." end
  return name .. ": " .. first, "other", false
end

-- every talent the character has points in: { name, rank, max, tree, desc, icon }
local tipf
local function tipLines(tab, idx)
  if not (_G.CreateFrame and _G.GameTooltip) then return nil end
  if not tipf then tipf = _G.CreateFrame("GameTooltip", "AzerothMentor5TalGuideTip", _G.UIParent, "GameTooltipTemplate") end
  tipf:SetOwner(_G.UIParent, "ANCHOR_NONE"); tipf:ClearLines()
  local ok = pcall(tipf.SetTalent, tipf, tab, idx); if not ok then return nil end
  local best = ""
  for i = 2, tipf:NumLines() do
    local fs = _G["AzerothMentor5TalGuideTipTextLeft" .. i]; local t = fs and fs:GetText()
    if t and #t > #best and not t:find("^Rank %d") and not t:find("^Requires") and not t:find("^Click to") then best = t end
  end
  return best
end
function G.Collect()
  local out, treeN, how = {}, {}, "none"
  if _G.GetNumTalentTabs and _G.GetTalentInfo then
    how = "talent calls"
    for t = 1, tonumber((A.Safe(_G.GetNumTalentTabs))) or 0 do
      local tn = A.Safe(_G.GetTalentTabInfo, t); if type(tn) ~= "string" then tn = "Tree " .. t end
      for i = 1, math.min(tonumber((A.Safe(_G.GetNumTalents, t))) or 0, 40) do
        local name, icon, _, _, rank, max = A.Safe(_G.GetTalentInfo, t, i)
        rank = tonumber(rank) or 0
        if type(name) == "string" and rank > 0 then
          treeN[tn] = (treeN[tn] or 0) + rank
          out[#out + 1] = { name = name, rank = rank, max = tonumber(max) or rank, tree = tn, icon = icon, desc = tipLines(t, i) }
        end
      end
    end
  end
  local CT, CTr = _G.C_ClassTalents, _G.C_Traits
  if #out == 0 and CT and CTr and CT.GetActiveConfigID then
    how = "trait tree"
    local ok, cid = pcall(CT.GetActiveConfigID)
    local oki, info = false, nil
    if ok and cid then oki, info = pcall(CTr.GetConfigInfo, cid) end
    if oki and type(info) == "table" and type(info.treeIDs) == "table" then
      for _, tid in ipairs(info.treeIDs) do
        local okn, nodes = pcall(CTr.GetTreeNodes, tid)
        for _, nid in ipairs(okn and type(nodes) == "table" and nodes or {}) do
          local okx, ni = pcall(CTr.GetNodeInfo, cid, nid)
          local rk = okx and type(ni) == "table" and tonumber(ni.currentRank) or 0
          if rk > 0 and type(ni.entryIDs) == "table" then
            local eid = (ni.activeEntry and tonumber(ni.activeEntry.entryID)) or tonumber(ni.entryIDs[1])
            local oke, ei = pcall(CTr.GetEntryInfo, cid, eid)
            local did = oke and type(ei) == "table" and tonumber(ei.definitionID)
            local okd, di = pcall(CTr.GetDefinitionInfo, did)
            local sid = okd and type(di) == "table" and tonumber(di.spellID)
            if sid and _G.C_Spell then
              local nm = A.Safe(_G.C_Spell.GetSpellName, sid); local ds = _G.C_Spell.GetSpellDescription and A.Safe(_G.C_Spell.GetSpellDescription, sid)
              if type(nm) == "string" then out[#out + 1] = { name = nm, rank = rk, max = tonumber(ni.maxRanks) or rk, tree = "Talents", desc = type(ds) == "string" and ds or "" } end
            end
          end
        end
      end
    end
  end
  for _, e in ipairs(out) do e.line, e.kind, e.parsed = G.Summarize(e.name, e.desc) end
  return out, treeN, how
end

local PLAY = {
  damage = "You hit harder with the buttons you already press: more damage from your own spells, so keep your usual rotation and let the numbers carry you.",
  haste = "You act faster: shorter casts and cooldowns mean more presses per minute and less standing still.",
  cost = "You last longer: cheaper spells and better regeneration, so fewer rests and drinks between pulls.",
  crit = "Spiky damage: more crits, so fights swing on bursts. Good for killing things quickly, less steady.",
  survive = "Sturdy: more health, armor or avoidance. You can take more at once and recover less often.",
  heal = "Support: stronger healing, for yourself and for a group.",
  utility = "Reactive: procs and control effects. You get extra turns when luck or timing lines up.",
  other = "A mix of effects that do not fit one style yet.",
}
local KINDWORD = { damage = "damage", haste = "speed", cost = "mana saving", crit = "crits", survive = "survival", heal = "healing", utility = "utility", other = "other" }
function G.Playstyle(list, treeN)
  if #list == 0 then return { "No talent points spent yet. Spend a point and this fills in." } end
  local score, total = {}, 0
  for _, e in ipairs(list) do score[e.kind] = (score[e.kind] or 0) + e.rank; total = total + e.rank end
  local order = {}; for k in pairs(score) do order[#order + 1] = k end
  table.sort(order, function(a, b) if score[a] ~= score[b] then return score[a] > score[b] end return a < b end)
  local lines = {}
  local trees = {}; for t, p in pairs(treeN) do trees[#trees + 1] = t end
  table.sort(trees, function(a, b) return treeN[a] > treeN[b] end)
  if #trees > 0 then
    local parts = {}; for _, t in ipairs(trees) do parts[#parts + 1] = t .. " " .. treeN[t] end
    lines[#lines + 1] = "Points: " .. table.concat(parts, ", ") .. (#trees > 1 and treeN[trees[1]] > total * .6 and ("  (mostly " .. trees[1] .. ")") or "")
  end
  local top = order[1]
  lines[#lines + 1] = "Good for: " .. KINDWORD[top] .. (order[2] and (" and " .. KINDWORD[order[2]]) or "") .. " (" .. total .. " points in " .. #list .. " talents)"
  lines[#lines + 1] = "Play style: " .. PLAY[top]
  if order[2] and order[2] ~= "other" and score[order[2]] >= total * .25 then lines[#lines + 1] = "Also: " .. PLAY[order[2]] end
  return lines
end

-- 5.0.334: plain words for the game terms a talent line uses, shown under the talent's own text in its tooltip
local GLOSS = {
  { "stamina", "Stamina: a stat that gives you more total health." },
  { "intellect", "Intellect: a stat that gives casters more mana and a little more spell crit." },
  { "spirit", "Spirit: a stat that makes your health and mana come back faster when you are not casting." },
  { "strength", "Strength: a stat that raises the damage of melee attacks (and blocking for shield users)." },
  { "agility", "Agility: a stat that raises melee and ranged crit and dodge, and armor." },
  { "armor", "Armor: reduces the damage you take from melee hits." },
  { "critical", "Critical strike (crit): an attack or spell that hits for extra damage, usually about double." },
  { "crit", "Crit: the chance an attack or spell hits for extra damage." },
  { "cast time", "Cast time: how long a spell takes to finish. Shorter means more spells in the same fight." },
  { "cooldown", "Cooldown: how long you wait before you can use the ability again." },
  { "mana cost", "Mana cost: the mana a spell uses up. Lower means you run out later." },
  { "mana", "Mana: the resource spells use. When it is empty you cannot cast." },
  { "threat", "Threat: how much the enemy wants to attack you. High threat pulls enemies onto you." },
  { "dodge", "Dodge: the chance to avoid a melee hit completely." },
  { "parry", "Parry: the chance to deflect a melee hit completely." },
  { "haste", "Haste: makes you cast and attack faster." },
  { "shadow damage", "Shadow damage: damage from shadow spells such as Shadow Bolt, Corruption and Curse of Agony." },
  { "fire damage", "Fire damage: damage from fire spells such as Immolate and Searing Pain." },
  { "damage over time", "Damage over time (DoT): damage that ticks on the enemy for a while after you cast it." },
  { "health funnel", "Health Funnel: you give some of your own health to heal your demon." },
  { "life tap", "Life Tap: you turn some of your health into mana." },
  { "soul shard", "Soul Shard: an item a warlock makes by killing an enemy that gives experience, used to summon demons." },
  { "pet", "Pet: the demon or animal that fights for you." },
  { "resistance", "Resistance: lowers the magic damage you take from one school (fire, shadow, and so on)." },
  { "global cooldown", "Global cooldown: the short pause after any spell before the next one." },
}
local function explainWords(text)
  local low = tostring(text or ""):lower(); local out, seen = {}, {}
  for _, g in ipairs(GLOSS) do
    if #out < 4 and low:find(g[1], 1, true) and not seen[g[2]] then
      local dup = false; for _, o in ipairs(out) do if o:find(g[1], 1, true) == 1 then dup = true end end      -- "crit" after "critical"
      if not dup then seen[g[2]] = true; out[#out + 1] = g[2] end
    end
  end
  if #out == 0 then return "" end
  return "\n\n|cff9fd0ffWhat the words mean|r\n" .. table.concat(out, "\n")
end

function G.Rows()
  local list, treeN, how = G.Collect()
  local rows = {}
  rows[#rows + 1] = { a = "Play style", head = true }
  for _, l in ipairs(G.Playstyle(list, treeN)) do rows[#rows + 1] = { a = l } end
  rows[#rows + 1] = { a = "TL;DR of your talents", head = true }
  local unp = 0
  table.sort(list, function(a, b) if a.tree ~= b.tree then return a.tree < b.tree end return a.name < b.name end)
  for _, e in ipairs(list) do
    if not e.parsed then unp = unp + 1 end
    rows[#rows + 1] = { a = (e.parsed and "" or "|cff8d99b8") .. e.line .. (e.parsed and "" or "|r"), b = e.rank .. "/" .. e.max, icon = e.icon, short = true, tip = (e.tree and (e.tree .. "\n") or "") .. clean(e.desc) .. explainWords(tostring(e.line or "") .. " " .. tostring(e.desc or "")) }
  end
  if unp > 0 then rows[#rows + 1] = { a = ("%d talents have wording Mentor cannot summarise yet (grey, in the game's words). Coming soon."):format(unp) } end
  if #list == 0 then rows[#rows + 1] = { a = "You have not taken any talents." } end
  return rows, list, treeN, how
end

local win
function G.Paint()
  if not (win and win:IsShown()) then return end
  local ok, rows = pcall(G.Rows)
  if not ok then ns.Err("talent guide", rows); rows = { { a = "Mentor could not build this page. The error was saved (Dev tools)." } } end
  win:Set(rows, 0)
end
local ROOTS = { "PlayerTalentFrame", "TalentFrame", "ClassTalentFrame", "PlayerSpellsFrame", "TalentViewerFrame" }
local function root() for _, n in ipairs(ROOTS) do local r = _G[n]; if r and r.IsShown and r:IsShown() then return r end end end
local hooked, placed = {}, false
function G.Open(withGame)
  if not win then
    win = ns.LineWin.New({ key = "talentguide", title = "Talent guide", banner = { icon = "Interface\\Icons\\Ability_Marksmanship", noun = "pick", b = "Where your talent points go", tint = { .55, .75, 1 } }, w = 560, rows = 16, grow = 6, fit = true, minW = 420, aw = 470, rh = 20, empty = "Nothing to show.",
      foot = { { "Refresh", function() G.Paint() end }, { "Copy", function() ns.TestWin.Copy(G.Report()) end } } })
  end
  local r = withGame and root()
  if r and not placed and win.ClearAllPoints and r.GetRight then
    local right = r:GetRight(); local sw = _G.UIParent and _G.UIParent:GetWidth() or 0
    if right and sw > 0 and right + 570 <= sw then win:ClearAllPoints(); win:SetPoint("TOPLEFT", r, "TOPRIGHT", 6, 0); placed = true end
  end
  win:Show(); if win.Raise then win:Raise() end; G.Paint()
  for _, n in ipairs(ROOTS) do
    local f = _G[n]
    if f and f.HookScript and not hooked[f] then
      hooked[f] = true
      f:HookScript("OnHide", function() if win and S.Get("talents", "guide") ~= false and win.fromGame then win:Hide() end end)
    end
  end
  win.fromGame = withGame and true or false
end
-- the game's talent-window toggle ran
function G.OnHook()
  if S.Get("talents", "guide") == false then return end
  ns.Sched.After(.4, function() if root() then G.Open(true) elseif win and win.fromGame then win:Hide() end end)
end
local started
function G.Start()
  if started then return end; started = true
  for _, e in ipairs({ "CHARACTER_POINTS_CHANGED", "PLAYER_TALENT_UPDATE", "ACTIVE_TALENT_GROUP_CHANGED", "TRAIT_CONFIG_UPDATED" }) do
    ns.Ev.On(e, "talentguide", function() ns.Ev.Coalesce("talentguide", .6, G.Paint) end)
  end
end
function G.Report()
  local rows, list, treeN, how = G.Rows()
  local t = { ("Talent guide: read by %s, %d talents taken"):format(how, #list) }
  for _, r in ipairs(rows) do t[#t + 1] = (r.head and "== " or "  ") .. r.a:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") .. (r.b and ("  [" .. r.b .. "]") or "") end
  local un = 0; for _, e in ipairs(list) do if not e.parsed then un = un + 1; t[#t + 1] = "  UNPARSED: " .. e.name .. " -> " .. clean(e.desc):sub(1, 140) end end
  t[#t + 1] = ("unparsed %d of %d"):format(un, #list)
  return table.concat(t, "\n")
end
function G.Preview()
  ns.Preview.Show("talentguide", "Talent guide preview", function(p)
    p:Box(0, 0, 330, 74, .09, .09, .12, .96); p:Text(8, 6, "Play style: spiky damage, crits swing fights", 1, .82, 0, 310)
    p:Text(8, 26, "Improved Shadow Bolt increases Shadow damage by 10%", .85, .9, .85, 310); p:Text(8, 46, "Bane reduces cast time of Immolate by 0.5 sec", .85, .9, .85, 310)
  end)
end
ns.Mark("Class/TalentGuide")

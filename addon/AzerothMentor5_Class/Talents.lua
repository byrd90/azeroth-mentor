-- Talents: your build as an ordered list (done / next / later), a goal per class, and an optional switch that spends each new point on the next
-- talent of the build, one at a time, out of combat, checking that the rank really went up. Nothing is learned unless you switch it on.
local ns = AzerothMentor5NS
local T = {}
ns.Talents = T
local S, A, W = ns.Settings, ns.Api, ns.Window
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.talents or {}; AzerothMentor5DB.m.talents = d; d.goal = d.goal or {}; return d end
local function say(t) if ns.Say then ns.Say(t) end end
local function classTok() local _, c = A.Safe(_G.UnitClass, "player"); return type(c) == "string" and c or nil end
local function plevel() return A.Num(A.Safe(_G.UnitLevel, "player")) or 1 end
local function num(v) return type(v) == "number" and not (_G.issecretvalue and _G.issecretvalue(v)) and v or nil end
local STYLE = { "solo", "dungeon", "pvp" }
local STYLE_LABEL = { solo = "Solo", dungeon = "Dungeons", pvp = "PvP" }
function T.Unspent() return tonumber((A.Safe(_G.GetUnspentTalentPoints))) or 0 end
function T.Def() local tok = classTok(); return tok, tok and ns.ClassData and ns.ClassData.classes[tok] end
function T.Goals() local _, d = T.Def(); return d and d.talentGoals or {} end
function T.Goal()
  local tok, d = T.Def(); if not d then return nil end
  local g = db().goal[tok]; local goals = d.talentGoals or {}
  for _, x in ipairs(goals) do if x.key == g then return g end end
  return d.defaultGoal or (goals[1] and goals[1].key)
end
function T.SetGoal(k) local tok = classTok(); if tok then db().goal[tok] = k end end

-- 5.0.333: the talent tree's own arrows, read from the game: pre[name] = { names of the talents that must be taken before it }. nil when the game will not tell.
local preCache, preAt
T.nodeMax, T.nodeIcon = {}, {}
function T.Prereqs()
  local now = (_G.GetTime and _G.GetTime()) or 0
  if preAt and now - preAt < 20 then return preCache end
  preAt, preCache = now, nil
  local CT, CTr = _G.C_ClassTalents, _G.C_Traits
  if not (CT and CTr and CT.GetActiveConfigID and CTr.GetNodeInfo and CTr.GetTreeNodes) then return nil end
  local okc, cid = pcall(CT.GetActiveConfigID); cid = okc and num(cid) or nil
  if not cid then return nil end
  local oki, info = pcall(CTr.GetConfigInfo, cid)
  if not (oki and type(info) == "table" and type(info.treeIDs) == "table") then return nil end
  local nameOf, edges = {}, {}
  for _, tid in ipairs(info.treeIDs) do
    local okn, nodes = pcall(CTr.GetTreeNodes, tid)
    for _, nid in ipairs(okn and type(nodes) == "table" and nodes or {}) do
      local okx, ni = pcall(CTr.GetNodeInfo, cid, nid)
      if okx and type(ni) == "table" and type(ni.entryIDs) == "table" then
        local eid = (ni.activeEntry and num(ni.activeEntry.entryID)) or num(ni.entryIDs[1])
        local oke, ei = pcall(CTr.GetEntryInfo, cid, eid)
        local did = oke and type(ei) == "table" and num(ei.definitionID)
        local okd, di = pcall(CTr.GetDefinitionInfo, did)
        local sid = okd and type(di) == "table" and num(di.spellID)
        local nm = sid and _G.C_Spell and _G.C_Spell.GetSpellName and A.Safe(_G.C_Spell.GetSpellName, sid)
        if type(nm) == "string" then
          nameOf[nid] = nm; T.nodeMax[nm] = num(ni.maxRanks) or T.nodeMax[nm]
          local ico = _G.C_Spell and _G.C_Spell.GetSpellTexture and A.Safe(_G.C_Spell.GetSpellTexture, sid); if ico and not A.IsSecret(ico) then T.nodeIcon[nm] = ico end
          for _, ed in ipairs(type(ni.visibleEdges) == "table" and ni.visibleEdges or {}) do
            local tg = type(ed) == "table" and num(ed.targetNode); if tg then edges[#edges + 1] = { nid, tg } end
          end
        end
      end
    end
  end
  local pre, n = {}, 0
  for _, e in ipairs(edges) do
    local from, to = nameOf[e[1]], nameOf[e[2]]
    if from and to and from ~= to then pre[to] = pre[to] or {}; pre[to][#pre[to] + 1] = from; n = n + 1 end
  end
  if n > 0 then preCache = pre end
  return preCache
end
-- 5.0.710: a build is a path, { talent, up to this rank } in the order to spend (ClassData/ForeverTalents.lua; rows and totals are checked when it is made). The same talent can come twice.
-- A talent never comes before the talent its arrow starts from (the game would refuse it): that one is moved in front, or added when the build forgot it.
local function withPrereqs(path)
  local pre = T.Prereqs(); if not pre then return path end
  local want = {}; for _, e in ipairs(path) do want[e[1]] = e[2] end
  local out, at = {}, {}
  local function put(nm, r, depth)
    if (at[nm] or 0) >= r or depth > 12 then return end
    if not at[nm] then for _, p in ipairs(pre[nm] or {}) do put(p, want[p] or T.nodeMax[p] or 1, depth + 1) end end
    if (at[nm] or 0) < r then at[nm] = r; out[#out + 1] = { nm, r } end
  end
  for _, e in ipairs(path) do put(e[1], e[2], 0) end
  return out
end
function T.Build(goal)
  local _, d = T.Def(); local F = d and d.forever; local B = F and F.builds
  local b = B and B[goal or T.Goal()]; if type(b) == "string" then b = B[b] end
  return b, F
end
-- order[name] = pick number; also returns the icon names and the build name. T.path = the steps behind it (State reads them)
function T.Order()
  T.path = nil
  local b, F = T.Build(); local order, icons, n = {}, {}, 0
  for _, tr in ipairs(F and F.talents or {}) do for _, e in ipairs(tr.t or {}) do if type(e[4]) == "string" and e[4] ~= "" then icons[e[2]] = "Interface\\Icons\\" .. e[4] end end end
  if not b then return order, icons end
  T.path = withPrereqs(b.path)
  for _, e in ipairs(T.path) do if not order[e[1]] then n = n + 1; order[e[1]] = n end end
  return order, icons, b.name
end
-- the ranks you really have, read from the game (old talent API or the modern configuration); nil when it cannot be read
function T.Ranks()
  local r, n = {}, 0
  if _G.GetNumTalentTabs and _G.GetTalentInfo then
    for t = 1, tonumber((A.Safe(_G.GetNumTalentTabs))) or 0 do
      for i = 1, math.min(tonumber((A.Safe(_G.GetNumTalents, t))) or 0, 40) do
        local name, _, _, _, rank = A.Safe(_G.GetTalentInfo, t, i)
        if type(name) == "string" and tonumber(rank) then r[name] = tonumber(rank); n = n + 1 end
      end
    end
  end
  local CT, CTr = _G.C_ClassTalents, _G.C_Traits
  local oldSum = 0; for _, v in pairs(r) do oldSum = oldSum + v end
  T.usedModern, T.modAvail = false, nil
  local oldR, oldN = r, n
  if oldSum == 0 and CT and CTr and CT.GetActiveConfigID then r, n = {}, 0 end      -- 5.0.332: this client's old talent call can answer 0 for everything while the talent window (the modern one) has points in: ask the modern one too
  if n == 0 and CT and CTr and CT.GetActiveConfigID then
    local ok, cid = pcall(CT.GetActiveConfigID); cid = ok and num(cid) or nil
    local oki, info = false, nil
    if cid then oki, info = pcall(CTr.GetConfigInfo, cid) end
    if oki and type(info) == "table" and type(info.treeIDs) == "table" then
      for _, tid in ipairs(info.treeIDs) do
        local okn, nodes = pcall(CTr.GetTreeNodes, tid)
        for _, nid in ipairs(okn and type(nodes) == "table" and nodes or {}) do
          local okx, ni = pcall(CTr.GetNodeInfo, cid, nid)
          if okx and type(ni) == "table" and type(ni.entryIDs) == "table" then
            local eid = (ni.activeEntry and num(ni.activeEntry.entryID)) or num(ni.entryIDs[1])
            local oke, ei = pcall(CTr.GetEntryInfo, cid, eid)
            local did = oke and type(ei) == "table" and num(ei.definitionID)
            local okd, di = pcall(CTr.GetDefinitionInfo, did)
            local sid = okd and type(di) == "table" and num(di.spellID)
            local nm = sid and _G.C_Spell and _G.C_Spell.GetSpellName and A.Safe(_G.C_Spell.GetSpellName, sid)
            if type(nm) == "string" then
              r[nm] = num(ni.currentRank) or 0; n = n + 1
              T.modAvail = T.modAvail or {}; if type(ni.canPurchaseRank) == "boolean" and not A.IsSecret(ni.canPurchaseRank) then T.modAvail[nm] = ni.canPurchaseRank end
            end
          end
        end
      end
    end
  end
  if n > 0 and T.modAvail then local tot = 0; for _, v in pairs(r) do tot = tot + v end; if tot > 0 then T.usedModern = true end end
  if not T.usedModern and oldN > 0 and n == 0 then r, n = oldR, oldN end      -- the modern read found nothing: keep the old answer
  return n > 0 and r or nil
end
-- 5.0.332: which talents the game says can be learned right now (nil when it cannot be read). The old talent API gives "available" as a later value of GetTalentInfo.
function T.Avail()
  if T.usedModern and T.modAvail and next(T.modAvail) then return T.modAvail end
  if not (_G.GetNumTalentTabs and _G.GetTalentInfo) then return nil end
  local av, n = {}, 0
  for t = 1, math.min(tonumber((A.Safe(_G.GetNumTalentTabs))) or 0, 4) do
    for i = 1, math.min(tonumber((A.Safe(_G.GetNumTalents, t))) or 0, 40) do
      local name, _, _, _, _, _, v7, v8 = A.Safe(_G.GetTalentInfo, t, i)
      if type(name) == "string" then
        local v = v8; if type(v) ~= "boolean" or A.IsSecret(v) then v = v7 end
        if type(v) == "boolean" and not A.IsSecret(v) then av[name] = v; n = n + 1 end
      end
    end
  end
  return n > 0 and av or nil
end
-- done / next / later for each name in the order, and how many ranks the build wants of each. With real ranks they decide; without them, points spent (level - 9 - unspent) are walked down the path.
function T.State(order)
  local out, want = {}, {}
  if not (T.path and type(order) == "table") then return out, want end
  for _, e in ipairs(T.path) do want[e[1]] = math.max(want[e[1]] or 0, e[2]) end
  local real = T.Ranks()
  local av = real and T.Avail() or nil      -- a talent the game says is locked right now is not NEXT: the first one you can really take is
  local have, spent = {}, math.max(0, (plevel() - 9) - T.Unspent())
  if real then for nm in pairs(want) do have[nm] = real[nm] or 0 end
  else for _, e in ipairs(T.path) do local r = have[e[1]] or 0; local k = math.min(spent, math.max(0, e[2] - r)); have[e[1]] = r + k; spent = spent - k end end
  for nm, w in pairs(want) do out[nm] = (have[nm] or 0) >= w and "done" or "later" end
  for _, e in ipairs(T.path) do
    local nm = e[1]
    if (have[nm] or 0) < e[2] and not (real and real[nm] == nil) then
      if av and av[nm] == false and T.Unspent() > 0 then out[nm] = "locked" else out[nm] = "next"; break end
    end
  end
  return out, want, real
end
function T.NextPick()
  local order = T.Order(); if next(order) == nil then return nil end
  local st, _, real = T.State(order)
  if not real then return nil end                -- without the real ranks we would only guess
  for nm, s in pairs(st) do if s == "next" then return nm, real[nm] or 0 end end
end

-- ---------- spending a point ----------
local function learnOld(name)
  if not (_G.GetNumTalentTabs and _G.GetTalentInfo and _G.LearnTalent) then return nil end
  for t = 1, tonumber((A.Safe(_G.GetNumTalentTabs))) or 0 do
    for i = 1, math.min(tonumber((A.Safe(_G.GetNumTalents, t))) or 0, 40) do
      if A.Safe(_G.GetTalentInfo, t, i) == name then return pcall(_G.LearnTalent, t, i) end
    end
  end
  return false
end
local function learnModern(name)
  local CT, CTr = _G.C_ClassTalents, _G.C_Traits
  if not (CT and CTr and CT.GetActiveConfigID and CTr.PurchaseRank) then return nil end
  local okc, cid = pcall(CT.GetActiveConfigID); cid = okc and num(cid) or nil
  if not cid then return false end
  local oki, info = pcall(CTr.GetConfigInfo, cid)
  if not (oki and type(info) == "table" and type(info.treeIDs) == "table") then return false end
  for _, tid in ipairs(info.treeIDs) do
    local okn, nodes = pcall(CTr.GetTreeNodes, tid)
    for _, nid in ipairs(okn and type(nodes) == "table" and nodes or {}) do
      local okx, ni = pcall(CTr.GetNodeInfo, cid, nid)
      if okx and type(ni) == "table" and type(ni.entryIDs) == "table" then
        local eid = (ni.activeEntry and num(ni.activeEntry.entryID)) or num(ni.entryIDs[1])
        local oke, ei = pcall(CTr.GetEntryInfo, cid, eid)
        local did = oke and type(ei) == "table" and num(ei.definitionID)
        local okd, di = pcall(CTr.GetDefinitionInfo, did)
        local sid = okd and type(di) == "table" and num(di.spellID)
        local nm = sid and _G.C_Spell and _G.C_Spell.GetSpellName and A.Safe(_G.C_Spell.GetSpellName, sid)
        if nm == name then
          local ok = pcall(CTr.PurchaseRank, cid, nid)
          if ok and CTr.CommitConfig then pcall(CTr.CommitConfig, cid) end
          return ok
        end
      end
    end
  end
  return false
end
local blocked, busy, fails, timer = false, false, 0, false
local function auto() return S.Get("talents", "auto") == true end
function T.Step()
  timer = false
  if blocked or busy or not auto() then return end
  if A.Yes(_G.InCombatLockdown) then return end
  if T.Unspent() <= 0 then return end
  local name, before = T.NextPick()
  if not name then if not T.told then T.told = true; say("Talents: you have a point to spend but there is no next talent in your build. Open Talents and pick a build (or run Talents check).") end return end
  busy = true
  local ok; if T.usedModern then ok = learnModern(name) end
  if ok == nil or (not ok and not T.usedModern) then ok = learnOld(name) end
  if ok == nil then ok = learnModern(name) end
  ns.Sched.After(1.2, function()
    busy = false
    local r = T.Ranks()
    if r and (r[name] or 0) > before then
      fails = 0; say(("Talent learned: %s (rank %d). Following your build; turn this off in Settings > Talents."):format(name, r[name])); T.Later(1.5)
    else
      fails = fails + 1
      if fails >= 2 then blocked = true; say("Mentor could not learn a talent by itself here, so it stopped for this session. Your build list still shows what to take.") else T.Later(3) end
    end
  end)
end
function T.Later(d)
  if timer or blocked or not auto() then return end
  timer = true; ns.Sched.After(d or 2, T.Step)
end
local EV = { "PLAYER_LEVEL_UP", "CHARACTER_POINTS_CHANGED", "PLAYER_TALENT_UPDATE", "PLAYER_REGEN_ENABLED" }
local listening = false
function T.Apply()
  local want = ns.Modules.IsOn("talents") and auto()
  if want and not listening then for _, e in ipairs(EV) do ns.Ev.On(e, "talents", function() T.Later(3) end) end listening = true; blocked = false; fails = 0; T.Later(2)
  elseif not want and listening then for _, e in ipairs(EV) do ns.Ev.Off(e, "talents") end listening = false end
end

-- ---------- the dock card: shows while you have an unspent talent point ----------
-- With a build (the talent guide) it names the next talent to take; without one it only says how many points you can spend.
local lastUn = 0
local function nextTalent()
  local order, icons, bname = T.Order(); if next(order) == nil then return nil end
  local st, max, real = T.State(order)
  for nm, v in pairs(st) do
    if v == "next" then
      local _, d = T.Def(); local note = d and d.forever and d.forever.talentNotes and d.forever.talentNotes[nm]
      return { name = nm, rank = real and real[nm] or nil, max = tonumber(max and max[nm]) or 1, icon = icons and icons[nm], n = order[nm], note = note, build = bname }
    end
  end
end
function T.Card(force)
  if not (ns.Modules.IsOn("talents") and S.Get("talents", "card") ~= false) then ns.Dock.Remove("talents"); return end
  local un = T.Unspent()
  if un <= 0 or plevel() < 10 then lastUn = 0; ns.Dock.Remove("talents"); return end
  local nx = nextTalent()
  local rows = { { type = "points", text = ("%d talent point%s to spend"):format(un, un == 1 and "" or "s"), icon = "Interface\\Icons\\Ability_Marksmanship" } }
  if nx then
    rows[#rows + 1] = { type = "next", text = "|cffffd060Next:|r " .. nx.name .. (nx.rank and (" (" .. nx.rank .. "/" .. nx.max .. ")") or (nx.max > 1 and (" (max " .. nx.max .. ")") or "")), icon = nx.icon }
  end
  local fresh = un > lastUn; lastUn = un
  ns.Dock.Show("talents", { force = force or fresh, title = "Talents", icon = "Interface\\Icons\\Ability_Marksmanship", w = 300, fit = true, rows = rows,
    buttons = { { "Open", function() T.Open() end } },
    tip = nx and "You have a talent point to spend. The next talent of your build is listed. Right-click to snooze." or "You have a talent point to spend. Pick a build in Talents and the card names the next talent. Right-click to snooze.",
    tipFn = function()
      local l = { un .. " unspent talent point" .. (un == 1 and "" or "s") .. "." }
      if nx then
        l[#l + 1] = { text = ("Next in %s: %s%s"):format(nx.build or "your build", nx.name, nx.n and (" (pick " .. nx.n .. ")") or ""), icon = nx.icon }
        if nx.note then l[#l + 1] = nx.note end
      else l[#l + 1] = "No build is chosen for this class, so Mentor only counts the points." end
      l[#l + 1] = "Click Open for the whole list."
      return l
    end,
    lineTypes = { { key = "points", label = "Points to spend" }, { key = "next", label = "Next talent" } } })
end
function T.OnEvent(ev)
  if ev == "PLAYER_LEVEL_UP" or ev == "CHARACTER_POINTS_CHANGED" or ev == "PLAYER_TALENT_UPDATE" then ns.Sched.After(1.5, function() T.Card() end) end
end
-- the core hooks the game's talent-window toggles for this module; the first press loads this folder and starts the marks
function T.OnHook(fn) if ns.TalentMarks then ns.TalentMarks.Start(); ns.TalentMarks.OnHook(fn) end if ns.TalentGuide then ns.TalentGuide.Start(); ns.TalentGuide.OnHook() end end
function T.Guide() ns.Load("class"); ns.TalentGuide.Open() end
function T.GuideReport() ns.Load("class"); return ns.TalentGuide.Report() end
function T.OnLogin() S.OnChange("talents", "talents", T.Apply); T.Apply(); S.OnChange("talents", "talentcard", function() T.Card() end); ns.Sched.After(6, function() T.Card() end) end

-- ---------- the window ----------
local win
local ROWS, RH = 16, 23
local COL = { next = "|cffffd100", later = "|cff8d99b8", done = "|cff73a073", locked = "|cffc27878" }
local rowsData = {}
function T.Locate(name)
  if not (_G.GetNumTalentTabs and _G.GetTalentInfo) then return nil end
  for t = 1, math.min(tonumber((A.Safe(_G.GetNumTalentTabs))) or 0, 4) do
    for i = 1, math.min(tonumber((A.Safe(_G.GetNumTalents, t))) or 0, 40) do
      if A.Safe(_G.GetTalentInfo, t, i) == name then return t, i end
    end
  end
end
function T.Rows()
  local order, icons, bname = T.Order()
  local st, max, real = T.State(order)
  local list = {}
  for nm, i in pairs(order) do list[#list + 1] = { name = nm, n = i, state = st[nm] or "later", max = tonumber(max and max[nm]) or 1, rank = real and real[nm], icon = icons[nm] or T.nodeIcon[nm] } end
  table.sort(list, function(a, b) return a.n < b.n end)
  return list, bname, real ~= nil
end
function T.Paint()
  local f = win; if not (f and f:IsShown()) then return end
  local list, bname, real = T.Rows(); rowsData = list
  local goal = T.Goal()
  for i, b in ipairs(f.goalb) do local g = T.Goals()[i]; if g then b:Show(); b:SetLabel((g.key == goal and "|cffffd100> |r" or "") .. g.label); b.key = g.key; b.gl = g.label; b.gd = g.desc; b:SetSelected(g.key == goal) else b:Hide() end end
  do local x = 0; for _, b in ipairs(f.goalb) do if b:IsShown() then local w = (ns.Window.FitButton and ns.Window.FitButton(b, 64, 18)) or 100; b:ClearAllPoints(); b:SetPoint("TOPLEFT", x, 0); x = x + w + 4 end end end      -- each build tab as wide as its name ("Leveling / Solo (Ret..." was cut)
  do local x = 0      -- 5.0.327: buttons are as wide as their label (no "..."), side by side
    for _, b in ipairs(f.goalb) do
      if b:IsShown() then local tw = (b.text and b.text.GetStringWidth and tonumber(b.text:GetStringWidth())) or 0; if tw <= 0 then tw = #tostring(b.gl or "") * 6.5 end
        local bw = math.max(70, math.ceil(tw) + 22); b:SetWidth(bw); b:ClearAllPoints(); b:SetPoint("TOPLEFT", x, 0); x = x + bw + 4 end
    end
  end
  local first = 1
  for i, e in ipairs(list) do if e.state == "next" then first = math.max(1, i - 3); break end end
  f.off = math.min(f.off or first, math.max(0, #list - ROWS)); if f.fresh then f.off = first - 1; f.fresh = false end
  f.off = math.max(0, math.min(f.off, math.max(0, #list - ROWS)))
  for i = 1, ROWS do
    local r, e = f.rows[i], list[f.off + i]
    if e then
      r.e = e; r:Show(); r.icon:SetTexture(e.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
      r.num:SetText(COL[e.state] .. e.n .. "|r"); r.name:SetText(COL[e.state] .. e.name .. "|r")
      local have = e.rank and (e.rank .. "/" .. e.max) or ("x" .. e.max)
      r.rank:SetText(COL[e.state] .. have .. "|r"); r.st:SetText(e.state == "next" and "|cffffd100NEXT|r" or (e.state == "locked" and "|cffc27878LOCKED|r" or ""))
      local c = e.state == "done" and { .42, .85, .48 } or e.state == "next" and { 1, .82, .25 } or e.state == "locked" and { .85, .45, .45 } or { .5, .58, .8 }
      W.Dress(r, { i = f.off + i, edge = c, glow = e.state == "next" and c or nil }); W.Pips(r, 276, e.rank or (e.state == "done" and e.max or 0), math.min(5, e.max), c); r.icon:SetDesaturated(e.state == "locked" or e.state == "later"); r.icon:SetAlpha((e.state == "locked" or e.state == "later") and .6 or 1)
    else r.e = nil; r:Hide() end
  end
  local un = T.Unspent()
  f.head:SetText(("%s\n|cffb8c0d8%d to spend   |   ranks: %s|r"):format((bname and T.Build() and T.Build().src) and (bname .. "  (from " .. T.Build().src .. ")") or bname or "No build for this class", un, real and "read from the game" or "estimated"))
  do      -- the banner: the build, how far you are in it, and what comes next
    local have, all, nx = 0, 0, nil; for _, e in ipairs(list) do all = all + e.max; have = have + (e.rank or (e.state == "done" and e.max or 0)); if e.state == "next" then nx = e end end
    local _, cl = A.Safe(_G.UnitClass, "player"); local src = bname and T.Build() and T.Build().src
    W.Banner(f, { icon = nx and nx.icon or W.ClassIcon(A.Str(cl)), tint = W.ClassRGB(A.Str(cl)), a = bname and (bname:match("^(%a[%a ]-)%s+%d") or bname) or "No build yet", b = nx and ("Next: " .. nx.name) or src and ("From " .. src) or "", bar = all > 0 and have / all or 0, barl = ("%d of %d points%s"):format(have, all, real and "" or " (estimated)"), barr = bname or "",
      chips = { { "To spend", tostring(un), un > 0 and { 1, .82, .25 } or { .5, .58, .8 }, { "To spend", "Talent points you have not used yet.", src and ("This build is from " .. src .. ".") or nil } } } })
  end
  f.count:SetText(("%d-%d of %d"):format(#list > 0 and f.off + 1 or 0, math.min(#list, f.off + ROWS), #list))
  if f.style then f.style:SetShown(ns.Modules.IsOn("style")); f.style:SetLabel("Style: " .. (STYLE_LABEL[T.StyleNow()] or "Solo") .. (T.StyleNow() == "pvp" and " (soon)" or "")) end
  f.auto:SetSelected(auto()); f.auto:SetLabel(auto() and "Learn for me: ON" or "Learn for me: off")
end
-- 5.0.393 STYLE: Solo, Dungeons and PvP over the class build goals. Solo = the Leveling / Solo build; Dungeons = the group build that fits (damage, then healing, tank ...);
-- PvP has no build data yet, so it is a placeholder that changes nothing.
function T.StyleGoal(style)
  local want = style == "solo" and { "SOLO" } or style == "dungeon" and { "DPS", "HEAL", "TANK", "ARCANE", "SURV" } or nil
  if not want then return nil end
  local have = {}; for _, g in ipairs(T.Goals()) do have[g.key] = true end
  for _, k in ipairs(want) do if have[k] then return k end end
end
function T.StyleNow()      -- follows the build you picked (a goal button changes the style too); PvP stays until you pick another
  local d = db(); if d.style == "pvp" then return "pvp" end
  local g = T.Goal(); if g == "SOLO" then return "solo" end
  return g and "dungeon" or (d.style or "solo")
end
function T.StyleCycle()
  local d = db(); local cur = T.StyleNow(); local n = 1; for i, k in ipairs(STYLE) do if k == cur then n = i end end
  local nx = STYLE[n % #STYLE + 1]; d.style = nx
  local g = T.StyleGoal(nx); if g then T.SetGoal(g); if win then win.fresh = true end end
  T.Paint()
end
function T.Open()
  ns.Load("class")
  if not win then
    local f = W.New({ key = "talents", title = "Talents", w = 470, h = 172 + ROWS * RH + 40 })
    win = f; f.headTop = 24; f.rows, f.goalb, f.fresh = {}, {}, true
    f.head = f.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); f.head:SetPoint("TOPLEFT", 2, -26); f.head:Hide(); f.head:SetWidth(416); f.head:SetJustifyH("LEFT"); f.head:SetWordWrap(true); f.head:SetSpacing(2)
    for i = 1, 4 do
      local b = W.Button(f.body, "", function(s) if s.key then T.SetGoal(s.key); f.fresh = true; T.Paint() end end, 100, 20); b:SetPoint("TOPLEFT", (i - 1) * 104, 0); f.goalb[i] = b
      b:SetScript("OnEnter", function(s)      -- 5.0.328: the tab says how that build plays
        if not (GameTooltip and s.gl) then return end
        GameTooltip:SetOwner(s, "ANCHOR_BOTTOM"); GameTooltip:SetText(s.gl, 1, .82, 0)
        if s.gd then GameTooltip:AddLine("Playstyle: " .. s.gd, .9, .9, .95, true) end
        GameTooltip:AddLine("Click to follow this build. The list below is the order to spend your points, top to bottom.", .6, .6, .7, true); GameTooltip:Show()
      end)
      b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    end
    for i = 1, ROWS do
      local r = CreateFrame("Button", nil, f.body); r:SetHeight(RH); r:SetPoint("TOPLEFT", 0, -126 - (i - 1) * RH); r:SetPoint("RIGHT", f.body, "RIGHT", -2, 0)
      r.bg = W.fill(r, "BACKGROUND", { 1, 1, 1 }, 0); r.bg:SetAllPoints()
      r.num = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.num:SetPoint("LEFT", 6, 0); r.num:SetWidth(26); r.num:SetJustifyH("RIGHT")
      r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(18, 18); r.icon:SetPoint("LEFT", 36, 0)
      r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.name:SetPoint("LEFT", 60, 0); r.name:SetWidth(210); r.name:SetJustifyH("LEFT"); r.name:SetWordWrap(false)
      r.rank = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.rank:SetPoint("LEFT", 334, 0); r.rank:SetWidth(36)
      r.st = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.st:SetPoint("RIGHT", -6, 0)
      r:SetScript("OnEnter", function(s)
        local e = s.e; if not (GameTooltip and e) then return end
        local sr, sw = tonumber(s:GetRight()) or 0, tonumber(_G.UIParent and _G.UIParent:GetWidth()) or 0
        GameTooltip:SetOwner(s, (sw > 0 and sr > sw * .55) and "ANCHOR_LEFT" or "ANCHOR_RIGHT"); local lt, li = T.Locate(e.name)
        if not (lt and GameTooltip.SetTalent and pcall(GameTooltip.SetTalent, GameTooltip, lt, li)) then GameTooltip:SetText(e.name, 1, .82, 0) end      -- the game's own text first: what the talent does, per rank
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(("Pick %d of your build. Max rank %d."):format(e.n, e.max), .8, .8, .85, true)
        GameTooltip:AddLine(e.state == "locked" and "Locked: the game will not let you take it yet (it needs earlier talents first), so the next one you can take is marked NEXT." or e.state == "next" and ((T.Unspent() > 0 and "NEXT: click to learn it now.") or "NEXT: your next talent point goes here.") or (e.state == "done" and "Done: all ranks taken." or "Later: it waits for the talents above it (each row of the tree needs 5 points in it first)."), e.state == "next" and 1 or .7, e.state == "next" and .82 or .7, e.state == "next" and 0 or .75, true)
        GameTooltip:AddLine(e.rank and ("You have " .. e.rank .. " of " .. e.max .. " ranks.") or "Ranks are estimated from your level, not read from the game.", .6, .6, .7, true)
        local _, d = T.Def(); local note = d and d.forever and d.forever.talentNotes and d.forever.talentNotes[e.name]; if note then GameTooltip:AddLine(note, .6, .9, .6, true) end
        GameTooltip:Show()
      end)
      r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
      r:SetScript("OnClick", function(s)      -- 5.0.331: click the NEXT talent and it is learned now (a hardware click; out of combat, with a point to spend)
        local e = s.e; if not (e and e.state == "next") then return end
        if A.Yes(_G.InCombatLockdown) then say("Talents: not in combat."); return end
        if T.Unspent() <= 0 then say("Talents: no talent point to spend."); return end
        local ok; if T.usedModern then ok = learnModern(e.name) end
        if ok == nil or (not ok and not T.usedModern) then ok = learnOld(e.name) end
        if ok == nil then ok = learnModern(e.name) end
        if not ok then say("Talents: could not learn " .. e.name .. " (the game refused it).") end
        ns.Sched.After(.6, function() T.Paint() end)
      end)
      f.rows[i] = r
    end
    f.count = f.body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); f.count:SetPoint("BOTTOMLEFT", 2, 8)
    f.auto = W.Button(f.body, "Learn for me: off", function() S.Set("talents", "auto", not auto()); T.Apply(); T.Paint() end, 150, 22); f.auto:SetPoint("BOTTOMRIGHT", 0, 2)
    W.Tip(f.auto, "Learn my talents", "On: each new talent point goes to the NEXT talent of this build, one at a time, out of combat. Off: nothing is learned for you.", "ANCHOR_TOP")
    f.style = W.Button(f.body, "Style", function() T.StyleCycle() end, 110, 22); f.style:SetPoint("BOTTOMRIGHT", -154, 2)
    W.Tip(f.style, "Style", "Solo, Dungeons or PvP: picks the build that fits how you play. Solo is the leveling build, Dungeons the group build for your class. PvP has no build data yet (coming soon).", "ANCHOR_TOP")
    f:EnableMouseWheel(true); f:SetScript("OnMouseWheel", function(_, d) f.off = math.max(0, (f.off or 0) - d * 3); T.Paint() end)
  end
  win:Show(); T.Paint()
end
function T.Preview()
  ns.Preview.Show("talents", "Talents preview", function(p)
    p:Box(0, 0, 300, 74, .09, .09, .12, .96); p:Text(8, 6, "12  Improved Corruption   5/5", .45, .62, .45, 280); p:Text(8, 26, "13  Nightfall   0/2    NEXT", 1, .82, 0, 280); p:Text(8, 46, "14  Grim Reach   x2", .55, .6, .72, 280)
  end)
end
function T.Status()
  local tok, d = T.Def(); local order = T.Order(); local n = 0; for _ in pairs(order) do n = n + 1 end
  local nm = T.NextPick()
  if ns.TalentMarks and ns.TalentMarks.Start then pcall(ns.TalentMarks.Start); pcall(ns.TalentMarks.Refresh) end   -- the check paints now, so what it reports is what happened
  local mk = ns.TalentMarks and ns.TalentMarks.Status and ("\n" .. ns.TalentMarks.Status()) or ""
  return ("talents: class %s, class data %s, goal %s, build picks %d, unspent %d, next %s, ranks %s, learn-for-me %s%s"):format(tostring(tok), d and "loaded" or "missing", tostring(T.Goal()), n, T.Unspent(), tostring(nm), T.Ranks() and "read" or "not readable", auto() and "on" or "off", blocked and " (stopped this session)" or "") .. mk
end
S.Define("talents", {
  { key = "guide", default = true, kind = "check", label = "Guide", tip = "Talent guide beside the talent window. Opens a short summary next to the game's talent window: one line per talent you took (for example Shadow Mastery increases Shadow damage by 10%), what your build is good for and the play style it makes.", tab = "Game window" },
  { key = "card", default = true, kind = "check", label = "Talent point card", tip = "A card in the dock while you have an unspent talent point. With a build chosen in Talents it names the next talent to take; otherwise it only shows how many points you have.", tab = "Card" },
  { key = "marks", default = true, kind = "check", label = "Marks", tip = "Marks on the game's talent window. A coloured border and a number on each talent of your build in the game's own talent window, and a gold TAKE on the one to take now. Drawn in Mentor's own frames over the game's buttons; it never touches them.", tab = "Game window", preview = true },
  { key = "dim", default = true, kind = "check", label = "Dim others", tip = "Dim talents that are not in the build. A dark veil over the talents your build does not use, so the picks stand out.", tab = "Game window", preview = true },
  { key = "auto", default = false, kind = "check", label = "Auto-learn", tip = "Learn my talents by itself. When you have an unspent talent point and are out of combat, Mentor learns the NEXT talent of your build, one at a time, and checks the rank went up. It never resets or refunds a talent. Off: nothing is learned for you." },
})
ns.Mark("Class/Talents")
AzerothMentor5NS.disk = "5.0.844"      -- the version of these files (Core/Lazy.lua: Disk)

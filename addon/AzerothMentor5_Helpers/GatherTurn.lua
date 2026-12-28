-- Gather turn: in a group, when someone loots a herb or an ore (read from the loot lines in chat), a card says who gathered last and whose turn is next, so nodes are shared in a rotation.
-- Who counts for a profession: Mentor users whose hello says they have it, plus anyone you saw gather that kind of item. Reads the loot chat only while you are in a group.
local ns = AzerothMentor5NS
local G = {}
ns.GatherTurn = G
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("gatherturn", k) end
local KINDS = {   -- item class 7 (trade goods): sub class 9 herb, 7 metal and stone
  herb = { prof = "Herbalism", sub = 9, label = "Herbs", icon = "Interface\\Icons\\Trade_Herbalism" },
  ore = { prof = "Mining", sub = 7, label = "Ore", icon = "Interface\\Icons\\Trade_Mining" },
}
local ORDER = { "herb", "ore" }
local turn = {}      -- kind -> { last = name, at = time, item = name, seen = { name = true } }
local pats
local function short(n) if type(n) ~= "string" or A.IsSecret(n) then return nil end return (n:gsub("[%-%s].*$", "")) end
local function me() return short(A.Safe(_G.UnitName, "player")) end
local function inGroup() return A.Yes(_G.IsInGroup) end
local function pat(fmt)   -- a game loot format ("%s receives loot: %s.") as a Lua pattern with captures
  if type(fmt) ~= "string" then return nil end
  local p = fmt:gsub("([%^%$%(%)%.%[%]%*%+%-%?])", "%%%1"):gsub("%%s", "(.+)"):gsub("%%d", "(%%d+)")
  return "^" .. p .. "$"
end
local function patterns()
  if pats then return pats end
  pats = {}
  for _, k in ipairs({ "LOOT_ITEM", "LOOT_ITEM_MULTIPLE" }) do local p = pat(_G[k]); if p then pats[#pats + 1] = { p = p, self = false } end end
  for _, k in ipairs({ "LOOT_ITEM_SELF", "LOOT_ITEM_SELF_MULTIPLE" }) do local p = pat(_G[k]); if p then pats[#pats + 1] = { p = p, self = true } end end
  return pats
end
local function kindOf(link)
  local f = (_G.C_Item and _G.C_Item.GetItemInfoInstant) or ns.Api.Old.GetItemInfoInstant
  if not f then return nil end
  local ok, _, _, _, _, _, cls, sub = pcall(f, link)
  if not ok or cls ~= 7 then return nil end
  for k, v in pairs(KINDS) do if v.sub == sub then return k end end
end
local function hasProf(name, prof)
  if name == me() then local s = ns.Party and ns.Party.MyProfs and ns.Party.MyProfs() or ""; return s:find(prof .. ":", 1, true) ~= nil end
  local pf = ns.Party and ns.Party.PeerProfs and ns.Party.PeerProfs(name)
  if pf then for nm in pairs(pf) do if nm:lower() == prof:lower() then return true end end end
  return false
end
-- 5.0.526: who is in the rotation for a kind: the people in your group right now. Your own setting (Gatherers window: yes / no) decides; else a Mentor user whose hello says they have the profession, else anyone you saw gather it.
local function ov() local d = _G.AzerothMentor5DB; if not d then return {} end d.m = d.m or {}; d.m.gatherwho = d.m.gatherwho or {}; return d.m.gatherwho end
local function members()
  local out, have = {}, {}
  local m = me(); if m then out[1] = m; have[m] = true end
  local units = ns.Party and ns.Party.Units and ns.Party.Units() or {}
  for _, u in ipairs(units) do
    if A.Yes(_G.UnitExists, u) then local nm = short(A.Safe(_G.UnitName, u)); if nm and not have[nm] then have[nm] = true; out[#out + 1] = nm end end
  end
  return out
end
local function autoIn(name, kind) local t = turn[kind]; return hasProf(name, KINDS[kind].prof) or (t and t.seen and t.seen[name]) or false end
local function isIn(name, kind) local o = ov()[name]; if o and o[kind] ~= nil then return o[kind] end return autoIn(name, kind) end
function G.Candidates(kind)
  local out = {}
  for _, nm in ipairs(members()) do if isIn(nm, kind) then out[#out + 1] = nm end end
  table.sort(out); return out
end
local function nextOf(kind)
  local t = turn[kind]; if not t then return nil end
  local c = G.Candidates(kind); if #c == 0 then return nil end
  if #c == 1 and c[1] == t.last then return nil, 1 end
  local at = 0; for i, nm in ipairs(c) do if nm == t.last then at = i; break end end
  return c[(at % #c) + 1], #c
end
local function ago(t) local s = math.max(0, A.Now() - (t or 0)); if s < 60 then return "just now" end return math.floor(s / 60) .. " min ago" end
function G.Card(force)
  local rows = {}
  for _, kind in ipairs(ORDER) do
    local t = turn[kind]
    if t and get(kind) ~= false then
      local k = KINDS[kind]
      rows[#rows + 1] = { type = "last", icon = k.icon, text = ("|cffffd060%s|r  last: |cffffffff%s|r %s"):format(k.label, t.last, "|cff9a9a9a(" .. ago(t.at) .. ")|r") }
      local nx, n = nextOf(kind)
      if not nx then rows[#rows + 1] = { type = "next", text = "|cff9a9a9aNobody else known yet|r" } end
      if nx then
        local mine = nx == me()
        rows[#rows + 1] = { type = "next", text = mine and "|cff55ff55Your turn next|r" or ("Next: |cffffffff" .. nx .. "|r" .. (n and n > 1 and ("  |cff9a9a9a(" .. n .. " in the rotation)|r") or "")) }
      end
    end
  end
  if #rows == 0 then ns.Dock.Hide("gatherturn"); return end
  ns.Dock.Show("gatherturn", { force = force, title = "Gather turn", icon = "Interface\\Icons\\Trade_Herbalism", w = 260, fit = true, rows = rows,
    tip = "Who gathered the last herb or ore in your group, and whose turn is next. Taken from the loot lines in chat. Mentor users count when their hello says they have the profession, others once you have seen them gather. Right-click to snooze.",
    lineTypes = { { key = "last", label = "Last gatherer" }, { key = "next", label = "Next in turn" } } })
end
-- 5.0.526: the Gatherers window: for each person in the group, Herbs and Ore are auto (what Mentor can tell), yes or no
local win, rowsW
local function cycle(name, kind) local o = ov(); o[name] = o[name] or {}; local v = o[name][kind]; if v == nil then v = true elseif v == true then v = false else v = nil end o[name][kind] = v; if next(o[name]) == nil then o[name] = nil end end
local function stateText(name, kind)
  local o = ov()[name]; local v = o and o[kind]; local k = KINDS[kind]
  if v == true then return "|cff55ff55" .. k.label .. " yes|r" elseif v == false then return "|cffff7766" .. k.label .. " no|r" end
  return "|cff9a9a9a" .. k.label .. " auto " .. (autoIn(name, kind) and "yes" or "no") .. "|r"
end
local function paintWho()
  if not win then return end
  local mem = members(); local y = 4
  for i = 1, #rowsW do
    local r = rowsW[i]; local nm = mem[i]
    if nm then
      r.name:SetText(nm); r.name:ClearAllPoints(); r.name:SetPoint("TOPLEFT", win.body, "TOPLEFT", 6, -(y + 4)); r.name:Show()
      r.nm = nm
      for _, kind in ipairs(ORDER) do local b = r[kind]; b:SetText(stateText(nm, kind)); b:ClearAllPoints(); b:SetPoint("TOPLEFT", win.body, "TOPLEFT", kind == "herb" and 100 or 196, -y); b:Show() end
      y = y + 24
    else r.name:Hide(); r.herb:Hide(); r.ore:Hide() end
  end
  if #mem <= 1 then win.empty:Show() else win.empty:Hide() end
  win.fullH = math.max(y, 24) + 40; win:Apply()
end
function G.Who()
  local W = ns.Window
  if not win then
    local f = W.New({ key = "gatherwho", title = "Gatherers", w = 300, h = 140 })
    f.empty = f.body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); f.empty:SetPoint("TOPLEFT", 6, -8); f.empty:SetText("Join a group to set who gathers what.")
    rowsW = {}
    for i = 1, 15 do
      local r = {}
      r.name = f.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.name:SetWidth(90); r.name:SetJustifyH("LEFT"); r.name:SetWordWrap(false)
      for _, kind in ipairs(ORDER) do
        local b = W.Button(f.body, "", function() if r.nm then cycle(r.nm, kind); paintWho(); if turn.herb or turn.ore then G.Card(false) end end end, 92, 20)
        W.Tip(b, KINDS[kind].label, "Click to cycle: auto (what Mentor can tell: Mentor users with the profession, or anyone seen gathering it), yes (always in the rotation), no (never).", "ANCHOR_TOP")
        r[kind] = b
      end
      rowsW[i] = r
    end
    win = f
  end
  win:Show(); paintWho()
end
local function onLoot(_, text)
  if not inGroup() or type(text) ~= "string" or A.IsSecret(text) then return end
  local who, link
  for _, e in ipairs(patterns()) do
    local a, b = text:match(e.p)
    if a then if e.self then who, link = me(), a else who, link = short(a), b end break end
  end
  if not who or type(link) ~= "string" then return end
  link = link:match("|H(item:[^|]+)|h") or link
  local kind = kindOf(link); if not kind or get(kind) == false then return end
  local t = turn[kind] or { seen = {} }; turn[kind] = t
  t.last, t.at, t.item, t.seen[who] = who, A.Now(), text:match("%[(.-)%]"), true
  -- 5.0.628: remembered between sessions, so a node's tooltip can say "seen mining" for someone who does not run Mentor
  do local D = _G.AzerothMentor5DB; if D then D.m = D.m or {}; local gs = D.m.gatherSeen or {}; D.m.gatherSeen = gs; local p = KINDS[kind].prof; gs[p] = gs[p] or {}; gs[p][who] = _G.time and _G.time() or 0
    -- 5.0.673: nobody's skill can be read, but whoever took Iron Ore has at least 125: the highest seen is kept, for the node tooltips
    local need = ns.SmallHelp and rawget(ns.SmallHelp, "ItemNeed") and ns.SmallHelp.ItemNeed(link:match("item:(%d+)"))
    if need then local gl = D.m.gatherLvl or {}; D.m.gatherLvl = gl; gl[p] = gl[p] or {}; if need > (gl[p][who] or 0) then gl[p][who] = need end end end end
  if ns.Modules.IsOn("gatherturn") and get("card") ~= false then G.Card(false) end
end
local function onRoster() if not inGroup() then turn = {}; ns.Dock.Hide("gatherturn"); ns.Ev.Off("CHAT_MSG_LOOT", "gatherturn") elseif ns.Modules.IsOn("gatherturn") then ns.Ev.On("CHAT_MSG_LOOT", "gatherturn", onLoot) end end
function G.Apply()
  if ns.Modules.IsOn("gatherturn") then ns.Ev.On("GROUP_ROSTER_UPDATE", "gatherturn", onRoster); onRoster()
  else ns.Ev.Off("GROUP_ROSTER_UPDATE", "gatherturn"); ns.Ev.Off("CHAT_MSG_LOOT", "gatherturn"); turn = {}; ns.Dock.Hide("gatherturn") end
end
function G.OnLogin() S.OnChange("gatherturn", "gatherturn", G.Apply); G.Apply() end
function G.Sample()
  turn.herb = { last = "Mira", at = A.Now() - 70, item = "Peacebloom", seen = { Mira = true, Dax = true } }
  turn.ore = { last = me() or "You", at = A.Now() - 20, item = "Copper Ore", seen = { Mira = true } }
  G.Card(true)
end
function G.Report()
  local L = { ("Gather turn check: module %s, in group %s, card %s, herbs %s, ore %s"):format(tostring(ns.Modules.IsOn("gatherturn")), tostring(inGroup()), tostring(get("card") ~= false), tostring(get("herb") ~= false), tostring(get("ore") ~= false)) }
  L[#L + 1] = "Loot patterns read: " .. #patterns()
  for _, kind in ipairs(ORDER) do
    local t = turn[kind]; local c = G.Candidates(kind)
    L[#L + 1] = ("%s: last %s, next %s, in the rotation: %s"):format(KINDS[kind].label, t and t.last or "none yet", tostring(nextOf(kind)), #c > 0 and table.concat(c, ", ") or "nobody known")
  end
  return table.concat(L, "\n")
end
function G.Preview()
  ns.Preview.Show("gatherturn", "Gather turn preview", function(p)
    p:Box(0, 0, 260, 70, .05, .06, .08, .9); p:Text(8, 8, "Herbs  last: Mira (1 min ago)", 1, .82, .38, 244); p:Text(8, 28, "Next: Dax  (3 in the rotation)", 1, 1, 1, 244); p:Text(8, 48, "Ore  last: you", 1, .82, .38, 244)
  end)
end
S.Define("gatherturn", {
  { key = "card", default = true, kind = "check", label = "Gather turn card", tip = "In a group: when someone loots a herb or ore, a card shows who gathered last and whose turn is next in the rotation.", tab = "Card", preview = true },
  { key = "herb", default = true, kind = "check", label = "Herbs", tip = "Follow herb gathering (Herbalism).", tab = "Card", preview = true },
  { key = "ore", default = true, kind = "check", label = "Ore", tip = "Follow ore gathering (Mining).", tab = "Card", preview = true },
})
ns.Mark("Helpers/GatherTurn")

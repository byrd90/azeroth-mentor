-- Track materials (ported from the 4.6 Track): mark an item (Linen Cloth, Coarse Thread...) and Mentor then
--   * writes the mobs it dropped from on that mob's tooltip,
--   * learns the drop chance from YOUR own loots (drops / looted corpses), so the percent is real data and grows as you play,
--   * where you have no loots yet, uses the drops Mentor ships (DropSeed.lua). No percent is guessed.
-- Items are tracked by name. Stored in AzerothMentor5DB.m.track. The mouse-over and loot listeners do nothing while no item is tracked.
local ns = AzerothMentor5NS
local T = {}
ns.Track = T
local S, A, W = ns.Settings, ns.Api, ns.Window
local function get(k) return S.Get("track", k) end
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.track or {}; AzerothMentor5DB.m.track = d; d.items = d.items or {}; d.rates = d.rates or {}; return d end
local function str(v) return type(v) == "string" and v ~= "" and not A.IsSecret(v) end

function T.Is(name) return str(name) and db().items[name] == true end
function T.Any() return next(db().items) ~= nil end
function T.List() local out = {}; for n in pairs(db().items) do out[#out + 1] = n end; table.sort(out); return out end

local names = {}   -- npcID -> name, learned from what you target or mouse over
local function npcOf(guid)
  if not str(guid) then return nil end
  local kind, _, _, _, _, id = strsplit("-", guid)
  if kind == "Creature" or kind == "Vehicle" then return tonumber(id) end
end
local function remember(unit)
  local id = npcOf(A.Safe(_G.UnitGUID, unit))
  if id then local n = A.Str(A.Safe(_G.UnitName, unit)); if n then names[id] = n end end
  return id
end

-- ---------- learn from loot ----------
local seen, nseen = {}, 0
local function onLoot()
  if not T.Any() or get("learn") == false then return end
  local d = db()
  local num = A.Num(A.Safe(_G.GetNumLootItems)) or 0
  local byGuid = {}   -- guid -> { name -> qty }
  for slot = 1, math.min(num, 40) do
    local link = A.Safe(_G.GetLootSlotLink, slot)
    local nm = str(link) and link:match("%[(.-)%]")
    local srcs = { A.Safe(_G.GetLootSourceInfo, slot) }
    if #srcs == 0 then srcs = { A.Safe(_G.UnitGUID, "target"), 1 } end
    for i = 1, math.min(#srcs, 12), 2 do
      local g, q = srcs[i], tonumber(srcs[i + 1]) or 1
      if str(g) and npcOf(g) then
        local t = byGuid[g]; if not t then t = {}; byGuid[g] = t end
        if nm and d.items[nm] then t[nm] = (t[nm] or 0) + q end
      end
    end
  end
  for g, got in pairs(byGuid) do
    if not seen[g] then
      seen[g] = true; nseen = nseen + 1; if nseen > 400 then seen, nseen = {}, 0 end
      local id = npcOf(g)
      if A.Safe(_G.UnitGUID, "target") == g then remember("target") end
      for item in pairs(d.items) do
        local r = d.rates[item]; if not r then r = {}; d.rates[item] = r end
        local e = r[id]; if not e then e = { n = names[id] or ("npc " .. id), k = 0, d = 0, q = 0 }; r[id] = e end
        if names[id] then e.n = names[id] end
        e.k = e.k + 1
        if got[item] then e.d = e.d + 1; e.q = e.q + got[item] end
      end
    end
  end
end

-- what a mob drops: your own loots first; where you have none, what Mentor ships
local function rate(item, id)
  local own = db().rates[item] and db().rates[item][id]
  if own and (own.d > 0 or own.k >= 5) then return own end
  local s = ns.DropSeed and ns.DropSeed[item] and ns.DropSeed[item][id]
  if s then return { d = s[1], k = s[2], n = s[3] } end
  return own
end
local function pct(e) return math.floor(e.d / math.max(1, e.k) * 100 + .5) end
-- best sources known for one item: { { name, pct, drops, loots }, ... }
function T.Sources(item)
  local out, seenId = {}, {}
  for id, e in pairs(db().rates[item] or {}) do seenId[id] = true; if e.d > 0 then out[#out + 1] = { e.n, pct(e), e.d, e.k } end end
  for id, s in pairs(ns.DropSeed and ns.DropSeed[item] or {}) do if not seenId[id] and s[1] > 0 then out[#out + 1] = { s[3], math.floor(s[1] / math.max(1, s[2]) * 100 + .5), s[1], s[2] } end end
  table.sort(out, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[4] > b[4] end)
  return out
end

-- ---------- tooltip on mobs ----------
local function tipLines(unit)
  local out = {}
  if not T.Any() then return out end
  if not A.Yes(_G.UnitCanAttack, "player", unit) or A.Yes(_G.UnitIsPlayer, unit) or A.Yes(_G.UnitIsFriend, "player", unit) then return out end   -- never friendly NPCs, vendors, guards or players
  local id = remember(unit); if not id then return out end
  for _, item in ipairs(T.List()) do
    local e = rate(item, id)
    if e and e.d > 0 then out[#out + 1] = { ("Mentor: drops %s %d%% (%d/%d)"):format(item, pct(e), e.d, e.k), .4, 1, .5 } end   -- only confirmed sources show
  end
  return out
end
ns.Tips.Add("unit", "track", function(tt, _, out)
  if get("tip") == false or not ns.Modules.IsOn("track") then return end
  for _, l in ipairs(tipLines("mouseover")) do ns.Tips.Line(out, l[1], nil, l[2], l[3], l[4]) end
end)

-- ---------- listening: only while something is tracked ----------
local listening
local function listen()
  if listening or not T.Any() then return end
  listening = true
  ns.Ev.On("LOOT_OPENED", "track", function() if ns.Modules.IsOn("track") then pcall(onLoot) end end)
  ns.Ev.On("PLAYER_TARGET_CHANGED", "track", function() if T.Any() then remember("target") end end)
  ns.Ev.On("UPDATE_MOUSEOVER_UNIT", "track", function() if T.Any() then remember("mouseover") end end)
end

-- ---------- the window ----------
local win
function T.Paint()
  local f = win; if not f then return end
  local list = T.List()
  f.rows = f.rows or {}
  local y = 0
  for i, item in ipairs(list) do
    local r = f.rows[i]
    if not r then
      r = CreateFrame("Frame", nil, f.body); r:SetHeight(34); r:EnableMouse(true)
      r.bg = W.fill(r, "BACKGROUND", "btn"); r.bg:SetAllPoints()
      r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(24, 24); r.icon:SetPoint("LEFT", 7, 0); r.icon:SetTexCoord(.08, .92, .08, .92)
      r.name = W.text(r, "GameFontHighlight", "text"); r.name:SetPoint("TOPLEFT", 38, -4); r.name:SetWidth(250); r.name:SetJustifyH("LEFT"); r.name:SetWordWrap(false)
      r.src = W.text(r, "GameFontHighlightSmall", "dim"); r.src:SetPoint("BOTTOMLEFT", 38, 4); r.src:SetWidth(250); r.src:SetJustifyH("LEFT"); r.src:SetWordWrap(false)
      r.x = W.Button(r, "Stop", function(s) T.Set(s:GetParent().item, false) end, 44, 20); r.x:SetPoint("RIGHT", -4, 0)
      r:SetScript("OnEnter", function(s) if GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); GameTooltip:SetText(s.item or "", 1, 1, 1)
        local src = T.Sources(s.item); if #src == 0 then GameTooltip:AddLine("No mob is known to drop this yet. Loot some and Mentor learns it.", .8, .8, .8, true) end
        for j = 1, math.min(#src, 8) do GameTooltip:AddLine(("%s: %d%% (%d of %d loots)"):format(src[j][1], src[j][2], src[j][3], src[j][4]), .4, 1, .5) end GameTooltip:Show() end end)
      r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
      f.rows[i] = r
    end
    r.item = item
    local _, _, q, _, _, _, _, _, _, tex = A.Safe(ns.Api.Old.GetItemInfo, item)
    local col = q and _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[q]
    r.bg:SetAlpha(.4); W.Dress(r, { i = i, edge = col and { col.r, col.g, col.b } or { .6, .62, .7 }, glow = col and { col.r * .6, col.g * .6, col.b * .6 } or nil })
    r.icon:SetTexture(tex or 134400); r.name:SetText((col and col.hex or "") .. item .. (col and "|r" or ""))
    local src = T.Sources(item); local parts = {}
    for j = 1, math.min(#src, 3) do parts[#parts + 1] = ("%s %d%%"):format(src[j][1], src[j][2]) end
    r.src:SetText(#parts > 0 and table.concat(parts, ", ") or "No known source yet")
    r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -y); r:SetPoint("TOPRIGHT", 0, -y); r:Show(); y = y + 36
  end
  for i = #list + 1, #f.rows do f.rows[i]:Hide() end
  f.none:SetText(#list == 0 and "Nothing tracked. Pick up an item from your bags and click Track the item on my cursor." or "")
  f.fullH = 40 + math.max(y, 34) + 30; f:Apply()
end
function T.Open()
  if not ns.Modules.IsOn("track") then return end
  if not win then
    win = W.New({ key = "track", title = "Tracked materials", w = 380, h = 200 })
    win.none = W.text(win.body, "GameFontHighlightSmall", "dim"); win.none:SetPoint("TOPLEFT", 4, -2); win.none:SetWidth(340); win.none:SetJustifyH("LEFT")
    win.add = W.Button(win.body, "Track the item on my cursor", function() if not T.AddCursorItem() then if ns.Say then ns.Say("Pick an item up from your bags first, then click this.") end end end, 190, 22)
    win.add:SetPoint("BOTTOMLEFT", 0, 0)
  end
  win:Show(); win:Raise(); T.Paint()
end
function T.Set(name, on)
  if not str(name) then return end
  db().items[name] = on and true or nil
  if on then listen() end
  T.Paint()
end
function T.AddCursorItem()
  local kind, id = A.Safe(_G.GetCursorInfo)
  if kind == "item" and type(id) == "number" then
    local nm = A.Safe(ns.Api.Old.GetItemInfo, id); if not str(nm) then nm = A.ItemInfo("item:" .. id) and A.ItemInfo("item:" .. id).name end
    if str(nm) then A.Safe(_G.ClearCursor); T.Set(nm, true); return true end
  end
  return false
end
function T.Report()
  local L = { "Track materials | module " .. ns.Modules.StatusText("track") .. " | tracked: " .. #T.List() .. " | listening: " .. tostring(listening == true) }
  for _, item in ipairs(T.List()) do
    local src = T.Sources(item); local own = 0; for _ in pairs(db().rates[item] or {}) do own = own + 1 end
    L[#L + 1] = ("  %s: %d known source(s), %d mob(s) from your own loots"):format(item, #src, own)
    for j = 1, math.min(#src, 4) do L[#L + 1] = ("      %s %d%% (%d/%d)"):format(src[j][1], src[j][2], src[j][3], src[j][4]) end
  end
  return table.concat(L, "\n")
end
function T.Preview()
  ns.Preview.Show("track", "Track materials preview", function(p)
    p:Box(0, 0, 300, 60, .09, .09, .12, .96); p:Text(8, 8, "Mentor: drops Linen Cloth 33% (3/9)", .4, 1, .5, 280); p:Text(8, 28, "Defias Smuggler", 1, 1, 1)
  end)
end
S.Define("track", {
  { key = "tip", default = true, kind = "check", label = "Drop lines", tip = "Drop lines on mob tooltips. On a monster that has dropped a tracked item: 'Mentor: drops Linen Cloth 33% (3/9)'. Only confirmed sources show.", tab = "Tracking", preview = true },
  { key = "learn", default = true, kind = "check", label = "Learn drops", tip = "Learn drop chances from my loots. Each time you loot a corpse, Mentor counts whether a tracked item dropped. Your own numbers beat the shipped list.", tab = "Tracking" },
})
ns.Ev.Login("track", function() listen() end)
ns.Mark("Extras/Track")

-- DropUp (ported from the 4.6 UpgradeSrc): "Drops that would upgrade you". Takes the boss loot lists of the dungeons you can reach now, runs each piece through the same
-- gear comparison as the item tooltips, keeps the best one per slot (an empty slot first, then the biggest gain) and says which boss in which dungeon drops it.
-- A boss list is not a drop promise. Nothing runs until you open the window; item data is asked for a few dozen at a time and remembered.
local ns = AzerothMentor5NS
local function P46() local p, o = AzerothMentor5DB.parked46 or {}, _G.MentorNextDB; return setmetatable({}, { __index = function(_, k) if p[k] ~= nil then return p[k] end if type(o) == "table" then return o[k] end end }) end   -- 4.6 data: the parked copy, else the 4.6 file itself (the park has a size cap)
local U = {}
ns.DropUp = U
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("dropup", k) end

local cache = {}
function U.Reset() cache = {} end
local function player() local P = ns.State and ns.State.Player and ns.State.Player() or {}; return tonumber(P.level) or 1, tostring(P.classKey or P.class) end

-- every boss item for dungeons you can reach now: { [itemID] = { dungeon, boss, lo, hi } }
local function pool(level)
  ns.Load("dj")
  local DJ = ns.Data and ns.Data.DJ
  if type(DJ) ~= "table" then return {} end
  local out, ahead = {}, get("ahead") or 3
  for _, d in pairs(DJ) do
    if type(d) == "table" and type(d.boss) == "table" and (tonumber(d.lo) or 99) <= level + ahead and (tonumber(d.hi) or 0) >= level - 8 then
      for _, b in ipairs(d.boss) do
        local loot = b[3]
        if type(loot) == "table" then
          for i = 1, #loot, 2 do
            local id = tonumber(loot[i])
            if id and not out[id] then out[id] = { dungeon = d.name, boss = b[1], lo = d.lo, hi = d.hi } end
          end
        end
      end
    end
  end
  return out
end

local function rank(x) return (x.kind == "empty" and 1000 or 0) + (tonumber(x.pct) or 0) end
-- best per slot: list, number of items still being read
function U.Find(budget)
  local G = ns.Gear; if not (G and G.Compare) then return {}, 0 end
  local level, class = player()
  local key = level .. ":" .. class .. ":" .. tostring(get("ahead"))
  if cache.key ~= key then cache = { key = key, pool = pool(level), res = {} } end
  budget = budget or 60
  local pend = 0
  for id, src in pairs(cache.pool) do
    if cache.res[id] == nil then
      if budget > 0 then
        budget = budget - 1
        local ok, c = pcall(G.Compare, "item:" .. id)
        if ok and type(c) == "table" then
          if c.kind == "pending" then pend = pend + 1
          elseif c.kind == "empty" or c.kind == "upgrade" then
            cache.res[id] = { id = id, slot = c.slot, kind = c.kind, pct = c.pct, src = src, vs = c.vsLink }
          else cache.res[id] = false end
        else cache.res[id] = false end
      else pend = pend + 1 end
    end
  end
  local best = {}
  for id, r in pairs(cache.res) do
    if r then local k = tostring(r.slot or id); local cur = best[k]; if not cur or rank(r) > rank(cur) then best[k] = r end end
  end
  local list = {}
  for _, r in pairs(best) do list[#list + 1] = r end
  table.sort(list, function(a, b) local ra, rb = rank(a), rank(b); if ra ~= rb then return ra > rb end return a.id < b.id end)
  return list, pend
end

local win, tries = nil, 0
local function nameOf(link)
  local it = A.ItemInfo(link)
  if it and it.name then
    local c = _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[it.quality or 1]
    return (c and c.hex or "") .. it.name .. (c and "|r" or ""), it.icon
  end
  return "item " .. tostring(link), nil
end
function U.Paint()
  local f = win; if not f then return end
  local list, pend = U.Find(60)
  local max = get("rows") or 10
  f.rows = f.rows or {}
  local shown = 0
  for i, r in ipairs(list) do
    if i > max then break end
    shown = i
    local row = f.rows[i]
    if not row then
      row = ns.Window.fill(f.body, "BACKGROUND", "btn"); local h = CreateFrame("Frame", nil, f.body); h:EnableMouse(true)
      row.hit = h; row.icon = h:CreateTexture(nil, "ARTWORK"); row.icon:SetSize(30, 30); row.icon:SetPoint("LEFT", 3, 0)
      row.t = ns.Window.text(h, "GameFontHighlightSmall", "text"); row.t:SetJustifyH("LEFT"); row.t:SetWordWrap(false); row.t:SetPoint("TOPLEFT", h, "TOPLEFT", 32, -4); row.t:SetPoint("TOPRIGHT", h, "TOPRIGHT", -84, -4)
      row.s = ns.Window.text(h, "GameFontDisableSmall", "dim"); row.s:SetJustifyH("LEFT"); row.s:SetWordWrap(false); row.s:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT", 32, 4); row.s:SetPoint("BOTTOMRIGHT", h, "BOTTOMRIGHT", -84, 4)
      row.g = ns.Window.text(h, "GameFontHighlightSmall", "text"); row.g:SetJustifyH("RIGHT"); row.g:SetPoint("RIGHT", -6, 0); row.g:SetWidth(70)
      h:SetScript("OnEnter", function(s) if GameTooltip and s.link then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); pcall(GameTooltip.SetHyperlink, GameTooltip, s.link)
        GameTooltip:AddLine(" "); GameTooltip:AddLine(s.where or "", .8, .85, 1, true); GameTooltip:AddLine("A boss list is not a drop promise.", .6, .6, .6, true); GameTooltip:Show() end end)
      h:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
      f.rows[i] = row
    end
    local nm, ic = nameOf("item:" .. r.id)
    local tex = ic or (A.ItemFast("item:" .. r.id) and select(5, A.ItemFast("item:" .. r.id))) or 134400
    row:ClearAllPoints(); row:SetPoint("TOPLEFT", 0, -(i - 1) * 42); row:SetPoint("TOPRIGHT", 0, -(i - 1) * 42); row:SetHeight(40)
    row.hit:ClearAllPoints(); row.hit:SetPoint("TOPLEFT", f.body, "TOPLEFT", 0, -(i - 1) * 42); row.hit:SetPoint("TOPRIGHT", f.body, "TOPRIGHT", 0, -(i - 1) * 42); row.hit:SetHeight(40)
    row.icon:SetTexture(tex); row.t:SetText(nm)
    local s = r.src or {}
    row.s:SetText((s.boss or "A boss") .. ", " .. (s.dungeon or "a dungeon") .. (s.lo and (" (" .. s.lo .. "-" .. (s.hi or s.lo) .. ")") or ""))
    row.g:SetText(r.kind == "empty" and "|cff80e680Fills a slot|r" or ("|cff80e680+" .. math.floor((tonumber(r.pct) or 0) + .5) .. "%|r"))
    row.hit.link = "item:" .. r.id; row.hit.where = (s.boss or "A boss") .. " in " .. (s.dungeon or "a dungeon") .. (r.kind == "empty" and ". It fills a slot that is empty now." or (". It beats what you wear by about " .. math.floor((tonumber(r.pct) or 0) + .5) .. "%."))
    row:Show(); row.hit:Show()
  end
  for i = shown + 1, #f.rows do f.rows[i]:Hide(); f.rows[i].hit:Hide() end
  local lv = player()
  f.none:SetText(#list == 0 and (pend > 0 and ("Reading " .. pend .. " items...") or ("No dungeon boss Mentor knows of drops something for you that beats what you wear (dungeons up to " .. (get("ahead") or 3) .. " levels ahead).")) or (pend > 0 and ("Reading " .. pend .. " more items...") or ""))
  f.fullH = math.max(80, 44 + shown * 42 + ((#list == 0 or pend > 0) and 18 or 0)); f:Apply()
  if pend > 0 and tries < 8 and f:IsShown() then tries = tries + 1; ns.Sched.After(1.5, function() if win and win:IsShown() then U.Paint() end end) end
end
-- once: the "levels ahead" you chose in 4.6 (the settings migration parks dropAhead)
function U.Import()
  local m = AzerothMentor5DB.m
  if m.dropupImported then return end
  m.dropupImported = true
  local P = P46()
  local n = tonumber(P.dropAhead)
  if n then S.Set("dropup", "ahead", math.max(0, math.min(10, math.floor(n + .5)))) end
end
function U.Open()
  pcall(U.Import)
  if not ns.Modules.IsOn("dropup") then return end
  if not win then
    win = ns.Window.New({ key = "dropup", title = "Drops that would upgrade you", w = 430, h = 200 })
    win.none = ns.Window.text(win.body, "GameFontHighlightSmall", "dim"); win.none:SetPoint("BOTTOMLEFT", 0, 0); win.none:SetWidth(410)
    win:HookScript("OnShow", function() tries = 0; U.Paint() end)
  end
  tries = 0; win:Show(); win:Raise(); U.Paint()
end
function U.Report()
  local level, class = player()
  local list, pend = U.Find(60)
  local L = { "Drops that would upgrade you | level " .. level .. " | class " .. class .. " | module " .. ns.Modules.StatusText("dropup"),
    "dungeon items in range: " .. (function() local n = 0; for _ in pairs(cache.pool or {}) do n = n + 1 end return n end)() .. " | still reading: " .. pend .. " | upgrades found: " .. #list }
  for i, r in ipairs(list) do if i <= 12 then L[#L + 1] = ("  slot %s %s +%s%%  item %d  %s, %s"):format(tostring(r.slot), r.kind, tostring(math.floor((tonumber(r.pct) or 0) + .5)), r.id, tostring(r.src and r.src.boss), tostring(r.src and r.src.dungeon)) end end
  return table.concat(L, "\n")
end
function U.Preview()
  ns.Preview.Show("dropup", "Drops that would upgrade you preview", function(p)
    p:Box(0, 0, 320, 70, .09, .09, .12, .96); p:Icon(6, 6, 24, "Interface\\Icons\\INV_Boots_05"); p:Text(36, 6, "Naga Boots", .5, 1, .5); p:Text(36, 24, "Lady Sarevess, Blackfathom Deeps (24-32)", .7, .7, .75, 270); p:Text(250, 6, "+18%", .5, .9, .5)
    p:Icon(6, 40, 24, "Interface\\Icons\\INV_Misc_Gem_01"); p:Text(36, 44, "Spiked Shell Band", .5, .6, 1); p:Text(250, 44, "Fills a slot", .5, .9, .5)
  end)
end
S.Define("dropup", {
  { key = "ahead", default = 3, kind = "slider", min = 0, max = 10, step = 1, label = "Levels ahead", tip = "Dungeons this many levels ahead. Drops from dungeons that start up to this many levels above you are listed too.", tab = "List" },
  { key = "rows", default = 10, kind = "slider", min = 3, max = 20, step = 1, label = "Slots listed", tip = "The most slots the window shows.", tab = "List" },
})
S.OnChange("dropup", "dropup", function() U.Reset(); if win and win:IsShown() then U.Paint() end end)
ns.Ev.On("PLAYER_LEVEL_UP", "dropup", function() U.Reset() end)
ns.Mark("Extras/DropUp")
AzerothMentor5NS.disk = "5.0.812"      -- the version of these files (Core/Lazy.lua: Disk)

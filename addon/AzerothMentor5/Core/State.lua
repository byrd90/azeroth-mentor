-- Core/State: what the game currently says about the player, read ON DEMAND and cached until an event marks it dirty.
-- Events only set a flag (no scanning in handlers), so a burst of BAG_UPDATE_DELAYED costs one flag write, and the bags are counted once when asked.
--   ns.State.Bags() -> used, total, free      ns.State.Player() -> { name, class, level, zone }
local _, ns = ...
local St = {}
ns.State = St
St.scans = 0                    -- how many real bag scans happened (the Debug tool shows it)

local dirty = { bags = true, player = true, items = true }
local bags, player = { 0, 0, 0 }, {}

local function slots(bag)
  local C = _G.C_Container
  local n = (C and C.GetContainerNumSlots and C.GetContainerNumSlots(bag)) or (_G.GetContainerNumSlots and GetContainerNumSlots(bag)) or 0
  local f = (C and C.GetContainerNumFreeSlots and C.GetContainerNumFreeSlots(bag)) or (_G.GetContainerNumFreeSlots and GetContainerNumFreeSlots(bag)) or 0
  if type(f) == "table" then f = f[1] end
  if f and bag > 0 and C and C.GetContainerNumFreeSlots then local _, kind = C.GetContainerNumFreeSlots(bag); if (tonumber(kind) or 0) ~= 0 then return 0, 0 end end      -- a quiver, soul or herb bag is no room for loot
  return tonumber(n) or 0, tonumber(f) or 0
end

function St.Bags()
  if dirty.bags then
    local total, free = 0, 0
    for bag = 0, ns.Api.TOPBAG do local n, f = slots(bag); total = total + n; free = free + f end
    bags[1], bags[2], bags[3] = total - free, total, free
    dirty.bags = false; St.scans = St.scans + 1
  end
  return bags[1], bags[2], bags[3]
end

function St.Player()
  if dirty.player then
    local name = _G.UnitName and UnitName("player")
    local class = _G.UnitClass and select(1, UnitClass("player"))
    player.name, player.class = type(name) == "string" and name or "adventurer", type(class) == "string" and class or ""
    local key = _G.UnitClass and select(2, UnitClass("player")); player.classKey = type(key) == "string" and key or ""
    player.level = tonumber(_G.UnitLevel and UnitLevel("player")) or 0
    local z = _G.GetZoneText and GetZoneText(); player.zone = type(z) == "string" and z or ""
    dirty.player = false
  end
  return player
end

-- ---------- bag items, spells, professions, pet: read on demand, cached until an event marks them dirty ----------
local items, count = {}, {}
function St.Items()
  if dirty.items ~= false then
    for i = #items, 1, -1 do items[i] = nil end
    for k in pairs(count) do count[k] = nil end
    ns.Api.EachBagSlot(function(bag, slot, info)
      items[#items + 1] = { bag = bag, slot = slot, id = info.id, link = info.link, count = info.count or 1, quality = info.quality, icon = info.icon, noValue = info.noValue }
      if info.id then count[info.id] = (count[info.id] or 0) + (info.count or 1) end
    end)
    dirty.items = false; St.scans = St.scans + 1
  end
  return items
end
function St.Has(id) St.Items(); return count[tonumber(id) or 0] or 0 end

local known = {}
function St.Knows(spell) local v = known[spell]; if v == nil then v = ns.Api.SpellKnown(spell); known[spell] = v end return v end
function St.Spells() return known end

local profs
function St.Professions()
  if not profs or not next(profs) then   -- an empty answer (skills not loaded yet) is asked again
    profs = {}
    local n = tonumber(_G.GetNumSkillLines and ns.Api.Safe(GetNumSkillLines)) or 0
    for i = 1, n do
      local name, header, _, rank, _, _, max = ns.Api.Safe(GetSkillLineInfo, i)
      if type(name) == "string" and not header then profs[name] = { rank = tonumber(rank) or 0, max = tonumber(max) or 0 } end
    end
    if not next(profs) and _G.GetProfessions and _G.GetProfessionInfo then      -- clients without skill lines: the profession list
      for _, idx in pairs({ ns.Api.Safe(_G.GetProfessions) }) do
        local name, _, rank, max = ns.Api.Safe(_G.GetProfessionInfo, idx)
        if type(name) == "string" then profs[name] = { rank = tonumber(rank) or 0, max = tonumber(max) or 0 } end
      end
    end
  end
  return profs
end

local pet
function St.Pet()
  if not pet then
    local has = _G.UnitExists and UnitExists("pet") and true or false
    pet = { has = has, name = has and ns.Api.Str((ns.Api.Safe(UnitName, "pet"))) or nil, family = has and ns.Api.Str((ns.Api.Safe(UnitCreatureFamily, "pet"))) or nil }
  end
  return pet
end

-- listeners: St.OnChange("bags" | "spells" | "professions" | "pet" | "player", owner, fn). Only called when something that cares exists; a burst is one call.
local listeners = {}
function St.OnChange(kind, owner, fn)      -- 5.0.759: one listener per owner and kind; the same owner again replaces its listener, it no longer piles up
  local L = listeners[kind] or {}; listeners[kind] = L
  for i = 1, #L do if L[i].owner == owner then L[i] = { owner = owner, fn = fn }; return end end
  L[#L + 1] = { owner = owner, fn = fn }
end
local function fire(kind)
  local l = listeners[kind]; if not l then return end
  ns.Ev.Coalesce("state_" .. kind, 0.3, function() for _, x in ipairs(l) do local ok, e = pcall(x.fn); if not ok then ns.Err("state " .. kind .. " " .. tostring(x.owner), e) end end end)
end

-- one registration each; the handler only sets a flag and nudges the Home page if it is open
local function nudge() if ns.Loaded and ns.Loaded.ui and ns.Shell.win and ns.Shell.win:IsShown() and ns.Shell.Page() == "home" then ns.Shell.Layout() end end
ns.Ev.On("BAG_UPDATE_DELAYED", "state", function() dirty.bags = true; dirty.items = true; nudge(); fire("bags") end)
ns.Ev.On("PLAYER_LEVEL_UP", "state", function() dirty.player = true; known = {}; nudge(); fire("player") end)
ns.Ev.On("SPELLS_CHANGED", "state", function() known = {}; fire("spells") end)
ns.Ev.On("SKILL_LINES_CHANGED", "state", function() profs = nil; fire("professions") end)
ns.Ev.On("UNIT_PET", "state", function(_, u) if u == "player" then pet = nil; fire("pet") end end)
ns.Ev.On("ZONE_CHANGED_NEW_AREA", "state", function() dirty.player = true; nudge() end)

-- 5.0.850: your characters were remembered by their first name only. The full names are known from elsewhere: put them in once, and for the one you are on every time
ns.Ev.Login("fullnames", function()
  local d = AzerothMentor5DB; if type(d) ~= "table" or type(d.alts) ~= "table" then return end
  local want, led = type(d.wantNames) == "table" and d.wantNames or {}, d.m and d.m.ledger2 and d.m.ledger2.chars or {}
  local me = ns.Api.Str(ns.Api.Safe(_G.UnitGUID, "player"))
  for g, r in pairs(d.alts) do
    if type(r) == "table" and type(r.name) == "string" then
      local f = g == me and ns.Api.FullName("player") or want[g] or type(led[g]) == "table" and led[g].name or nil
      if type(f) == "string" and f ~= r.name and f:sub(1, #r.name + 1) == r.name .. " " then r.name = f end
    end
  end
end)

ns.Mark("Core/State")

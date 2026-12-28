-- Contents: what is inside the things you open (trunks, crates, clams, lockboxes). Mentor learns it: when you right-click an item and a loot window opens, it
-- remembers what came out, and the item's tooltip then lists what it has held (most often first). Nothing is guessed; it only lists what you have really seen.
local ns = AzerothMentor5NS
local A = ns.Api
local K = {}
ns.Contents = K
-- items other characters reported (seen in chat), so the tooltip is useful before you open your first one
local SEED = { [21113] = { "Bolt of Woolen Cloth", "Medium Leather", "Coins" } }
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.openContents or {}; AzerothMentor5DB.m.openContents = d; return d end
local function idOf(link) return tonumber(tostring(link or ""):match("item:(%d+)")) end
local pending
local function note(id)
  if not id then return end
  pending = { id = id, t = (_G.GetTime and _G.GetTime()) or 0 }
end
local function usedFn(bag, slot)
  local C = _G.C_Container; local f = C and C.GetContainerItemID or _G.GetContainerItemID
  local id = f and A.Safe(f, bag, slot); note(tonumber(id))
end
local hooked
local function hook()
  if hooked then return end; hooked = true
  if _G.C_Container and _G.C_Container.UseContainerItem then pcall(_G.hooksecurefunc, _G.C_Container, "UseContainerItem", usedFn)
  elseif _G.UseContainerItem then pcall(_G.hooksecurefunc, "UseContainerItem", usedFn) end
end
local function lootOpened()
  local p = pending; pending = nil
  if not p or ((_G.GetTime and _G.GetTime()) or 0) - p.t > 2 then return end
  local n = tonumber(A.Safe(_G.GetNumLootItems)) or 0
  if n == 0 then return end
  local d = db(); local e = d[p.id] or { opens = 0, got = {} }; d[p.id] = e
  e.opens = e.opens + 1
  for i = 1, n do
    local typ = _G.GetLootSlotType and A.Safe(_G.GetLootSlotType, i)
    if typ == 2 then e.got.coin = (e.got.coin or 0) + 1   -- money
    else
      local link = _G.GetLootSlotLink and A.Safe(_G.GetLootSlotLink, i)
      local iid = idOf(link)
      if iid then
        local nm = A.Safe(ns.Api.Old.GetItemInfo, iid) or tostring(link):match("%[(.-)%]")
        local g = e.got[iid] or { n = 0, name = nm }; e.got[iid] = g; g.n = g.n + 1; if nm then g.name = nm end
      end
    end
  end
end
-- is this item one you open? (its own tooltip says so)
local function openable(tt)
  local word = _G.ITEM_OPENABLE or "<Right Click to Open>"
  local name = tt.GetName and tt:GetName(); if not name then return false end
  for i = 2, tonumber(A.Safe(tt.NumLines, tt)) or 0 do
    local fs = _G[name .. "TextLeft" .. i]; local s = fs and fs.GetText and fs:GetText()
    if type(s) == "string" and s:find(word, 1, true) then return true end
  end
  return false
end
ns.Tips.Add("item", "contents", function(tt, data, out)
  local id = idOf(data and data.link); if not id then return end
  local e = db()[id]
  if not e and not SEED[id] then return end
  if tt and not openable(tt) then return end
  local lines = {}
  if e then
    local list = {}
    for k, g in pairs(e.got) do if k == "coin" then list[#list + 1] = { name = "Coins", n = g } else list[#list + 1] = { name = g.name or ("item " .. k), n = g.n } end end
    table.sort(list, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.name < b.name end)
    for i = 1, math.min(8, #list) do lines[#lines + 1] = ("%s (%d)"):format(list[i].name, list[i].n) end
    if #lines > 0 then
      ns.Tips.Line(out, ("Opened %d time%s, held:"):format(e.opens, e.opens == 1 and "" or "s"), nil, .6, .8, 1)
      for _, s in ipairs(lines) do ns.Tips.Line(out, "  " .. s, nil, .85, .85, .9) end
      return
    end
  end
  if SEED[id] then ns.Tips.Line(out, "Seen inside: " .. table.concat(SEED[id], ", "), nil, .6, .8, 1) end
end, 60)
hook()
ns.Ev.On("LOOT_OPENED", "itemcontents", lootOpened)
ns.Mark("Items/Contents")

-- Rare card: when you target a rare (or rare elite) monster, a small dock card says what it can drop that matters (legendary, epic, rare, mount, pet, recipe)
-- and marks the pieces that would upgrade what you wear. It reads the same drop data as the nameplate drop icons. Only listens to target changes while it is switched on, never in a fight.
local ns = AzerothMentor5NS
local R = {}
ns.RareCard = R
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("rarecard", k) end
local COL = { legend = "|cffff8000", epic = "|cffa335ee", rare = "|cff0070dd", mount = "|cffffd100", pet = "|cff40e0d0", recipe = "|cffc8a050" }
local WORD = { legend = "Legendary", epic = "Epic", rare = "Rare", mount = "Mount", pet = "Pet", recipe = "Recipe" }
local ORDER = { "legend", "mount", "pet", "epic", "recipe", "rare" }
local function idOf(guid) guid = A.Str(guid); return tonumber(tostring(guid or ""):match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)")) end
function R.Rows(id, name)
  if not ns.UnitTip and ns.Load then pcall(ns.Load, "helpers") end
  local U = ns.UnitTip; if not (U and U.Notable) then return nil end
  local k = U.Notable(id)
  local rows = {}
  for _, kind in ipairs(ORDER) do
    local e = k and k[kind]
    if e then
      local up
      if get("upgrade") and ns.Gear and ns.Gear.Compare and (kind == "legend" or kind == "epic" or kind == "rare") then
        local ok, c = pcall(ns.Gear.Compare, "item:" .. e.id); if ok and type(c) == "table" and (c.kind == "upgrade" or c.kind == "empty") and not c.close then up = c end
      end
      local ico = e.icon and ("|T" .. e.icon .. ":14|t ") or ""
      rows[#rows + 1] = { type = "line", text = ico .. (COL[kind] or "") .. (e.name or WORD[kind]) .. "|r  |cff9aa0aa" .. WORD[kind] .. (e.pc and ("  " .. math.floor(e.pc + .5) .. "%") or "") .. "|r" .. (up and "  |cff60d060upgrade" .. (up.pct and (" +" .. math.floor(up.pct + .5) .. "%") or "") .. "|r" or "") }
    end
  end
  if #rows == 0 then rows[1] = { type = "line", text = "|cff9aa0aaNothing special seen from this one yet. Loot it and Mentor learns.|r" } end
  return rows
end
function R.Check()
  if not get("on") or A.InCombat() then ns.Dock.Hide("rarecard"); return end
  if not A.Yes(_G.UnitExists, "target") or not A.Yes(_G.UnitCanAttack, "player", "target") or A.Yes(_G.UnitIsDead, "target") or A.Yes(_G.UnitIsPlayer, "target") then ns.Dock.Hide("rarecard"); return end
  local cl = A.Safe(_G.UnitClassification, "target")
  if cl ~= "rare" and cl ~= "rareelite" then ns.Dock.Hide("rarecard"); return end
  local id = idOf(A.Safe(_G.UnitGUID, "target")); if not id then return end
  local name = A.Str(A.Safe(_G.UnitName, "target")) or "Rare"
  local rows = R.Rows(id, name); if not rows then return end
  ns.Dock.Show("rarecard", { stack = true, title = name, icon = "Interface\\Icons\\INV_Misc_Head_Dragon_01", w = 300, rows = rows, tip = "A rare monster: what it can drop that matters, and what would upgrade you. Right-click to snooze." })
end
local listening
function R.Listen()
  if listening then return end listening = true
  ns.Ev.On("PLAYER_TARGET_CHANGED", "rarecard", function() R.Check() end)
end
function R.OnLogin() if get("on") then R.Listen() end end
function R.Report()
  local id = idOf(A.Safe(_G.UnitGUID, "target"))
  if not id then return "Target a rare monster first." end
  local rows = R.Rows(id, "") or {}
  local out = { "Rare card for creature " .. id .. ", class " .. tostring(A.Safe(_G.UnitClassification, "target")) }
  for _, r in ipairs(rows) do out[#out + 1] = (r.text or ""):gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") end
  return table.concat(out, "\n")
end
function R.Preview()
  ns.Preview.Show("rarecard", "Rare card preview", function(p)
    p:Box(0, 0, 300, 64, .09, .09, .12, .96)
    p:Text(8, 6, "Gruff Swiftbite", 1, .82, 0, 280)
    p:Text(8, 24, "Swiftbite Fang  Epic  12%  upgrade +8%", .64, .21, .93, 284)
    p:Text(8, 42, "Recipe: Wolf Leather  Recipe  5%", .78, .63, .31, 284)
  end)
end
S.Define("rarecard", {
  { key = "on", default = true, kind = "check", label = "Rare card", tip = "A small card when you target a rare monster: what it can drop that matters. Never in a fight.", preview = true },
  { key = "upgrade", default = true, kind = "check", label = "Mark upgrades", tip = "Say which drops would be better than what you wear now.", preview = true },
})
S.OnChange("rarecard", "rarecard", function() if get("on") then R.Listen() end R.Check() end)
ns.Mark("Extras/RareCard")

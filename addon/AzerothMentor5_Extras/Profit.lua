-- Craft profit: for every recipe Mentor has read from your profession windows (Craftable now keeps them), what the thing it makes sells for against what its materials cost.
-- Prices: the vendor for materials a vendor sells, the Auction House (Auctionator, TSM or Mentor's own scan) for the rest, the vendor price for what it makes when nobody lists it.
-- Nothing runs in the background: the list is worked out when the page opens.
local ns = AzerothMentor5NS
local PF = {}
ns.Profit = PF
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("profit", k) end
local function money(c) return A.Money(c, "colour") end
local SKILL = { [0] = "|cffff8040orange|r", [1] = "|cffffff00yellow|r", [2] = "|cff40c040green|r", [3] = "|cff909090grey|r" }
local MIN = { any = -1e12, s10 = 1000, g1 = 10000, g5 = 50000 }

local function ahPrice(id)
  if not get("ah") then return nil end
  local v
  if ns.Prices and ns.Prices.Own then v = tonumber((ns.Prices.Own(id))) end
  if not v and _G.Auctionator and _G.Auctionator.API and _G.Auctionator.API.v1 then local ok, r = pcall(_G.Auctionator.API.v1.GetAuctionPriceByItemID, "AzerothMentor5", id); if ok then v = tonumber(r) end end
  if not v and _G.TSM_API and _G.TSM_API.GetCustomPriceValue then local ok, r = pcall(_G.TSM_API.GetCustomPriceValue, "DBMarket", "i:" .. id); if ok then v = tonumber(r) end end
  return v and v > 0 and math.floor(v) or nil
end
-- what one material costs: a vendor that sells it, else the Auction House
local function matCost(id, name)
  local P = ns.Professions
  local v = P and P.VendorCost and P.VendorCost(id, name); if tonumber(v) and v > 0 then return v, "vendor" end
  local a = ahPrice(id); if a then return a, "AH" end
  return nil
end
-- what one finished item is worth: the Auction House price less its 5% cut, or the vendor price, whichever is more
local function outValue(id)
  local info = A.ItemInfo(id)
  local sell = info and info.sell or 0
  local a = ahPrice(id)
  if a and a * .95 > sell then return math.floor(a * .95), "AH", info end
  if sell > 0 then return sell, "vendor", info end
  return nil, nil, info
end

-- every recipe with a known profit: { prof, name, it, icon, value, src, cost, profit, skill, mats = { {name, n, unit, src} } }, best first; also how many had no price
function PF.List()
  local out, unpriced, read = {}, 0, 0
  local cheap = {}
  local store = AzerothMentor5DB and AzerothMentor5DB.m and AzerothMentor5DB.m.crafts or {}
  local have = ns.State and ns.State.Professions and ns.State.Professions() or {}
  for prof, data in pairs(store) do
    local mine = next(have) == nil; for n in pairs(have) do if n:lower() == tostring(prof):lower() then mine = true end end
    if mine and type(data) == "table" and type(data.list) == "table" then
      for _, r in ipairs(data.list) do
        if r.it then
          read = read + 1
          local value, vsrc, info = outValue(r.it)
          local cost, mats, ok = 0, {}, true
          for _, rg in ipairs(r.reagents or {}) do
            local mi = A.ItemInfo(rg[1]); local nm = mi and mi.name or ("item " .. rg[1])
            local u, src = matCost(rg[1], nm)
            if not u then ok = false; break end
            cost = cost + u * rg[2]; mats[#mats + 1] = { name = nm, n = rg[2], unit = u, src = src }
          end
          if ok and #mats > 0 and r.skill and r.skill <= 2 then
            local ch = ({ [0] = 1, .75, .25 })[r.skill]
            local net = cost - (value or 0)
            cheap[#cheap + 1] = { prof = prof, name = r.name, it = r.it, icon = info and info.icon, quality = info and info.quality or 1, skill = r.skill, cost = cost, net = net, per = math.max(net, 0) / ch, chance = ch, mats = mats }
          end
          if value and ok and #mats > 0 then
            out[#out + 1] = { prof = prof, name = r.name, it = r.it, icon = info and info.icon, quality = info and info.quality or 1, value = value, src = vsrc, cost = cost, profit = value - cost, skill = r.skill, mats = mats }
          else unpriced = unpriced + 1 end
        end
      end
    end
  end
  table.sort(out, function(a, b) if a.profit ~= b.profit then return a.profit > b.profit end return a.name < b.name end)
  table.sort(cheap, function(a, b) if a.skill ~= b.skill and (a.skill == 0) ~= (b.skill == 0) then return a.skill == 0 end if a.per ~= b.per then return a.per < b.per end return a.name < b.name end)
  return out, unpriced, read, cheap
end

local QCOL = { [0] = "|cff9d9d9d", [1] = "|cffffffff", [2] = "|cff1eff00", [3] = "|cff0070dd", [4] = "|cffa335ee", [5] = "|cffff8000" }
function PF.Rows()
  local list, unpriced, read, cheap = PF.List()
  local rows = {}
  if read == 0 then
    rows[1] = { a = "Open each of your profession windows once and Mentor reads the recipes.", dim = true, tip = { "Craft profit", "The game only shows recipes while a profession window is open. Mentor remembers them (the same ones Craftable now uses)." } }
    return rows
  end
  local min = MIN[get("min")] or MIN.any
  local shown = 0
  rows[#rows + 1] = { head = true, a = "Best profit per craft" }
  for _, e in ipairs(list) do
    if e.profit > 0 and e.profit >= min and shown < 10 then
      shown = shown + 1
      local good = e.profit > 0
      local tip = { e.name, ("Sells for about %s (%s). Materials cost %s."):format(money(e.value), e.src == "AH" and "Auction House, less its 5% cut" or "vendor", money(e.cost)) }
      for _, m in ipairs(e.mats) do tip[#tip + 1] = ("%d x %s  %s each (%s)"):format(m.n, m.name, money(m.unit), m.src) end
      if e.skill and get("skill") and e.skill <= 2 then tip[#tip + 1] = "It also raises your " .. e.prof .. " skill (" .. (SKILL[e.skill] or "") .. ")." end
      rows[#rows + 1] = { icon = e.icon, a = (QCOL[e.quality] or "") .. e.name .. "|r", b = "|cff60d060+" .. money(e.profit) .. "|r  |cffa8adb8sells " .. money(e.value) .. "|r",
        tag = (e.skill and get("skill") and e.skill <= 1) and "skill-up" or nil, tagc = { .6, .8, 1 }, link = "item:" .. e.it, tip = tip }
    end
  end
  if shown == 0 then rows[#rows + 1] = { a = "Nothing beats your minimum profit yet. Scan the Auction House for better prices.", dim = true, tip = { "Craft profit", "Lower the minimum on the Settings button, or scan the Auction House so more prices are known." } } end
  if get("cheap") and #cheap > 0 then
    rows[#rows + 1] = { head = true, a = "Cheapest skill-up" }
    for i = 1, math.min(6, #cheap) do
      local e = cheap[i]
      local tip = { e.name, ("One craft costs about %s in materials%s. It raises your %s skill %d%% of the time (%s)."):format(money(e.cost), e.net < e.cost and (", " .. money(math.max(e.net, 0)) .. " after selling what it makes") or "", e.prof, e.chance * 100, SKILL[e.skill] or "") }
      for _, m in ipairs(e.mats) do tip[#tip + 1] = ("%d x %s  %s each (%s)"):format(m.n, m.name, money(m.unit), m.src) end
      rows[#rows + 1] = { icon = e.icon, a = (QCOL[e.quality] or "") .. e.name .. "|r", b = "|cffa8adb8" .. e.prof .. ", " .. money(e.per) .. " a point|r", tag = SKILL[e.skill] and (e.skill == 0 and "orange" or "yellow") or nil, tagc = e.skill == 0 and { 1, .5, .25 } or { 1, 1, 0 }, link = "item:" .. e.it, tip = tip }
    end
  end
  rows[#rows + 1] = { head = true, a = ("%d recipes priced, %d without a price"):format(#list, unpriced) }
  return rows
end
ns.PageRows = ns.PageRows or {}
ns.PageRows.profit = PF.Rows
function PF.Report()
  local out = {}
  for _, r in ipairs(PF.Rows()) do out[#out + 1] = (r.a or "") .. "  " .. (r.b or "") end
  return table.concat(out, "\n")
end
function PF.Preview()
  ns.Preview.Show("profit", "Craft profit preview", function(p)
    p:Box(0, 0, 380, 64, .09, .09, .12, .96)
    p:Text(8, 6, "Bolt of Woolen Cloth", 1, 1, 1, 170); p:Text(190, 6, "+ 1g 20s   sells 2g 5s, mats 85s", .4, .9, .4, 186)
    p:Text(8, 24, "Heavy Linen Bandage", 1, 1, 1, 170); p:Text(190, 24, "+ 35s   sells 1g, mats 65s", .4, .9, .4, 186)
    p:Text(8, 42, "Simple Dress", 1, 1, 1, 170); p:Text(190, 42, "- 12s   sells 40s, mats 52s", 1, .45, .4, 186)
  end)
end
function PF.Open() ns.Shell.OpenModule("profit") end

S.Define("profit", {
  { key = "ah", default = true, kind = "check", label = "AH prices", tip = "Auction House prices. Use Auctionator, TSM or Mentor's own Auction House scan for prices a vendor does not set. Off: vendor prices only.", preview = true },
  { key = "min", default = "any", kind = "choice", label = "Smallest profit", tip = "Smallest profit listed. Hide crafts that earn less than this.", choices = { { "any", "Any" }, { "s10", "10s" }, { "g1", "1g" }, { "g5", "5g" } }, preview = true },
  { key = "cheap", default = true, kind = "check", label = "Cheapest skill-up", tip = "A short list of the recipes that raise your skill for the least gold per skill point (orange 100%, yellow 75%, green 25% of the time).", preview = true },
  { key = "skill", default = true, kind = "check", label = "Mark skill-ups", tip = "Say when a craft also raises your skill (orange and yellow recipes).", preview = true },
})
ns.Mark("Extras/Profit")

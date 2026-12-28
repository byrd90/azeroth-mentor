-- Sell where: one tooltip line that says where an item is worth more: keep it for another character, disenchant it, the Auction House, or the vendor.
-- It only uses what Mentor already knows: the vendor price the game reports, an Auction House price (Auctionator, TSM or Mentor's own scan), the other characters' gear
-- (Alts), and the Disenchant advice. With no Auction House price it says so instead of guessing. Advice only: it never sells or lists anything.
local ns = AzerothMentor5NS
local SW = {}
ns.SellWhere = SW
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("sellwhere", k) end
local CUT = 0.9          -- what is left of an Auction House price after the cut and a deposit (a rough 10 percent)
local function money(c) return A.Money(c or 0, "icons") end

-- { kind = "keep" | "de" | "ah" | "vendor" | "none", text = "...", vendor, ah }
function SW.Verdict(link, ctx)
  if type(link) ~= "string" then return { kind = "none" } end
  local _, _, quality, _, _, _, _, _, _, _, sell, _, _, bind = A.Safe(ns.Api.Old.GetItemInfo, link)
  sell = tonumber(sell) or 0
  local tradable = bind ~= 1 and bind ~= 4        -- bind on pickup and quest items cannot be auctioned
  local rec = ns.Items and ns.Items.BagRec and ns.Items.BagRec(link)
  if rec and tradable then   -- in your bags: a bind-on-equip item that is already soulbound cannot be auctioned either
    local info = A.ItemInfo and A.ItemInfo(link); local vv = info and ns.Verdict and ns.Verdict.Classify(rec, info)
    if vv and vv.bound == true then tradable = false end
  end
  if ctx and ctx.altShown then return { kind = "keep", text = "keep it, another character of yours would use it (the line above says who)" } end
  local ups = ns.Alts and ns.Alts.Upgrades and ns.Alts.Upgrades(link)
  if ups and ups[1] then
    local who = ups[1]:match("^(.-):") or ups[1]
    return { kind = "keep", text = "keep it for " .. who .. (#ups > 1 and (" (+" .. (#ups - 1) .. " more)") or "") }
  end
  if sell <= 0 and not tradable then return { kind = "none" } end
  if ns.Modules.IsOn("disenchant") and ns.Disenchant and ns.Disenchant.IsEnchanter and ns.Disenchant.IsEnchanter() and ns.Disenchant.Verdict then
    local ok, vd, val = pcall(ns.Disenchant.Verdict, link)
    if ok and vd == "de" and tonumber(val) then return { kind = "de", text = "disenchant it, the materials are worth about " .. money(val) .. (sell > 0 and (" (vendor " .. money(sell) .. ")") or ""), vendor = sell } end
  end
  local ah = tradable and ns.Verdict and ns.Verdict.AH and ns.Verdict.AH(link) or nil
  if ah then
    local net = math.floor(ah * CUT)
    if net > sell * 1.25 and net - sell >= 50 then return { kind = "ah", text = "Auction House, about " .. money(ah) .. (sell > 0 and (" (vendor " .. money(sell) .. ")") or ""), vendor = sell, ah = ah } end
  end
  if sell > 0 then
    local more = ""
    if tradable and not ah and (tonumber(quality) or 0) >= 2 then more = " (no Auction House price known)" end
    return { kind = "vendor", text = "vendor, " .. money(sell) .. more, vendor = sell, ah = ah }
  end
  return { kind = "none" }
end

ns.Tips.Add("item", "sellwhere", function(tt, data, out)
  if not ns.Modules.IsOn("sellwhere") then return end
  local link = data and data.link; if type(link) ~= "string" then return end
  if ns.Api.Old.IsEquippedItem and A.Yes(ns.Api.Old.IsEquippedItem, link) then return end
  local v = SW.Verdict(link, out)
  if v.kind == "none" or get(v.kind) == false then return end
  local r, g, b = .85, .85, .55
  if v.kind == "keep" then r, g, b = .6, .85, 1 elseif v.kind == "ah" then r, g, b = 1, .82, .3 elseif v.kind == "de" then r, g, b = .8, .6, 1 end
  -- 5.0.632: say it once. When the tooltip already shows the vendor price (the game's Sell Price line or another add-on's Vendor line), this line
  -- names where to sell and leaves the vendor amount out.
  local text = v.text
  if S.Get("sellwhere", "norepeat") ~= false and ns.Tips.Shows and (ns.Tips.Shows("vendor", tt) or ns.Tips.Shows("sell price", tt)) then
    if v.kind == "vendor" then text = "vendor" .. (text:find("no Auction House price known", 1, true) and " (no Auction House price known)" or "")
    else text = text:gsub(" %(vendor [^)]*%)", "") end
  end
  ns.Tips.Line(out, "Sell where: " .. text .. ".", nil, r, g, b)
end, 24)

function SW.Report()
  local lines = { "Sell where: vendor price from the game, Auction House price from " .. ((ns.Verdict and ns.Verdict.HasPriceSource and ns.Verdict.HasPriceSource()) and "your price addon" or ((ns.Prices and ns.Prices.Count and ns.Prices.Count() or 0) .. " items in Mentor's own scan")) }
  for _, id in ipairs({ 2589, 2592, 4306, 6948 }) do local v = SW.Verdict("item:" .. id); lines[#lines + 1] = "item " .. id .. ": " .. v.kind .. (v.text and (" - " .. v.text) or "") end
  return table.concat(lines, "\n")
end
function SW.Preview()
  ns.Preview.Show("sellwhere", "Sell where preview", function(p)
    p:Box(0, 0, 360, 92, .09, .09, .12, .96)
    p:Text(8, 6, "Runecloth", 1, 1, 1, 340)
    p:Text(8, 26, "Mentor: sell where: Auction House, about 3g 20s (vendor 70s).", 1, .82, .3, 344)
    p:Text(8, 46, "Mentor: sell where: keep it for Demo Mage (+14%).", .6, .85, 1, 344)
    p:Text(8, 66, "Mentor: sell where: vendor, 12s.", .85, .85, .55, 344)
  end)
end

S.Define("sellwhere", {
  { key = "keep", default = true, kind = "check", label = "Keep", tip = "Say when another of your characters would use the item (gear that is better for them)." },
  { key = "de", default = true, kind = "check", label = "Disenchant", tip = "Say when the disenchanted materials are worth more than selling it. Only for an Enchanter." },
  { key = "ah", default = true, kind = "check", label = "Auction", tip = "Say when the Auction House pays clearly more than the vendor, after its cut. Needs a price: Auctionator, TSM or Mentor's own scan." },
  { key = "vendor", default = true, kind = "check", label = "Vendor", tip = "Say the vendor price when that is the best place to sell it." },
  { key = "norepeat", default = true, kind = "check", label = "Detect", tip = "Leave the vendor price out of this line when the tooltip already shows it (the game or another add-on)." },
})
ns.Mark("Extras/SellWhere")

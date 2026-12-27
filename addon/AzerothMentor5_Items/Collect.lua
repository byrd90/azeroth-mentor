-- Collect: items worth keeping for your collection, and famous ones. Feeds two groups of the bag review ("New for collection", "Collector") and a tooltip line.
-- Everything it reads comes from the game's own collection APIs; missing ones are skipped (never guessed). Curated item ids were checked on Wowhead.
local ns = AzerothMentor5NS
local C = {}
ns.Collect = C
local COLLECTOR = {
  [19019] = "Thunderfury - one of the most famous legendary swords in WoW.", [17182] = "Sulfuras, Hand of Ragnaros - a famous Molten Core legendary.",
  [22589] = "Atiesh, Greatstaff of the Guardian - famous Naxxramas legendary.", [22691] = "Corrupted Ashbringer - a famous piece of WoW history.",
  [21176] = "Black Qiraji Resonating Crystal - the famous Scarab Lord mount.",
}
local function P(f, ...) return ns.Api.Safe(f, ...) end
-- is this recipe already known? The game says so on the tooltip ("Already known")
local function recipeKnown(rec)
  local lines = (rec.bag and rec.slot and ns.Api.ScanTooltip("bag", rec.bag, rec.slot)) or ns.Api.ScanTooltip("link", rec.link)
  local known = _G.ITEM_SPELL_KNOWN or "Already known"
  for _, l in ipairs(lines or {}) do if l.text:find(known, 1, true) then return true end end
  return false
end
-- returns group key ("collect" | "collector"), reason; nil when it is nothing special
function C.Why(rec, info)
  if not (rec and info) then return nil end
  local id = rec.id
  if COLLECTOR[id] then return "collector", COLLECTOR[id] end
  if (rec.quality or info.quality) == 5 then return "collector", "Legendary item - rare and famous." end
  local pet, _, spell = ns.Api.PetBook(info.name)
  if pet then      -- a Warlock's Grimoire is a lesson for a demon, not a recipe to collect
    if recipeKnown(rec) then return "vendor", ("Your %s already knows this %s."):format(pet, spell) end
    local need, lv = tonumber(info.minLevel) or 0, ns.Api.Num(ns.Api.Safe(_G.UnitLevel, "player")) or 0
    if need > lv then return "keep", ("Teaches your %s %s at level %d."):format(pet, spell, need) end
    return "use", ("Teaches your %s %s: have the %s out, then use the book."):format(pet, spell, pet)
  end
  if info.classID == 9 and not recipeKnown(rec) then return "collect", "Recipe you don't know yet." end
  local TM = _G.C_TransmogCollection
  if (info.classID == 2 or info.classID == 4) and TM and TM.PlayerHasTransmogByItemInfo and TM.GetItemInfo then
    if type(P(TM.GetItemInfo, rec.link)) == "number" and P(TM.PlayerHasTransmogByItemInfo, rec.link) == false then return "collect", "New look for your collection." end
  end
  local PJ = _G.C_PetJournal
  if PJ and PJ.GetPetInfoByItemID and PJ.GetNumCollectedInfo then
    local sp = select(13, P(PJ.GetPetInfoByItemID, id))
    if type(sp) == "number" and (tonumber(P(PJ.GetNumCollectedInfo, sp)) or 0) == 0 then return "collect", "Teaches a pet you don't have." end
  end
  local MJ = _G.C_MountJournal
  if MJ and MJ.GetMountFromItem and MJ.GetMountInfoByID then
    local mid = P(MJ.GetMountFromItem, id)
    if type(mid) == "number" and not select(11, P(MJ.GetMountInfoByID, mid)) then return "collect", "Mount you don't have." end
  end
end
ns.Settings.Define("items", { { key = "collectTip", default = true, kind = "check", label = "Collection line", tip = "Collection line in item tooltips. Says when an item is a new look, pet, mount or recipe for you.", tab = "Tooltip" } })
ns.Tips.Add("item", "collect", function(tt, data, out)
  if not ns.Modules.IsOn("items") or not ns.Settings.Get("items", "collectTip") then return end
  local link = data and data.link; if type(link) ~= "string" then return end
  local id = tonumber(link:match("item:(%d+)")); local info = ns.Api.ItemInfo(link); if not (id and info) then return end
  local g, why = C.Why({ id = id, link = link, quality = info.quality }, info)
  local pet, icon = ns.Api.PetBook(info.name)
  if g and why then ns.Tips.Line(out, (icon and "|T" .. icon .. ":14:14:0:0:64:64:5:59:5:59|t " or "") .. why, nil, .75, .5, 1) end
end, 40)
ns.Mark("Items/Collect")

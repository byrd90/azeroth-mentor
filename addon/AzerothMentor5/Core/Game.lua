-- Core/Game: which game is running and what it can do. 5.0 ships Forever only; Era and Retail are added here later as more adapters
-- (a table of capabilities each), so no other file ever asks "is this Retail?" directly: it asks ns.Game.has("capability").
local _, ns = ...
local G = {}
ns.Game = G

local ADAPTERS = {
  forever = { label = "WoW Forever", caps = { foreverData = true, classicTalents = true, oldTradeskill = true } },
  -- era = { ... }, retail = { ... }   -- added in later releases
}

local build = (type(_G.GetBuildInfo) == "function") and select(4, GetBuildInfo()) or 0
G.key = "forever"   -- 5.0: the only supported game; later releases detect it from the build number
G.build = tonumber(build) or 0
G.adapter = ADAPTERS[G.key]
G.label = G.adapter.label

function G.has(cap) return G.adapter.caps[cap] == true end

ns.Mark("Core/Game")

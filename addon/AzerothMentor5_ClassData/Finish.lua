-- Class data is loaded: put the global back, attach the Forever talent trees to each class, and make unknown fields plain nil.
local ns = AzerothMentor5NS
local D = ns.ClassData
local T = rawget(D, "FOREVERTALENTS")
local B = rawget(D, "FOREVERBUILDS")
for token, def in pairs(D.classes) do
  local trees = type(T) == "table" and T[token]
  if trees then def.forever = def.forever or { verified = "Community information. Check spell tooltips and your trainer in the live game." }; def.forever.talents = trees; def.forever.builds = type(B) == "table" and B[token] or nil end
end
setmetatable(D, nil)
_G.AzerothMentor = ns.ClassKeep
ns.ClassKeep = nil
ns.Mark("Class/Data")

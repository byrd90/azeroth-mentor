-- Class data loader. The class files were written for the old addon's table layout (Core.RegisterClass and friends); for the few
-- seconds they load, the global AzerothMentor points at this registry, then it is put back. Nothing here draws or runs.
local ns = AzerothMentor5NS
local keep = rawget(_G, "AzerothMentor")
local sink; sink = setmetatable({}, { __index = function() return sink end, __call = function() return sink end,
  __newindex = function() end, __concat = function() return "" end, __len = function() return 0 end })
local D = { classes = {}, PETS = {}, modules = {}, OPTION_TIPS = {}, pvp = { CLASS = {} }, macros = { CLASS = {}, ORDER = {}, SHARED = {} },
  lessons = { LIST = {}, BY_ID = {} } }
function D.RegisterClass(token, data)
  if type(token) ~= "string" or type(data) ~= "table" then return false end
  token = token:upper(); data.token = token; D.classes[token] = data; return true
end
function D.lessons:AddLesson() end
function D.safe(f, ...) local r = { pcall(f, ...) }; if r[1] then return unpack(r, 2) end end
function D:Game() return "forever" end
function D:IsForever() return true end
D.compat = { IsForever = function() return true end, InCombat = function() return false end }
setmetatable(D, { __index = function() return sink end })
ns.ClassData = D
ns.ClassKeep = keep
_G.AzerothMentor = D
AzerothMentor5NS.disk = "5.0.839"      -- the version of these files (Core/Lazy.lua: Disk)

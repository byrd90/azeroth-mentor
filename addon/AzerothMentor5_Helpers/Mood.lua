-- Mood (5.0.690): a colour mood for the world (warm, cool, dusk ...), one for outside and one for dungeons, soft dark edges, and a brighter picture at night or in dungeons.
-- The colours are two plain see-through layers over the world and under every window: no reading of the game, nothing running, no cost worth measuring. Brighter uses the game's own Brightness and
-- Contrast settings: Mentor writes down yours first and puts them back when you leave the dungeon, when the sun rises, when you log out and when you switch it off. Edges and the brighter picture start on, low (5.0.715); a colour only when you choose one.
local ns = AzerothMentor5NS
local M = {}
ns.Mood = M
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("mood", k) end
local function num(k, d) return tonumber(get(k)) or d end
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.mood or {}; AzerothMentor5DB.m.mood = d; return d end
-- mood -> what the picture is multiplied by, and the light that is added
local MOODS = { warm = { { 1, .93, .80 }, { .035, .015, 0 } }, cool = { { .84, .93, 1 }, { 0, .012, .035 } }, dusk = { { .92, .82, 1 }, { .035, .005, .03 } }, forest = { { .88, 1, .84 }, { .005, .02, 0 } },
  grim = { { .82, .84, .88 }, { .015, .015, .02 } }, sunny = { { 1, 1, .92 }, { .06, .05, .015 } } }
local CH = { { "none", "None" }, { "warm", "Warm" }, { "cool", "Cool" }, { "dusk", "Dusk" }, { "forest", "Forest" }, { "grim", "Grim" }, { "sunny", "Sunny" } }
function M.Colors(key, k)      -- the mood at a strength of 0 to 1: multiply colour, add colour
  local m = MOODS[key]; if not m or k <= 0 then return nil end
  local a, b = m[1], m[2]; return { 1 - (1 - a[1]) * k, 1 - (1 - a[2]) * k, 1 - (1 - a[3]) * k }, { b[1] * k, b[2] * k, b[3] * k }
end
function M.Other()
  if get("defer") == false then return nil end
  local on = (_G.C_AddOns and _G.C_AddOns.IsAddOnLoaded) or _G.IsAddOnLoaded
  for _, n in ipairs({ "PanoramaForever", "Panorama", "Panorama_Forever" }) do if on and A.Safe(on, n) == true then return n end end
end
function M.BrightOther() local on = (_G.C_AddOns and _G.C_AddOns.IsAddOnLoaded) or _G.IsAddOnLoaded; for _, n in ipairs({ "ForeverBright", "NightLight", "AzSetMap" }) do if get("defer") ~= false and on and A.Safe(on, n) == true then return n end end return M.Other() end
local function inside() local ok, i, kind = pcall(_G.IsInInstance or function() end); return ok and i == true and (kind == "party" or kind == "raid") end
local function night() local h = A.Num(A.Safe(_G.GetGameTime)); return h ~= nil and (h >= 21 or h < 5), h end

-- ---------- the layers ----------
local f
local function edge(t, dir, a1, a2) t:SetTexture("Interface\\Buttons\\WHITE8X8"); t:SetVertexColor(1, 1, 1, 1); if not (t.SetGradient and _G.CreateColor and pcall(t.SetGradient, t, dir, _G.CreateColor(0, 0, 0, a1), _G.CreateColor(0, 0, 0, a2))) then t:SetColorTexture(0, 0, 0, 0) end end
local function build()
  local p = _G.WorldFrame or _G.UIParent
  f = CreateFrame("Frame", nil, p); f:SetFrameStrata("BACKGROUND"); f:SetFrameLevel(0); f:SetAllPoints(p); f:EnableMouse(false)
  f.mul = f:CreateTexture(nil, "BACKGROUND"); f.mul:SetAllPoints(); f.add = f:CreateTexture(nil, "BORDER"); f.add:SetAllPoints()
  f.e = {}; for i = 1, 4 do f.e[i] = f:CreateTexture(nil, "ARTWORK") end
  f.e[1]:SetPoint("TOPLEFT"); f.e[1]:SetPoint("TOPRIGHT"); f.e[2]:SetPoint("BOTTOMLEFT"); f.e[2]:SetPoint("BOTTOMRIGHT"); f.e[3]:SetPoint("TOPLEFT"); f.e[3]:SetPoint("BOTTOMLEFT"); f.e[4]:SetPoint("TOPRIGHT"); f.e[4]:SetPoint("BOTTOMRIGHT")
end
local function paint(mood, k, ed)
  local mul, add = M.Colors(mood, k)
  if not mul and ed <= 0 then if f then f:Hide() end return false end
  if not f then build() end
  f.mul:SetShown(mul ~= nil); f.add:SetShown(mul ~= nil)
  if mul then f.mul:SetColorTexture(mul[1], mul[2], mul[3], 1); f.mul:SetBlendMode("MOD"); f.add:SetColorTexture(add[1], add[2], add[3], 1); f.add:SetBlendMode("ADD") end
  local w, h = tonumber(f:GetWidth()) or 1600, tonumber(f:GetHeight()) or 900
  f.e[1]:SetHeight(h * .22); f.e[2]:SetHeight(h * .22); f.e[3]:SetWidth(w * .16); f.e[4]:SetWidth(w * .16)
  edge(f.e[1], "VERTICAL", 0, ed); edge(f.e[2], "VERTICAL", ed, 0); edge(f.e[3], "HORIZONTAL", ed, 0); edge(f.e[4], "HORIZONTAL", 0, ed)
  for _, t in ipairs(f.e) do t:SetShown(ed > 0) end
  f:Show(); return true
end

-- ---------- brighter ----------
local function getcv(k) local fn = (_G.C_CVar and _G.C_CVar.GetCVar) or _G.GetCVar; local v = fn and A.Safe(fn, k); return tonumber(v) end
local function setcv(k, v) local fn = (_G.C_CVar and _G.C_CVar.SetCVar) or _G.SetCVar; if fn then return (pcall(fn, k, tostring(v))) end end
local function restore() local d = db(); if d.b then setcv("brightness", d.b) end if d.c then setcv("contrast", d.c) end d.b, d.c, d.up = nil, nil, nil end
local function bright(up)
  local d = db()
  if up <= 0 then if d.up then restore() end return end
  if not d.up then d.b, d.c = getcv("brightness"), getcv("contrast"); if not d.b then M.noCV = true; d.b, d.c = nil, nil; return end end
  d.up = up; setcv("brightness", math.min(100, d.b + up)); if d.c then setcv("contrast", math.min(100, d.c + up * .6)) end      -- some contrast with it, so black stays black
end
local timer
function M.Apply()
  local on = ns.Modules.IsOn("mood"); local ins, nt = inside(), night()
  local mood = on and not M.Other() and get(ins and "inside" or "world") or "none"
  M.now = { mood = mood, inside = ins, night = nt, shown = paint(mood, num("strength", 60) / 100, (on and not M.Other()) and num("edges", 0) / 100 or 0) }
  local up = 0
  if on and not M.BrightOther() then if ins then up = num("brightIn", 0) elseif nt then up = num("brightNight", 0) end end
  M.now.up = up; bright(up)
  local clock = on and num("brightNight", 0) > 0      -- night starts and ends by the clock: look once every five minutes, only while Night is used
  if clock and not timer then timer = true; ns.Sched.Every("mood", 300, M.Apply) elseif not clock and timer then timer = nil; ns.Sched.Stop("mood") end
  local any = on and (get("world") ~= "none" or get("inside") ~= "none" or num("brightIn", 0) > 0 or num("brightNight", 0) > 0 or num("edges", 0) > 0)
  if any and not M.ev then
    M.ev = true; ns.Ev.On("PLAYER_ENTERING_WORLD", "mood", M.Apply); ns.Ev.On("PLAYER_LOGOUT", "mood", restore)
  elseif not any and M.ev then M.ev = nil; ns.Ev.Off("PLAYER_ENTERING_WORLD", "mood"); ns.Ev.Off("PLAYER_LOGOUT", "mood") end
end
function M.OnLogin() if db().up then restore() end M.Apply() end      -- a game that crashed never put them back: do that first
function M.Report()
  local n = M.now or {}
  return table.concat({ "Mood check", ("now: mood %s, %s, night %s, layers %s, brighter by %s"):format(tostring(n.mood), n.inside and "in a dungeon" or "outside", tostring(n.night), n.shown and "shown" or "off", tostring(n.up)),
    ("chosen: world %s, dungeons %s, strength %s, edges %s, night +%s, dungeons +%s"):format(tostring(get("world")), tostring(get("inside")), tostring(get("strength")), tostring(get("edges")), tostring(get("brightNight")), tostring(get("brightIn"))),
    ("game settings now: brightness %s, contrast %s (yours: %s, %s)"):format(tostring(getcv("brightness")), tostring(getcv("contrast")), tostring(db().b), tostring(db().c)),
    "other addon: " .. tostring(M.Other() or M.BrightOther()) .. (M.noCV and "; this client has no Brightness setting to change" or "") }, "\n")
end
-- a little landscape, drawn once plain and once with each choice, in the very colours the layers give
local SCENE = { { 0, 0, 92, 20, .42, .62, .86 }, { 0, 20, 92, 14, .62, .76, .90 }, { 66, 6, 10, 10, 1, .95, .70 }, { 10, 24, 30, 14, .46, .50, .58 }, { 44, 28, 38, 10, .40, .45, .52 }, { 0, 38, 92, 20, .30, .52, .22 }, { 0, 50, 92, 8, .24, .42, .18 }, { 20, 32, 5, 16, .35, .24, .15 }, { 13, 26, 19, 11, .20, .40, .17 }, { 58, 40, 16, 10, .62, .48, .32 }, { 56, 35, 20, 6, .58, .24, .18 } }
function M.Preview()
  ns.Preview.Show("mood", "Mood preview", function(p)
    for i, e in ipairs({ { "Off", "none" }, { "World", get("world") }, { "Dungeons", get("inside") } }) do
      local x = (i - 1) * 100; local mul, add = M.Colors(e[2], num("strength", 60) / 100); mul, add = mul or { 1, 1, 1 }, add or { 0, 0, 0 }
      local up = i == 3 and num("brightIn", 0) / 250 or 0; local dim = i == 3 and .55 or 1
      for _, b in ipairs(SCENE) do p:Box(x + b[1], b[2], b[3], b[4], math.min(1, b[5] * dim * mul[1] + add[1] + up), math.min(1, b[6] * dim * mul[2] + add[2] + up), math.min(1, b[7] * dim * mul[3] + add[3] + up), 1) end
      local ed = i > 1 and num("edges", 0) / 100 or 0
      if ed > 0 then for s = 0, 5 do local a = ed * (1 - s / 6) * .3; p:Box(x, s * 2, 92, 2, 0, 0, 0, a); p:Box(x, 56 - s * 2, 92, 2, 0, 0, 0, a); p:Box(x + s * 3, 0, 3, 58, 0, 0, 0, a); p:Box(x + 89 - s * 3, 0, 3, 58, 0, 0, 0, a) end end
      p:Text(x + 2, 62, e[1], .8, .82, .88)
    end
  end)
end
S.Define("mood", {
  { key = "world", default = "none", kind = "choice", choices = CH, label = "World", tip = "The colour mood outside: cities, zones and the road.", tab = "Mood", preview = true },
  { key = "inside", default = "none", kind = "choice", choices = CH, label = "Dungeons", tip = "The colour mood in dungeons and raids.", tab = "Mood", preview = true },
  { key = "strength", default = 60, kind = "slider", min = 10, max = 100, step = 5, label = "Strength", tip = "How strong the colours are.", tab = "Mood", preview = true },
  { key = "edges", default = 25, kind = "slider", min = 0, max = 80, step = 5, label = "Edges", tip = "Soft dark edges around the world, like in a film. 0 is off. Your windows stay on top of it.", tab = "Mood", preview = true },
  { key = "brightNight", default = 10, kind = "slider", min = 0, max = 40, step = 2, label = "Night", tip = "Brighter outside from 21:00 to 5:00 game time. Uses the game's own Brightness and Contrast and puts yours back afterwards. 0 is off.", tab = "Bright" },
  { key = "brightIn", default = 12, kind = "slider", min = 0, max = 40, step = 2, label = "Dungeons", tip = "Brighter in dungeons and raids. Uses the game's own Brightness and Contrast and puts yours back when you leave. 0 is off.", tab = "Bright", preview = true },
  { key = "defer", default = true, kind = "check", label = "Detect", tip = "While Panorama, Forever Bright or NightLight is on, Mentor leaves the picture to them.", tab = "Bright" },
})
S.OnChange("mood", "mood", M.Apply)
ns.Mark("Helpers/Mood")

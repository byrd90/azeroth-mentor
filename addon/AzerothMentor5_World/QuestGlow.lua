-- QuestGlow: keeps the game's own glow on lootable quest items switched on. The game has one hidden setting for it (outlineModeShowLootEffectWhenDisabled);
-- graphics presets reset it, so Mentor puts it back at login, after combat, and about a second after a graphics change. Idea credit: "Forever Loot Sparkles"
-- by Ashtar Senior (GPL-3.0); this is Mentor's own code. It does NOT touch soft targeting (the glow on herbs and ore): that setting makes friendly spells land on nearby players.
local ns = AzerothMentor5NS
local G = {}
ns.QuestGlow = G
local S, A = ns.Settings, ns.Api
local CV = "outlineModeShowLootEffectWhenDisabled"
local WATCH = { graphicsquality = true, raidgraphicsquality = true, [CV:lower()] = true }
local applying, pending, shownThisRun = false, false, false
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.glowData or {}; AzerothMentor5DB.m.glowData = d; return d end
local function get() local v = _G.C_CVar and _G.C_CVar.GetCVar and A.Safe(_G.C_CVar.GetCVar, CV); if type(v) == "string" then return v end end
function G.Supported() return get() ~= nil end
function G.Enabled() return ns.Modules.IsOn("world") and S.Get("world", "glow") end
function G.OtherAddon() return A.AddonLoaded("ForeverLootSparkles") end
local function set(v) if not (_G.C_CVar and _G.C_CVar.SetCVar) then return end applying = true; pcall(_G.C_CVar.SetCVar, CV, v); applying = false end
function G.Apply(why)
  if not G.Enabled() or not G.Supported() or G.OtherAddon() then return false end
  if A.InCombat() then pending = why or true; return false end
  if get() == "1" then return true end
  set("1"); shownThisRun = true
  if why == "reset" then db().caught = (db().caught or 0) + 1 end
  return true
end
function G.Status()
  if not G.Supported() then return "not available in this game version" end
  local n = db().caught or 0
  return (get() == "1" and "ON" or "OFF") .. (G.OtherAddon() and " (Forever Loot Sparkles is loaded, Mentor stays out)" or "") .. (n > 0 and (", put back " .. n .. " time" .. (n == 1 and "" or "s")) or "")
end
function G.Preview()
  ns.Preview.Show("glow", "Quest item glow preview", function(p)
    local on = G.Enabled() and G.Supported() and not G.OtherAddon()
    p:Box(0, 0, 44, 44, 1, .82, .2, on and .55 or .08); p:Box(4, 4, 36, 36, .1, .1, .14, 1); p:Icon(6, 6, 32, "Interface\\Icons\\INV_Misc_Note_01")
    p:Text(54, 6, on and "Glow ON: lootable quest items shine." or "Glow off (or handled elsewhere).", 1, 1, 1, 230); p:Text(54, 24, G.Status(), .7, .7, .75, 230)
  end)
end
function G.OnLogin() shownThisRun = G.Enabled() and G.Supported(); G.Apply("login"); ns.Sched.After(5, function() G.Apply("login") end) end
function G.OnEvent(e, a)
  if e == "PLAYER_REGEN_ENABLED" then if pending then local w = pending; pending = false; G.Apply(w == true and "login" or w) end
  elseif e == "CVAR_UPDATE" and not applying and type(a) == "string" and WATCH[a:lower()] then ns.Sched.After(1, function() G.Apply("reset") end) end
end
S.Define("world", { { key = "glow", default = true, kind = "check", label = "Quest glow", tip = "Keep the quest item glow on. Graphics presets switch the glow off; Mentor puts it back. Turning this off needs a full game restart to take effect.", tab = "Quests" } })
ns.Mark("World/QuestGlow")

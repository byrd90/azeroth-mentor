-- FishExtras (ported from 4.6 FishExtras.lua): sound alerts (a catch, a fish that got away, time to cast again), a louder splash while you fish, and a gold mark above YOUR bobber.
-- Everything is off until you switch it on (the mark is on). Nothing runs unless a pole is in your hands and a line is out: the channel events come from FishButton's own listener,
-- and the bobbing animation exists only while a line is out.
local ns = AzerothMentor5NS
local X = {}
ns.FishExtras = X
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("fishing", k) end
local function db() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.fishExtra or {}; AzerothMentor5DB.m.fishExtra = d; return d end
local function timer(secs, fn) local t = { live = true }; ns.Sched.After(secs, function() if t.live then t.live = false; fn() end end); return t end   -- a timer you can cancel
local function cancel(t) if t then t.live = false end end
local function now() return _G.GetTime and GetTime() or 0 end
local function poleOn() return ns.FishButton and ns.FishButton.Pole() end
-- ---------- sounds: the game's own alert sounds through the main volume ----------
local KIT = { catch = { "IG_QUEST_LIST_COMPLETE", 878 }, escape = { "IG_QUEST_FAILED", 847 }, remind = { "READY_CHECK", 8960 } }
local SET = { catch = "sndcatch", escape = "sndescape", remind = "sndremind" }
function X.Play(kind, test)
  local k = KIT[kind]; if not k then return end
  if not (test or get(SET[kind]) == true) then return end
  local id = (_G.SOUNDKIT and _G.SOUNDKIT[k[1]]) or k[2]
  if _G.PlaySound and id then pcall(_G.PlaySound, id, "Master") end
end
function X.TestSounds()
  X.Play("catch", true)
  ns.Sched.After(1.2, function() X.Play("escape", true) end)
  ns.Sched.After(2.4, function() X.Play("remind", true) end)
end
-- ---------- a louder splash: effects up, music and ambience down; your values are written down first and put back 30 s after your last cast (or at login) ----------
local CV = { "Sound_EnableSFX", "Sound_SFXVolume", "Sound_MusicVolume", "Sound_AmbienceVolume" }
local function getcv(k) return _G.GetCVar and A.Safe(_G.GetCVar, k) end
local function setcv(k, v) if _G.SetCVar then pcall(_G.SetCVar, k, v) end end
local restoreTimer
function X.SplashRestore()
  local d = db(); local sv = d.splashSaved; if not sv then return end
  for k, v in pairs(sv) do setcv(k, v) end
  d.splashSaved = nil
end
local function splashOn()
  if get("splash") ~= true then return end
  local d = db()
  if not d.splashSaved then d.splashSaved = {}; for _, k in ipairs(CV) do local v = getcv(k); if v ~= nil then d.splashSaved[k] = v end end end
  setcv("Sound_EnableSFX", "1"); setcv("Sound_SFXVolume", "1")
  local m, a = tonumber(d.splashSaved.Sound_MusicVolume), tonumber(d.splashSaved.Sound_AmbienceVolume)
  if m then setcv("Sound_MusicVolume", tostring(m * .25)) end
  if a then setcv("Sound_AmbienceVolume", tostring(a * .25)) end
end
local function splashLater()
  if not db().splashSaved then return end
  if restoreTimer then cancel(restoreTimer) end
  restoreTimer = timer(30, function() restoreTimer = nil; X.SplashRestore() end)
end
-- ---------- a gold mark above your bobber (it sits on the nameplate the game gives your bobber once it is your Interact target) ----------
local mark, driver
local lineOut, started, lootSeen, remindTimer = false, 0, 0, nil
local TEX = "Interface\\AddOns\\AzerothMentor5_Helpers\\"
local function plate()
  local N = _G.C_NamePlate; if not (N and N.GetNamePlateForUnit) then return nil end
  local ok, p = pcall(N.GetNamePlateForUnit, "softinteract")
  if ok and type(p) == "table" then return p end
end
local function makeMark()
  if mark then return mark end
  local f = CreateFrame("Frame", "AM5FishMark", UIParent)
  f:SetSize(44, 58); f:SetFrameStrata("HIGH"); f:Hide()
  f.ring = f:CreateTexture(nil, "BACKGROUND"); f.ring:SetSize(56, 56); f.ring:SetPoint("TOP", 0, 6); f.ring:SetTexture(TEX .. "fish_ring.tga"); f.ring:SetBlendMode("ADD")
  f.ic = f:CreateTexture(nil, "ARTWORK"); f.ic:SetSize(40, 40); f.ic:SetPoint("TOP", 0, 0); f.ic:SetTexture(TEX .. "fish_wait.tga"); f.ic:SetVertexColor(1, .85, .3)
  f.t = 0
  mark = f; return f
end
local function tick(_, el)
  if not lineOut or not mark then return end
  mark.t = mark.t + el
  local p = plate()
  if get("mark") == false then mark:Hide(); return end
  if p then
    mark:ClearAllPoints(); mark:SetPoint("BOTTOM", p, "TOP", 0, 14 + math.sin(mark.t * 3) * 3)
    mark.ring:SetAlpha(.55); mark.ring:SetVertexColor(1, .82, .25); mark:Show()
    local sf = p.UnitFrame and p.UnitFrame.SoftTargetFrame   -- hide the game's own cogwheel while ours is up
    if sf and sf.SetAlpha then sf:SetAlpha(0); mark.hid = sf end
  else mark:Hide() end
end
local function markOn()
  if get("mark") == false or not poleOn() then return end
  local d = db()
  if _G.SetCVar and _G.GetCVar then
    local cur = getcv("SoftTargetIconGameObject")
    if cur ~= nil and cur ~= "1" and not d.iconSet then d.iconSet = cur; setcv("SoftTargetIconGameObject", "1") end
  end
  local ok, f = pcall(makeMark); if ok and f then f.t = 0 end
  driver = driver or CreateFrame("Frame"); driver:SetScript("OnUpdate", tick)     -- exists only while a line is out
end
local function markOff()
  if driver then driver:SetScript("OnUpdate", nil) end
  if mark then if mark.hid and mark.hid.SetAlpha then mark.hid:SetAlpha(1); mark.hid = nil end; mark:Hide() end
  local d = db(); if d.iconSet then setcv("SoftTargetIconGameObject", d.iconSet); d.iconSet = nil end
end
-- ---------- reading the line ----------
local function fishingChannel()
  local name = _G.UnitChannelInfo and A.Safe(_G.UnitChannelInfo, "player")
  if type(name) ~= "string" or A.IsSecret(name) then return false end
  return name == "Fishing" or name:find("Fishing", 1, true) ~= nil
end
function X.RemindSoon()
  if get("sndremind") ~= true then return end
  if remindTimer then cancel(remindTimer) end
  remindTimer = timer(tonumber(get("remindsecs")) or 20, function() remindTimer = nil; if poleOn() and not fishingChannel() then X.Play("remind") end end)
end
function X.OnCatch() lootSeen = now(); if remindTimer then cancel(remindTimer); remindTimer = nil end; X.Play("catch"); X.RemindSoon() end
function X.OnChannel(e)
  if e == "UNIT_SPELLCAST_CHANNEL_START" then
    if not fishingChannel() then return end
    started = now(); lineOut = true
    if remindTimer then cancel(remindTimer); remindTimer = nil end
    if restoreTimer then cancel(restoreTimer); restoreTimer = nil end
    splashOn(); markOn()
  elseif e == "UNIT_SPELLCAST_CHANNEL_STOP" then
    if not lineOut then return end
    lineOut = false; markOff(); splashLater()
    local began = started
    if get("sndescape") == true then ns.Sched.After(.8, function() if lootSeen < began and now() - began > 2 then X.Play("escape") end end) end
    X.RemindSoon()
  end
end
function X.OnLogin() X.SplashRestore(); local d = db(); if d.iconSet then setcv("SoftTargetIconGameObject", d.iconSet); d.iconSet = nil end end
function X.Status() return ("fishing extras: sounds catch %s, got away %s, cast again %s; louder splash %s; bobber mark %s; line out %s; mark nameplate %s"):format(tostring(get("sndcatch")), tostring(get("sndescape")), tostring(get("sndremind")), tostring(get("splash")), tostring(get("mark") ~= false), tostring(lineOut), tostring(plate() ~= nil)) end
ns.Mark("Helpers/FishExtras")

-- Combat text: the game draws its own floating numbers (so your own damage is always right) and Mentor only restyles them
-- (size, fall speed, direction, classic style, damage / healing on or off) through the game's own settings.
-- Mentor's old do-it-yourself floating lines were removed: this client gives addons no damage source, so they could not be exact.
-- Nothing is registered or runs. Settings are applied at login and when changed; the first value of each is remembered and put back when turned off.
local ns = AzerothMentor5NS
local CT = {}
ns.CombatText = CT
local S, A = ns.Settings, ns.Api
local function get(k) return S.Get("combattext", k) end
local function num(k) return tonumber(get(k)) or 0 end
local function getCV(n) local f = (_G.C_CVar and _G.C_CVar.GetCVar) or _G.GetCVar; if not f then return nil end return A.Safe(f, n) end
local function setCV(n, v) local f = (_G.C_CVar and _G.C_CVar.SetCVar) or _G.SetCVar; if f then A.Safe(f, n, v) end end

local GSET = {
  { key = "gMaster", cv = "enableFloatingCombatText", fixed = "1" },   -- the game's own master switch: nothing shows while it is 0
  { key = "gDot", cv = "floatingCombatTextCombatLogPeriodicSpells_v2", bool = true },
  { key = "gPetMelee", cv = "floatingCombatTextPetMeleeDamage_v2", bool = true },
  { key = "gPetSpell", cv = "floatingCombatTextPetSpellDamage_v2", bool = true },
  { key = "gMiss", cv = "floatingCombatTextDodgeParryMiss_v2", bool = true },
  { key = "gAuras", cv = "floatingCombatTextAuras_v2", bool = true },
  { key = "gMana", cv = "floatingCombatTextLowManaHealth_v2", bool = true },
  { key = "gScale", cv = "WorldTextScale_v2" },
  { key = "gGravity", cv = "WorldTextGravity_v2" },
  { key = "gMode", cv = "floatingCombatTextFloatMode_v2" },
  { key = "gClassic", cv = "classicStyleWorldText", bool = true },
  { key = "gDmg", cv = { "floatingCombatTextCombatDamage_v2", "floatingCombatTextCombatDamage" }, bool = true },
  { key = "gHeal", cv = { "floatingCombatTextCombatHealing_v2", "floatingCombatTextCombatHealing" }, bool = true },
}
-- ---------- buff lines without the repeats (5.0.662) ----------
-- Some buffs are renewed by the game all the time (Demonic Knowledge: 21 times in one instant, every 5 seconds), and the game writes "fades" and the name again
-- for every renewal. With Auras and Skip repeats on, the game's own buff lines are switched off and Mentor writes them in the same place, only when a buff really
-- came or really went. Listens to your own buffs only, only while both are on; the lines move by the game's animation engine, so nothing runs per frame.
local Q = { have = {}, state = {}, pend = {}, skipped = 0, shown = 0 }
CT.Quiet = Q
local function quietWanted() return ns.Modules.IsOn("combattext") and get("gOn") == true and get("gAuras") == true and get("gQuiet") ~= false and _G.C_UnitAuras ~= nil and _G.C_UnitAuras.GetAuraDataByAuraInstanceID ~= nil end
local lines, nextLine = {}, 0
local function place()      -- where the game writes its text: x and start height from the bottom of the screen, in UIParent units
  local us = tonumber(UIParent:GetEffectiveScale()) or 1
  local ma = _G.MACombatText      -- MoveAny's handle for the same text
  if type(ma) == "table" and ma.GetCenter and ma.IsShown and ma:IsShown() then
    local cx, cy = ma:GetCenter(); if tonumber(cx) and tonumber(cy) then local k = (tonumber(ma:GetEffectiveScale()) or us) / us; return cx * k, cy * k end
  end
  local w = (tonumber(UIParent:GetWidth()) or 1024) / 2
  local C = _G.CombatText; local L = type(C) == "table" and C.textLocations
  if type(L) == "table" and not A.IsSecret(L.startX) and not A.IsSecret(L.startY) and tonumber(L.startY) then local k = (tonumber(C:GetEffectiveScale()) or us) / us; return w + (tonumber(L.startX) or 0) * k, L.startY * k end
  return w, (tonumber(UIParent:GetHeight()) or 768) * .5
end
function Q.Say(name, gone, bad, timed)
  Q.shown = Q.shown + 1; nextLine = nextLine % 8 + 1
  local l = lines[nextLine]
  if not l then
    l = CreateFrame("Frame", nil, UIParent); l:SetSize(10, 26); l:SetFrameStrata("HIGH"); if l.EnableMouse then l:EnableMouse(false) end
    l.t = l:CreateFontString(nil, "OVERLAY", _G.CombatTextFont and "CombatTextFont" or "GameFontNormalHuge"); l.t:SetPoint("CENTER")
    l.ag = l:CreateAnimationGroup()
    l.mv = l.ag:CreateAnimation("Translation"); l.mv:SetDuration(2.2)
    l.fd = l.ag:CreateAnimation("Alpha"); l.fd:SetFromAlpha(1); l.fd:SetToAlpha(0); l.fd:SetStartDelay(1.5); l.fd:SetDuration(.7)
    l.ag:SetScript("OnFinished", function() l:Hide() end)
    lines[nextLine] = l
  end
  l.ag:Stop()
  local x, y = place(); local now = A.Now()
  -- lines that come together stand above each other instead of on top of each other
  if Q.lastAt and now - Q.lastAt < .6 then Q.row = (Q.row or 0) + 1 else Q.row = 0 end; Q.lastAt = now
  if bad then l.t:SetTextColor(1, .1, .1) else l.t:SetTextColor(.1, 1, .1) end
  pcall(l.t.SetFormattedText, l.t, gone and "<%s> fades" or "<%s>", name)
  local _, fsz = l.t:GetFont(); l:ClearAllPoints(); l:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y - Q.row * math.max(26, math.ceil((tonumber(fsz) or 24) * 1.15)))      -- a big font needs more room
  -- 5.0.678: in a fight the game hides which buff it is, so a passive buff that keeps being renewed (Demonic Knowledge) could not be told apart. The game does answer
  -- "does it run out?", as a hidden yes or no that only the screen may use: a buff without an end stays invisible, a timed one shows.
  l.t:SetAlpha(1); if timed ~= nil and l.t.SetAlphaFromBoolean then pcall(l.t.SetAlphaFromBoolean, l.t, timed, 1, 0) end
  l.mv:SetOffset(0, tostring(get("gMode")) == "2" and -170 or 170); l:SetAlpha(1); l:Show(); l.ag:Play()
end
local function isThere(name)
  local live = false
  for id, a in pairs(Q.have) do
    if a.name == name then
      if type(A.Safe(_G.C_UnitAuras.GetAuraDataByAuraInstanceID, "player", id)) == "table" then live = true
      else Q.have[id] = nil end      -- a renewal that is already gone again
    end
  end
  return live
end
local function settle()      -- a moment after the last change: what is really different from before?
  local p, h = Q.pend, Q.hid; Q.pend, Q.hid = {}, nil
  -- names the game hides in some fights can be shown but not compared: only a plain gain or a plain loss is written, never a swap or a burst (a renewal)
  if h then
    local list = #h.add > 0 and h.add or h.rem
    if (#h.add > 0 and (#h.rem > 0 or h.named)) or (#h.rem > 0 and h.named) or #list > 2 then Q.skipped = Q.skipped + #h.add + #h.rem
    else for _, e in ipairs(list) do Q.Say(e[1], list == h.rem, e[2], e[3]) end end
  end
  for name, e in pairs(p) do
    local is = isThere(name)
    if is ~= (Q.state[name] == true) then Q.state[name] = is or nil; if ns.Tracking and ns.Tracking.Quiet and ns.Tracking.Quiet(name) then Q.skipped = Q.skipped + e.n else Q.Say(name, not is, e.bad) end else Q.skipped = Q.skipped + e.n end
  end
end
local function readAll()
  Q.have, Q.state = {}, {}
  local U = _G.C_UnitAuras; if not U.GetAuraDataByIndex then return end
  for _, f in ipairs({ "HELPFUL", "HARMFUL" }) do for i = 1, 60 do
    local a = A.Safe(U.GetAuraDataByIndex, "player", i, f); if type(a) ~= "table" then break end
    if not A.IsSecret(a.name) and not A.IsSecret(a.auraInstanceID) and type(a.name) == "string" and a.auraInstanceID then Q.have[a.auraInstanceID] = { name = a.name, bad = f == "HARMFUL" }; Q.state[a.name] = true end
  end end
end
function Q.OnAura(_, unit, info)
  if A.IsSecret(unit) or unit ~= "player" then return end
  if type(info) ~= "table" or A.IsSecret(info.isFullUpdate) or info.isFullUpdate then readAll(); return end      -- a new list (login, loading screen): no lines for what was already there
  local add, rem = info.addedAuras, info.removedAuraInstanceIDs
  if not (add or rem) then return end
  local any = false
  local function hidden(k, name, bad, timed) Q.hid = Q.hid or { add = {}, rem = {} }; local t = Q.hid[k]; t[#t + 1] = { name, bad, timed }; Q.hidSeen = true; any = true end
  local function mark(name, bad) local e = Q.pend[name]; if not e then e = { n = 0 }; Q.pend[name] = e end; e.n = e.n + 1; e.bad = bad; any = true end
  for _, id in ipairs(rem or {}) do
    if not A.IsSecret(id) then local a = Q.have[id]; if a then if a.hid then hidden("rem", a.hid, a.bad, a.timed); Q.have[id] = nil else mark(a.name, a.bad) end end end
  end
  for _, a in ipairs(add or {}) do
    local id, bad = a.auraInstanceID, not A.IsSecret(a.isHarmful) and a.isHarmful == true
    if id and not A.IsSecret(id) then
      if A.IsSecret(a.name) then local timed = A.Safe(_G.C_UnitAuras.DoesAuraHaveExpirationTime, "player", id); Q.have[id] = { hid = a.name, bad = bad, timed = timed }; hidden("add", a.name, bad, timed)
      elseif type(a.name) == "string" then Q.have[id] = { name = a.name, bad = bad }; mark(a.name, bad) end
    end
  end
  if any and Q.hid and next(Q.pend) then Q.hid.named = true end
  if any then ns.Ev.Coalesce("ctquiet", .15, settle) end
end
-- after a fight with hidden names: read the list again, so the kept names are right
local function afterFight() if Q.hidSeen then Q.hidSeen = nil; ns.Ev.Coalesce("ctquietread", .5, readAll) end end
function Q.Set(on)
  if on == (Q.on or false) then return end
  Q.on = on
  if on then readAll(); ns.Ev.On("UNIT_AURA", "ctquiet", Q.OnAura); ns.Ev.On("PLAYER_ENTERING_WORLD", "ctquiet", readAll); ns.Ev.On("PLAYER_REGEN_ENABLED", "ctquiet", afterFight)
  else ns.Ev.Off("UNIT_AURA", "ctquiet"); ns.Ev.Off("PLAYER_ENTERING_WORLD", "ctquiet"); ns.Ev.Off("PLAYER_REGEN_ENABLED", "ctquiet"); Q.have, Q.state, Q.pend, Q.hid = {}, {}, {}, nil; for _, l in ipairs(lines) do l.ag:Stop(); l:Hide() end end
end

local gSeen = {}
-- a setting may have several possible names across game versions: the first one this client has is used
local function cvOf(g)
  if g.found ~= nil then return g.found or nil end
  local list = type(g.cv) == "table" and g.cv or { g.cv }
  for _, n in ipairs(list) do if getCV(n) ~= nil then g.found = n; return n end end
  g.found = false; return nil
end
-- 5.0.664: the game reads these settings once, when its combat text loads, so switching one off did nothing until the next reload. This switches the matching lines off
-- in the game's own table right away. Only ever off: switched on from here, the game's code would run as add-on code and could stumble over hidden names (on needs a reload).
local function gameOff(cv)
  local T = _G.CombatTextTypeInfo; if type(T) ~= "table" then return end
  for _, i in pairs(T) do if type(i) == "table" and i.cvar == cv and i.show then i.show = nil end end
end
CT.GameShows = function(cv) local T = _G.CombatTextTypeInfo; if type(T) ~= "table" then return nil end for _, i in pairs(T) do if type(i) == "table" and i.cvar == cv and i.show then return true end end return false end
function CT.Apply()
  local quiet = quietWanted(); Q.Set(quiet)
  AzerothMentor5DB.m = AzerothMentor5DB.m or {}
  local d = AzerothMentor5DB.m.combattextGame
  if ns.Modules.IsOn("combattext") and get("gOn") == true then
    d = d or {}; AzerothMentor5DB.m.combattextGame = d
    for _, g in ipairs(GSET) do
      local cv = cvOf(g)
      local cur = cv and getCV(cv)
      if cur ~= nil then
        if d[cv] == nil then d[cv] = cur end
        local v = g.fixed or get(g.key)
        if g.key == "gAuras" and quiet then v = false end      -- Mentor writes these lines itself, without the repeats
        if g.bool then v = v and "1" or "0" else v = tostring(v) end
        if tostring(cur) ~= v then setCV(cv, v) end
        if g.bool and v == "0" then gameOff(cv) end
        gSeen[g.key] = true
      else gSeen[g.key] = false end
    end
  elseif d then
    for _, g in ipairs(GSET) do local cv = cvOf(g); if cv and d[cv] ~= nil then setCV(cv, d[cv]) end end
    AzerothMentor5DB.m.combattextGame = nil
  end
end
function CT.OnLogin() CT.Apply() end
function CT.Status()
  local t = {}
  for _, g in ipairs(GSET) do local cv = cvOf(g); t[#t + 1] = g.key .. "=" .. (cv and (cv .. ":" .. tostring(getCV(cv))) or "not in this client") end
  -- every game setting that looks like floating text, so we can see whether this client has anything for spell icons
  local all, f = {}, _G.ConsoleGetAllCommands
  if f then
    local ok, list = pcall(f)
    if ok and type(list) == "table" then
      for _, c in ipairs(list) do
        local n = type(c) == "table" and c.command or c
        if type(n) == "string" and (n:lower():find("combattext", 1, true) or n:lower():find("worldtext", 1, true) or n:lower():find("floating", 1, true)) then
          all[#all + 1] = n .. "=" .. tostring(getCV(n))
        end
      end
      table.sort(all)
    end
  end
  local gs = CT.GameShows("floatingCombatTextAuras_v2")
  t[#t + 1] = "the game itself writes buff lines right now: " .. (gs == nil and "unknown" or gs and "yes" or "no")
  t[#t + 1] = ("buff lines without repeats: %s (%d written, %d repeats left out this session)"):format(Q.on and "on" or "off", Q.shown, Q.skipped)
  return "game text: " .. (get("gOn") and "on" or "off") .. ", " .. table.concat(t, ", ") .. "\nAll floating-text settings in this client (" .. #all .. "):\n" .. table.concat(all, "\n")
end

-- ---------- preview: sample game-style floating text. Only what the settings turn on is shown, drawn with the chosen size, speed and direction ----------
-- (the game draws the real ones: damage white/yellow, crits larger with "!", healing green, misses and auras as words)
local PV = {
  { key = "gDmg", txt = "2450", col = "ffffff" }, { key = "gDmg", txt = "6120!", col = "ffd100", big = true },
  { key = "gHeal", txt = "+1830", col = "40ff40" }, { key = "gDot", txt = "310", col = "ffa0a0" },
  { key = "gPetMelee", txt = "95", col = "e0e0a0" }, { key = "gPetSpell", txt = "220", col = "e0a0ff" },
  { key = "gMiss", txt = "Miss", col = "ffffff" }, { key = "gAuras", txt = "+Battle Shout", col = "ffff80" }, { key = "gMana", txt = "Low Mana", col = "ff6060" },
}
local pvFs = {}
local function pvDraw(p)
  p:Box(0, 0, 320, 150, .04, .06, .04, .9)
  p:Text(8, 4, get("gOn") and "Sample of your settings" or "Restyle is off: the game's own look", .55, .55, .6)
end
local function pvTick()
  local P = ns.Preview
  local body = P and P.Body("combattext")
  if not body then ns.Sched.Stop("combattext.preview"); for _, fs in ipairs(pvFs) do fs:Hide() end return end
  local scale, grav, mode = math.max(.5, num("gScale")), num("gGravity"), tostring(get("gMode"))
  if get("gClassic") then mode = "1" end   -- the classic look always rises
  local secs = grav > 0 and 2.2 / grav or 1e9; local now = A.Now()
  local shown = {}
  for _, e in ipairs(PV) do if get(e.key) then shown[#shown + 1] = e end end
  local n = #shown
  for i = 1, math.max(n, #pvFs) do
    local e, fs = shown[i], pvFs[i]
    if not e then if fs then fs:Hide() end
    else
      if not fs then fs = body:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); pvFs[i] = fs end
      if fs:GetParent() ~= body then fs:SetParent(body) end
      pcall(fs.SetFont, fs, "Fonts\\FRIZQT__.TTF", math.floor(8 * scale * (e.big and 1.4 or 1) + .5), "OUTLINE")
      fs:SetText("|cff" .. e.col .. e.txt .. "|r")
      local ph = grav > 0 and ((now / secs) + (i - 1) / n) % 1 or (i - 1) / n
      local dy = 90 * ph; if mode == "2" then dy = 90 - dy end
      local dx = mode == "3" and (i % 2 == 0 and 1 or -1) * 40 * math.sin(ph * math.pi / 2) or 0
      local col = (i - 1) % 3
      fs:ClearAllPoints(); fs:SetPoint("TOPLEFT", body, "TOPLEFT", 14 + col * 100 + dx, -(130 - dy))
      fs:SetAlpha(ph < .6 and 1 or math.max(0, 1 - (ph - .6) / .4)); fs:Show()
    end
  end
end
function CT.Preview()
  ns.Preview.Show("combattext", "Combat text preview", pvDraw)
  ns.Sched.Every("combattext.preview", .033, pvTick)
end

S.Define("combattext", {
  { key = "gOn", default = false, kind = "check", label = "Restyle", tip = "The game draws the floating numbers (your own damage is always right) and Mentor restyles them with the settings here. Turning it off puts the game's old settings back. A setting this client doesn't have is skipped.", tab = "Style", preview = true },
  { key = "gDmg", default = true, kind = "check", label = "Damage", tip = "The game's floating damage numbers.", tab = "Style", preview = true },
  { key = "gHeal", default = true, kind = "check", label = "Healing", tip = "The game's floating healing numbers.", tab = "Style", preview = true },
  { key = "gDot", default = true, kind = "check", label = "Over time", tip = "Floating numbers for damage and healing over time (your DoTs).", tab = "Style", preview = true },
  { key = "gPetMelee", default = false, kind = "check", label = "Pet melee", tip = "Floating numbers for your pet's melee hits.", tab = "Style", preview = true },
  { key = "gPetSpell", default = false, kind = "check", label = "Pet spells", tip = "Floating numbers for your pet's spell damage.", tab = "Style", preview = true },
  { key = "gMiss", default = false, kind = "check", label = "Misses", tip = "Dodge, parry and miss words.", tab = "Style", preview = true },
  { key = "gAuras", default = false, kind = "check", label = "Auras", tip = "Floating names when you gain or lose a buff or debuff.", tab = "Style", preview = true },
  { key = "gQuiet", default = true, kind = "check", label = "Skip repeats", tip = "Goes with Auras. Some buffs are renewed by the game every few seconds (Demonic Knowledge) and each renewal wrote two lines. On: a line only when a buff really comes or goes; Mentor writes these lines in the same place. Off: the game's own buff lines, repeats included (from the next reload).", tab = "Style", preview = true },
  { key = "gMana", default = true, kind = "check", label = "Low warning", tip = "The game's low mana / health words.", tab = "Style", preview = true },
  { key = "gClassic", default = false, kind = "check", label = "Classic", tip = "The older look: numbers rise from the target.", tab = "Style", preview = true },
  { key = "gScale", default = 1.5, kind = "slider", min = .5, max = 4, step = .1, label = "Size", tip = "How big the game's numbers are.", tab = "Style", preview = true },
  { key = "gGravity", default = 1, kind = "slider", min = 0, max = 3, step = .1, label = "Speed", tip = "How fast numbers fall or rise. 0 holds them still.", tab = "Style", preview = true },
  { key = "gMode", default = "1", kind = "choice", choices = { { "1", "Rise" }, { "2", "Fall" }, { "3", "Arc" } }, label = "Direction", tip = "The way the game's numbers move.", tab = "Style", preview = true },
})
S.OnChange("combattext", "combattext", function() CT.Apply() end)
ns.Mark("Combat/CombatText")

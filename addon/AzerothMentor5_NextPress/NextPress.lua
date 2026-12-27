-- NextPress (5.0): the icon that shows the next spell. Display only: it never casts, targets or presses anything.
-- Ported from the 4.6 NextPress engine (Engine, API, Profiles, Display, Health, Heal files are the 4.6 code with the saved settings moved into Mentor's storage and
-- WoW Forever as the only game). The game's events come through Mentor's one dispatcher; the 10-per-second update loop exists only while the module is on.
local ns = AzerothMentor5NS
local NP = ns.NP
local API, Pr, E, D, H, Bugs = NP.API, NP.Profiles, NP.Engine, NP.Display, NP.Health, NP.Bugs
local N = {}
ns.NextPress = N
local S = ns.Settings

local dirtySpells, dirtyKeys, noted, started = true, true, false, false

-- ===== Visibility =====
local function shouldShow()
  if NP.preview then return true end
  if not Pr.ClassData() then return false end
  if UnitIsDeadOrGhost("player") then return false end
  if C_PetBattles and C_PetBattles.IsInBattle and C_PetBattles.IsInBattle() then return false end
  local w = NP.db.display.showWhen
  if w == "combat" then return API.InCombat() end
  if w == "target" then return API.EnemyTarget() ~= false end
  return true
end

-- ===== Update loop (the 4.6 tick) =====
local function tick()
  if dirtySpells then dirtySpells = false; API.ScanBook(); E.Invalidate(); dirtyKeys = true end
  if dirtyKeys then dirtyKeys = false; API.RebuildKeys() end
  local hctx = E.Context()
  if Pr.ClassData() then NP.Heal.Update(hctx) end
  if not shouldShow() then D.SetShown(false); return end
  D.SetShown(true)
  D.SetCombatAlpha(API.InCombat() == true)
  D.HideLegacy()
  local d = NP.db.display
  local ctx = E.Context()
  local n = 1 + (d.showNext and (1 + (d.showQueue and d.queueCount or 0)) or 0)
  local picks = Pr.ClassData() and E.Decide(n, ctx) or {}
  -- no enemy target: show what you would open with (dimmed, "No target"), so the icon never vanishes between pulls. Self buffs that are due still come first.
  if Pr.ClassData() and ctx.enemy == false and d.showOpener ~= false then
    local own = picks
    ctx.pretendTarget = true
    local pull = E.Decide(n, ctx)
    ctx.pretendTarget = nil
    local seen, merged = N.mSeen, N.mList   -- AM-PERF: two scratch tables instead of two new ones on every tick between pulls
    wipe(seen); for i = #merged, 1, -1 do merged[i] = nil end
    for _, p in ipairs(own) do merged[#merged + 1] = p; seen[p.spell or p.item] = true end
    for _, p in ipairs(pull) do
      if #merged >= n then break end
      if not seen[p.spell or p.item] then p.noTarget = true; merged[#merged + 1] = p; seen[p.spell or p.item] = true end
    end
    picks = merged
  end
  -- still nothing while fighting a target (low rage, dying mob, everything on cooldown): show your auto attack instead of hiding the icon
  if #picks == 0 and ctx.enemy and Pr.ClassData() then
    ctx.ignoreCD = true
    local nxt = E.Decide(1, ctx)
    ctx.ignoreCD = nil
    if nxt[1] and not nxt[1].oom then nxt[1].waiting = nil; picks = nxt end
  end
  if #picks == 0 and ctx.enemy and d.showAttack ~= false then
    for _, nm in ipairs(N.ATTACK) do
      if API.Known(nm) then local a = N.attackPick; a[1].spell, a[1].waiting, a[1].oom, a[1].oor = nm, true, nil, nil; picks = a; break end
    end
  end
  D.Render(picks, NP.preview)
  H.Update(D.defE, D.defH, ctx)
end

N.mSeen, N.mList, N.ATTACK, N.attackPick = {}, {}, { "Attack", "Auto Attack" }, { { src = "list" } }
local driver, acc = nil, 0
local function onUpdate(_, e)
  acc = acc + e
  -- out of combat the icon refreshes 5 times a second; with nothing attackable or healable targeted, 2 a second are plenty
  local step = 0.2
  if NP.preview or (InCombatLockdown and InCombatLockdown()) then step = 0.1
  elseif not (UnitExists("target") and (UnitCanAttack("player", "target") or (UnitIsPlayer("target") and UnitCanAssist("player", "target")))) then step = 0.5 end
  if acc < step or not NP.db or not NP.ready then return end
  acc = 0
  if not ns.Modules.IsOn("nextpress") then D.SetShown(false); N.Pause(); return end   -- switched off: the loop stops until it is switched on again
  NP.Safe("update", tick)
end

-- ===== Events (through Mentor's dispatcher) =====
local SPELL_EVENTS = { "SPELLS_CHANGED", "LEARNED_SPELL_IN_TAB", "PLAYER_TALENT_UPDATE", "CHARACTER_POINTS_CHANGED", "ACTIVE_PLAYER_SPECIALIZATION_CHANGED", "PLAYER_SPECIALIZATION_CHANGED", "TRAIT_CONFIG_UPDATED" }
local KEY_EVENTS = { "ACTIONBAR_SLOT_CHANGED", "UPDATE_BINDINGS", "ACTIONBAR_PAGE_CHANGED", "UPDATE_BONUS_ACTIONBAR", "UPDATE_MACROS", "UPDATE_SHAPESHIFT_FORM" }
local function hook()
  local On = ns.Ev.On
  for _, e in ipairs(SPELL_EVENTS) do On(e, "np", function() dirtySpells = true end) end
  for _, e in ipairs(KEY_EVENTS) do On(e, "np", function(ev) dirtyKeys = true; if ev == "UPDATE_SHAPESHIFT_FORM" then E.Invalidate() end end) end
  On("PLAYER_ENTERING_WORLD", "np", function()
    dirtySpells = true
    API.worldAt = GetTime()    -- buff rows wait a few seconds for the client to send your auras
    if not noted and NP.ready then noted = true; if not Pr.ClassData() then ns.Log("NextPress: no rotation data for your class yet") end end
  end)
  On("PLAYER_DEAD", "np", function() API.ForgetBuffs() end)   -- buffs drop when you die
  ns.Ev.OnUnit("UNIT_SPELLCAST_SUCCEEDED", "player", "np", function(_, _, _, spellID) API.CastStop(); API.ReadyReset(); E.OnCast(spellID) end)
  -- the cast in flight: a damage-over-time or buff with a cast time is not asked for again while you are still casting it
  ns.Ev.OnUnit("UNIT_SPELLCAST_START", "player", "np", function(_, _, _, spellID) API.CastStart(spellID) end)
  ns.Ev.OnUnit("UNIT_SPELLCAST_STOP", "player", "np", function() API.CastStop() end)
  On("SPELL_UPDATE_COOLDOWN", "np", function() API.ReadyReset() end)
  On("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", "np", function(_, id) id = NP.num(id); if id then API.glow[id] = true end end)
  On("SPELL_ACTIVATION_OVERLAY_GLOW_HIDE", "np", function(_, id) id = NP.num(id); if id then API.glow[id] = nil end end)
  On("PLAYER_TARGET_CHANGED", "np", function() if not pcall(API.TargetChanged) then API.serialMax = (API.serialMax or 0) + 1; API.targetSerial = API.serialMax end; if NP.Display and NP.Display.NoteTarget then NP.Display.NoteTarget() end end)
  On("UI_ERROR_MESSAGE", "np", function(_, a1, a2)
    local msg = (type(a2) == "string" and not NP.secret(a2)) and a2 or ((type(a1) == "string" and not NP.secret(a1)) and a1 or nil)
    if msg and (msg == _G.SPELL_FAILED_NOT_BEHIND or msg == _G.ERR_NOT_BEHIND_TARGET) then API.notBehindUntil = GetTime() + 4 end
  end)
end

-- the Mentor settings write into the NextPress display settings (one place the engine reads from)
local MAP = { moveMark = "moveMark", showWhen = "showWhen", scale = "scale", alpha = "alpha", locked = "locked", showQueue = "showQueue", queueCount = "queueCount", showKey = "showKey", showDef = "showDef", iconSize = "iconSize", showOpener = "showOpener", showWhy = "showWhy", whyMode = "whyMode", showTargetNote = "showTargetNote", textSide = "textSide", swapMark = "swapMark" }
local function sync()
  if not NP.db then return end
  local d = NP.db.display
  for k, f in pairs(MAP) do local v = S.Get("nextpress", k); if v ~= nil then d[f] = v end end
  NP.db.rotation.useCDs = S.Get("nextpress", "useCDs") ~= false
  NP.db.rotation.autoAoe = S.Get("nextpress", "autoAoe") ~= false; NP.db.rotation.aoeCount = S.Get("nextpress", "aoeCount")
  NP.db.rotation.switchHint = S.Get("nextpress", "switchHint") ~= false
  NP.db.rotation.switchTrack = S.Get("nextpress", "switchTrack") ~= false; NP.db.rotation.switchRefresh = S.Get("nextpress", "switchRefresh")
  NP.db.rotation.saveMana = S.Get("nextpress", "saveMana") ~= false
  NP.db.rotation.wand = S.Get("nextpress", "wand") or "low"
  NP.db.rotation.saveAt = S.Get("nextpress", "saveAt"); NP.db.rotation.saveCost = S.Get("nextpress", "saveCost")
  NP.db.heal.enabled = S.Get("nextpress", "heal") ~= false
  NP.db.health.pro = S.Get("nextpress", "pro") ~= false; NP.db.health.packN = S.Get("nextpress", "packN"); NP.db.health.packHp = S.Get("nextpress", "packHp")   -- 5.0.392
  do   -- the Heals look settings (Heals tab) write into the heal list's own settings
    local h = NP.db.heal
    h.showTitle = S.Get("nextpress", "hlTitle"); h.showName = S.Get("nextpress", "hlName"); h.showInfo = S.Get("nextpress", "hlInfo"); h.showHp = S.Get("nextpress", "hlHp")
    h.iconKey = S.Get("nextpress", "hlKey"); h.border = S.Get("nextpress", "hlBorder"); h.classNames = S.Get("nextpress", "hlClass")
    h.size = S.Get("nextpress", "hlSize"); h.font = S.Get("nextpress", "hlFont"); h.infoFont = S.Get("nextpress", "hlInfoFont"); h.rows = S.Get("nextpress", "hlRows")
    h.scale = S.Get("nextpress", "hlScale"); h.alpha = S.Get("nextpress", "hlAlpha"); h.onlyCombat = S.Get("nextpress", "hlCombat")
    h.cBorder = S.Get("nextpress", "hlcBorder"); h.cEmerg = S.Get("nextpress", "hlcEmerg"); h.cInfo = S.Get("nextpress", "hlcInfo"); h.cName = S.Get("nextpress", "hlcName")
  end
  NP.db.health.enabled = S.Get("nextpress", "health") ~= false
  NP.db.minimap.hide = S.Get("nextpress", "minimap") == false
  NP.Minimap.Create(); NP.Minimap.Refresh()
  D.ApplyLayout()
end
S.OnChange("nextpress", "np", sync)
ns.Ev.On("PLAYER_ENTERING_WORLD", "np_wake", function() if started and ns.Modules.IsOn("nextpress") then N.Start() end end)

function N.Pause() if driver then driver:SetScript("OnUpdate", nil) end end
function N.Start()
  if started then if driver and not driver:GetScript("OnUpdate") then driver:SetScript("OnUpdate", onUpdate) end return end
  started = true
  Pr.Init(); Bugs.Flush()
  hook()
  if NP.Sense then NP.Safe("exact", NP.Sense.Hook) end
  sync()
  driver = driver or CreateFrame("Frame"); driver:SetScript("OnUpdate", onUpdate)
  NP.ready = true
end
function N.OnLogin() N.Start() end
function N.OnEvent() end

-- the icon with sample picks for a few seconds, so the look settings can be judged without a fight
function N.Preview()
  N.Start(); NP.preview = true
  if ns.Sched then ns.Sched.After(8, function() NP.preview = false end) end
end
function N.Open() ns.Shell.OpenModule("nextpress") end
function N.Editor() N.Start(); NP.Editor.Open() end
function N.Toggle(name)
  N.Start()
  if name == "aoe" then NP.char.aoe = not NP.char.aoe; return "AoE mode: " .. (NP.char.aoe and "on" or "off") end
  if name == "cds" then local v = not (S.Get("nextpress", "useCDs") ~= false); S.Set("nextpress", "useCDs", not v and false or true); return "Major cooldowns: " .. (NP.db.rotation.useCDs and "on" or "off") end
end
-- 5.0.704 Spec: which list NextPress follows, for this character. Auto goes by your talent points, so a few points in a tank tree give the tank list (and less damage)
local sw
function N.Spec()
  N.Start(); ns.Load("ui")
  if not sw then
    sw = ns.Window.New({ key = "npspec", title = "Spec", w = 340, h = 170 }); sw.v = ns.View.New(sw.body, 316)
    function sw:Draw()
      local v, ch, role = self.v:Begin(316), { { "auto", "Auto" } }, { TANK = "Tank", HEALER = "Healer", DPS = "Damage" }
      for _, x in ipairs(Pr.Specs()) do ch[#ch + 1] = { x.key, x.name .. (role[x.role] and ("  (" .. role[x.role] .. ")") or "") } end
      v:Dropdown("Spec", Pr.Override() or "auto", ch, function(k) Pr.SetOverride(k); E.Invalidate(); self:Draw() end, "The spell list NextPress suggests from. Only for this character.")
      local now = Pr.ActiveSpec(); v:Text("Now: " .. Pr.ActiveSpecName() .. (now and role[now.role] and (", " .. role[now.role]) or ""))
      v:Text("Auto goes by your talent points. With most points in a tank tree it suggests the tank list, which does less damage.", true)
      v:End()
    end
  end
  sw:Show(); sw:Raise(); sw:Draw()
end
function N.Slash(msg)
  N.Start()
  local cmd, rest = (msg or ""):match("^(%S*)%s*(.-)$"); cmd = (cmd or ""):lower()
  if cmd == "aoe" or cmd == "cds" then ns.TestWin.Copy(N.Toggle(cmd))
  elseif cmd == "spec" then
    if rest == "" then
      local keys = { "auto" }; for _, s in ipairs(Pr.Specs()) do keys[#keys + 1] = s.key .. "=" .. s.name end
      ns.TestWin.Copy("profiles: " .. table.concat(keys, ", ") .. "\nnow: " .. Pr.ActiveSpecName())
    elseif rest == "auto" or Pr.SpecByKey(rest) then Pr.SetOverride(rest); E.Invalidate(); ns.TestWin.Copy("profile: " .. Pr.ActiveSpecName())
    else ns.TestWin.Copy("unknown profile. /am5 np spec lists them.") end
  elseif cmd == "edit" or cmd == "rotation" then NP.Editor.Open()
  elseif cmd == "why" then ns.TestWin.Copy(N.Status())
  elseif cmd == "bind" then
    local spell, key = rest:match("^(.-)%s+(%S+)$")
    if spell and spell ~= "" then
      if key:lower() == "clear" then NP.db.binds[spell] = nil else NP.db.binds[spell] = key:upper() end
      ns.TestWin.Copy("key text for " .. spell .. " = " .. (NP.db.binds[spell] or "(automatic)"))
    else ns.TestWin.Copy("/am5 np bind <spell name> <key>   or   /am5 np bind <spell name> clear") end
  elseif cmd == "reset" then Pr.ResetDisplay(); D.ApplyLayout(); ns.TestWin.Copy("NextPress look reset to defaults (rotations kept).")
  else ns.TestWin.Copy("/am5 np aoe | cds | edit | spec [key|auto] | why | bind <spell> <key> | reset") end
end

-- what the engine can read and why it picked what it did (the "NextPress check" report)
local function yn(v) if v == nil then return "HIDDEN" end return tostring(v) end
function N.Status()
  N.Start()
  local L = {}
  local function add(s) L[#L + 1] = s end
  local nKnown = 0; for _ in pairs(API.known) do nKnown = nKnown + 1 end
  local nKeys = 0; for _ in pairs(API.keyByName) do nKeys = nKeys + 1 end
  add(("NextPress for %s | class data: %s"):format(NP.FLAVOR_NAME, Pr.ClassData() and "yes" or "NONE for this class"))
  add(("spec: detected=%s override=%s active=%s | custom list: %s | known spells %d | keybinds %d"):format(tostring(Pr.DetectSpecKey()), tostring(Pr.Override()), tostring(Pr.ActiveSpecKey()), tostring(Pr.IsCustom(Pr.ActiveSpecKey())), nKnown, nKeys))
  add(("combat=%s enemyTarget=%s aurasReadable=%s healthPct=%s targetHealth=%s mana%%=%s rage=%s energy=%s combo=%s"):format(
    yn(API.InCombat()), yn(API.EnemyTarget()), yn(API.AurasReadable()), yn(API.HealthPct("player")), yn(API.HealthPct("target")), yn(API.PowerPct("MANA")), yn(API.Power("RAGE")), yn(API.Power("ENERGY")), yn(API.Combo())))
  do   -- what stands in for the hidden numbers: mana and combo points worked out from your casts, and the range each power must be in (from which of your spells are usable)
    local function rng(kind) local lo, hi = API.PowerBounds(kind); if not lo and not hi then return "?" end return (lo and tostring(lo) or "0") .. " to " .. (hi and ("under " .. hi) or "?") end
    add(("estimates: mana %s | combo %s | bounds mana %s, rage %s, energy %s | casting now %s"):format(API.manaEstimated and "estimated" or "read", API.comboEstimated and "counted from casts" or "read",
      rng("MANA"), rng("RAGE"), rng("ENERGY"), tostring(API.castName or "nothing")))
  end
  if NP.Sense then local x = NP.Sense.Report(); if x then add(x) end end
  local glows = 0; for _ in pairs(API.glow) do glows = glows + 1 end
  add(("heal helper=%s (enabled=%s, heals known=%s)%s"):format(tostring(NP.Heal.mode), tostring(NP.db.heal.enabled), tostring(NP.Heal.HasHeals()), NP.Heal.error and (" " .. NP.Heal.error) or ""))
  add(("casts readable=%s | glowing now=%d | health watcher=%s %s | AoE=%s cds=%s"):format(yn(API.castReadable), glows, tostring(H.mode), H.curveError and ("(" .. H.curveError .. ")") or "", tostring(NP.char.aoe), tostring(NP.db.rotation.useCDs)))
  local why = {}
  local ok, picks = pcall(E.Decide, 99, nil, why)
  local rules = Pr.RulesLive()
  for i, r in ipairs(rules) do
    local s = r.spell or "item"
    local extra = ""
    if r.spell and r.spell ~= "@blizzard" then
      extra = (" known=%s ready=%s usable=%s nopower=%s range=%s key=%s"):format(tostring(API.Known(r.spell)), yn(API.Ready(r.spell)), yn(API.Usable(r.spell)), yn(API.NoPower(r.spell)), yn(API.InRange(r.spell)), tostring(API.Key(r.spell)))
    end
    add(("%2d. %-26s %-18s%s"):format(i, s, tostring(why[i] or "-"), extra))
    if i >= 30 then add("..."); break end
  end
  if ok and picks[1] then add("showing: " .. tostring(picks[1].spell or picks[1].item) .. (picks[2] and (" > " .. tostring(picks[2].spell or picks[2].item)) or "")) end
  if #(Bugs.Count and { Bugs.Count() } or {}) > 0 and Bugs.Count() > 0 then add(""); add(Bugs.Report(false)) end
  return table.concat(L, "\n")
end

S.Define("nextpress", {
  { key = "showWhen", default = "combat", kind = "choice", label = "Show the icon", tip = "When the icon is visible: only in a fight, whenever you have an enemy targeted, or always.", choices = { { "combat", "In combat" }, { "target", "With a target" }, { "always", "Always" } }, tab = "Show", preview = true },
  { key = "locked", default = false, kind = "check", label = "Lock the icon", tip = "Stops the icon from being dragged. Unlocked: drag it where you want it.", tab = "Show" },
  { key = "showQueue", default = true, kind = "check", label = "Queue", tip = "Show the spells after the next one. A short queue of what comes after the spell to press now.", tab = "Show", preview = true },
  { key = "queueCount", default = 2, kind = "slider", min = 1, max = 4, step = 1, label = "Queue length", tip = "How many following spells are shown after the next one.", tab = "Show", preview = true },
  { key = "showTargetNote", default = true, kind = "check", label = "Target notice", tip = "When you change target in a fight, the line under the icon says for a few seconds whether the new enemy already has your damage-over-time or what it still needs.", tab = "Show", preview = true },
  { key = "textSide", default = "below", kind = "choice", label = "Text position", tip = "Where the spell name, Why line and target notice go: under the icon, or at the left or right side of it. Right puts them after the last queue icon.", choices = { { "below", "Below" }, { "left", "Left" }, { "right", "Right" } }, tab = "Look", preview = true },
  { key = "whyMode", default = "card", kind = "choice", label = "Why detail", tip = "Card: the full lesson (below) goes in its own small card and the icon keeps one short line. Teach: the reason in plain words with the rule behind it (why a damage-over-time is recast just before it ends, what a proc does), what was skipped above this press and why, then the next presses. Short: one line.", choices = { { "card", "Card" }, { "teach", "Under icon" }, { "short", "Short" } }, tab = "Show", preview = true },
  { key = "showWhy", default = true, kind = "check", label = "Why line", tip = "One line under the icon: why this spell is first, then the order of the next ones.", tab = "Show", preview = true },
  { key = "showOpener", default = true, kind = "check", label = "Opener", tip = "Show the opener with no target. With nothing targeted the icon shows, dimmed, what you would open with, so it never vanishes between pulls.", tab = "Show", preview = true },
  { key = "moveMark", default = true, kind = "check", label = "Instant mark", tip = "A green border and a small M (moving) mark on the main and Next icon when that spell is instant, so you can cast it while moving. Spells with a cast time keep the normal border.", tab = "Look", preview = true },
  { key = "scale", default = 1, kind = "slider", min = 0.5, max = 2.5, step = 0.1, label = "Icon scale", tip = "Makes the whole icon row bigger or smaller.", tab = "Look", preview = true },
  { key = "alpha", default = 1, kind = "slider", min = 0.2, max = 1, step = 0.05, label = "Icon opacity", tip = "How see-through the icon is.", tab = "Look", preview = true },
  { key = "showKey", default = true, kind = "check", label = "Key", tip = "Show the key to press. Writes your action-bar key on the icon.", tab = "Look", preview = true },
  { key = "showDef", default = true, kind = "check", label = "Defensive icon", tip = "Show the defensive icon. The extra icon that appears when a defensive or heal is the right press.", tab = "Look", preview = true },
  { key = "minimap", default = true, kind = "check", label = "Minimap button", tip = "A button on the minimap: click for the rotation editor, right-click for AoE mode. Drag it round the edge.", tab = "Show" },
  { key = "swapMark", default = "both", kind = "choice", label = "Swap mark", tip = "When the icon says Switch target, a mark shows inside the main button: an arrow, the word SWITCH, both, or nothing.", choices = { { "both", "Arrow and text" }, { "icon", "Arrow" }, { "text", "Text" }, { "off", "Off" } }, tab = "Rotation", preview = true },
  { key = "switchHint", default = true, kind = "check", label = "Switch target", tip = "When your damage-over-time spells are already on your target and another enemy in the fight does not have them, the icon says Switch target and which spell. Reads the nameplates, so it needs enemy nameplates on.", tab = "Rotation" },
  { key = "switchTrack", default = true, kind = "check", label = "Track DoTs", tip = "Remember each enemy's damage-over-time. In a fight the game hides what is on the other enemies, so Mentor remembers every enemy you put a damage-over-time on (by your own casts) and only says Switch target when another enemy in the fight really lacks it, or its timer is about to run out. Off: any other enemy counts as lacking it.", tab = "Rotation", preview = true },
  { key = "switchRefresh", default = 3, kind = "slider", min = 0, max = 8, step = 1, label = "Switch at", tip = "Switch when it has this many seconds left. A damage-over-time on another enemy with this many seconds or fewer left counts as running out, and the icon says Switch target. 0 = only when it is missing.", tab = "Rotation", preview = true },
  { key = "autoAoe", default = true, kind = "check", label = "Auto area", tip = "Area spells by themselves. When 3 or more enemies that are in the fight stand on your nameplates, area spells (Rain of Fire, Hellfire, Blizzard ...) are suggested without turning AoE mode on by hand. Reads the nameplates, so it needs enemy nameplates on.", tab = "Rotation" },
  { key = "aoeCount", default = 3, kind = "slider", min = 2, max = 6, step = 1, label = "Area from", tip = "Enemies for area spells. How many enemies in the fight make the area spells appear.", tab = "Rotation" },
  { key = "useCDs", default = true, kind = "check", label = "Use major cooldowns", tip = "Include your big cooldowns in the picks. Off keeps them out of the rotation.", tab = "Rotation" },
  { key = "wand", default = "low", kind = "choice", label = "Wand", choices = { { "low", "Low mana" }, { "always", "Always" }, { "never", "Never" } }, tip = "When the icon may offer your wand instead of a spell while you level. Low mana: only when you play alone and mana is low; never in a group while you can still cast.", tab = "Mana" },
  { key = "saveMana", default = true, kind = "check", label = "Save mana", tip = "Save mana when it runs low. When your mana gets low (10 points higher in a group), expensive damage spells are left out of the picks so you do not run dry. Your filler spell, heals, buffs, procs and the mana-restoring spells (Life Tap, Evocation, wand) stay. Mana is hidden in a fight, so Mentor estimates it from the last reading and what you have cast since.", tab = "Mana" },
  { key = "saveAt", default = 35, kind = "slider", min = 10, max = 70, step = 5, label = "Save below", tip = "Start saving below (%). Mana level where the expensive spells drop out. In a group it starts 10 points higher.", tab = "Mana" },
  { key = "saveCost", default = 6, kind = "slider", min = 2, max = 25, step = 1, label = "Expensive at", tip = "A spell is expensive from (% of mana). Only spells that cost at least this much of your full mana are left out while saving.", tab = "Mana" },
  { key = "health", default = true, kind = "check", label = "Low health", tip = "Low-health defensive and heal. Shows the best ready defensive or heal when your health is low.", tab = "Rotation" },
  { key = "pro", default = true, kind = "check", label = "Pro calls", tip = "Calls the move a top player would make in two situations a health bar cannot see: too many enemies on you (a defence, crowd control or escape while your health is getting low) and your mana running out in a fight (potion, Life Tap, Evocation ...). Shown on the same extra icon as the defensive.", tab = "Rotation" },
  { key = "packN", default = 3, kind = "slider", min = 2, max = 6, step = 1, label = "Pro enemies", tip = "Enemies for a pro call. How many enemies in the fight make the 'too many enemies' call possible.", tab = "Rotation" },
  { key = "packHp", default = 60, kind = "slider", min = 30, max = 90, step = 5, label = "Pro health", tip = "Pro call below health (%). With enough enemies on you, the call shows once your health is under this. The emergency level stays separate.", tab = "Rotation" },
  { key = "heal", default = true, kind = "check", label = "Healer helper", tip = "For healing classes: a small list of who needs which heal.", tab = "Rotation" },
  -- the heal list's look
  { key = "hlTitle", default = true, kind = "check", label = "Heals title", tip = "The 'Heals (drag)' text above the list. It only shows while the add-on is unlocked.", tab = "Heals", preview = true },
  { key = "hlName", default = true, kind = "check", label = "Player names", tip = "The name of the player who needs the heal.", tab = "Heals", preview = true },
  { key = "hlInfo", default = true, kind = "check", label = "Info line", tip = "The line under the name: health, what to do, which key.", tab = "Heals", preview = true },
  { key = "hlHp", default = true, kind = "check", label = "Health percent", tip = "Their health in the info line (only where the game lets add-ons read it).", tab = "Heals", preview = true },
  { key = "hlKey", default = true, kind = "check", label = "Key on the icon", tip = "Your action-bar key on the heal icon.", tab = "Heals", preview = true },
  { key = "hlBorder", default = true, kind = "check", label = "Icon border", tip = "The coloured frame around each heal icon.", tab = "Heals", preview = true },
  { key = "hlClass", default = true, kind = "check", label = "Class colours", tip = "Class-coloured names. Colours each name by the player's class. Off uses the Name colour below.", tab = "Heals", preview = true },
  { key = "hlCombat", default = false, kind = "check", label = "Only in combat", tip = "Hides the heal list out of combat.", tab = "Heals" },
  { key = "hlSize", default = 30, kind = "slider", min = 16, max = 80, step = 2, label = "Icon size", tip = "How big each heal icon is.", tab = "Heals", preview = true },
  { key = "hlFont", default = 12, kind = "slider", min = 8, max = 28, step = 1, label = "Name size", tip = "The size of the names and the title.", tab = "Heals", preview = true },
  { key = "hlInfoFont", default = 10, kind = "slider", min = 7, max = 24, step = 1, label = "Info size", tip = "The size of the info line.", tab = "Heals", preview = true },
  { key = "hlRows", default = 5, kind = "slider", min = 1, max = 7, step = 1, label = "Players shown", tip = "How many players can be listed at once.", tab = "Heals" },
  { key = "hlScale", default = 1, kind = "slider", min = 0.5, max = 2.5, step = 0.1, label = "Scale", tip = "Makes the whole heal list bigger or smaller.", tab = "Heals", preview = true },
  { key = "hlAlpha", default = 1, kind = "slider", min = 0.2, max = 1, step = 0.05, label = "Opacity", tip = "How see-through the heal list is.", tab = "Heals", preview = true },
  { key = "hlcBorder", default = { 0.3, 1, 0.4 }, kind = "color", label = "Border colour", tip = "The icon frame and the title colour.", tab = "Heals", preview = true },
  { key = "hlcEmerg", default = { 1, 0.2, 0.2 }, kind = "color", label = "Emergency colour", tip = "The icon frame when the player is in the emergency range.", tab = "Heals", preview = true },
  { key = "hlcInfo", default = { 0.8, 0.8, 0.8 }, kind = "color", label = "Info colour", tip = "The colour of the info line.", tab = "Heals", preview = true },
  { key = "hlcName", default = { 1, 1, 1 }, kind = "color", label = "Name colour", tip = "The colour of the names when class colours are off.", tab = "Heals", preview = true },
  (ns.DevMode and ns.DevMode()) and { key = "exact", default = true, kind = "check", label = "Exact", tip = "Dev mode only. Reads your mana, energy or rage, your health and the target's health in a fight, in steps of 5%, so Life Tap, finishing spells and short-lived targets are judged on real numbers. Off: NextPress works them out from your casts.", tab = "Rotation" } or nil,
})
ns.Mark("NextPress/NextPress")

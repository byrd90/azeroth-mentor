-- Setup (rebuilt for 5.0 from the 4.6 Setup): a short guide that goes through Mentor one area at a time. For each area it lists the modules that apply to YOUR character with an On/Off
-- tick, and the module's own options beside it. Module On/Off picks are a draft: NOTHING is switched until you press "Save my choices" on the last step, where every change is listed.
-- Leave any time: the step and the draft are kept (also over a /reload). Restart from step 1 with Start over or /am5 setup.
-- Differs from 4.6: 4.6 chose among its own settings (text size, colours, NPC icon types ...); 5.0's options are per module, so the options pane applies at once (live preview), only
-- the module On/Off ticks wait for Save. No step turns on anything that acts for you (selling, repairs, quests, chat posts): those are in "Things Mentor can do by itself".
local ns = AzerothMentor5NS
local St = {}
ns.Setup = St
local W, S, M = ns.Window, ns.Settings, ns.Modules
local function visible() local l = {}; for _, k in ipairs(M.list) do if not M.Get(k).hidden then l[#l + 1] = k end end return l end   -- built-in modules (the 4.6 notice) are not offered here, so a preset cannot switch them off
local win
local AREA_LABEL = { combat = "Combat", world = "World", gear = "Gear", items = "Bags and items", profs = "Professions", me = "Me", party = "Party", qol = "Quality of life", tools = "Tools", learn = "Learn" }
local AREA_ORDER = { "combat", "gear", "items", "world", "profs", "me", "party", "qol", "tools", "learn" }
-- the "basics" starting point: the long-established modules; the newer helpers stay off until you tick them
local BASICS = { items = 1, gear = 1, loot = 1, world = 1, places = 1, checks = 1, combat = 1, history = 1, talents = 1, professions = 1, trainer = 1, mail = 1, keys = 1, qol = 1, nextpress = 1, alerts = 1, pet = 1, party = 1, classguide = 1 }

local function root() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local s = AzerothMentor5DB.m.setup; if type(s) ~= "table" then s = { step = 1, draft = {} }; AzerothMentor5DB.m.setup = s end s.draft = type(s.draft) == "table" and s.draft or {}; return s end
function St.State() return root() end
-- modules that can be switched for this character, by area
local function steps()
  local list = { { key = "welcome", label = "Start" } }
  for _, area in ipairs(AREA_ORDER) do
    local mods = {}
    for _, key in ipairs(visible()) do
      local d = M.Get(key)
      if d.area == area and d.status ~= "soon" and M.Relevant(key) then mods[#mods + 1] = key end
    end
    if #mods > 0 then list[#list + 1] = { key = area, label = AREA_LABEL[area] or area, mods = mods } end
  end
  list[#list + 1] = { key = "review", label = "Save" }
  return list
end
local function wantOn(key) local d = root().draft[key]; if d == nil then return M.Enabled(key) end return d end
function St.Changes()
  local out = {}
  for _, key in ipairs(visible()) do local d = root().draft[key]; if d ~= nil and d ~= M.Enabled(key) then out[#out + 1] = { key = key, on = d } end end
  return out
end
function St.Save()
  local n = 0
  for _, c in ipairs(St.Changes()) do M.SetEnabled(c.key, c.on); n = n + 1 end
  local r = root(); r.draft = {}; r.done = true; r.at = _G.time and _G.time() or 0
  if ns.Say then ns.Say(("Setup saved: %d module%s changed."):format(n, n == 1 and "" or "s")) end
  return n
end
function St.StartOver() local r = root(); r.step = 1; r.draft = {}; r.sel = nil end

-- ---------- the window ----------
local RH, ROWS = 24, 11
local function paint()
  local f = win; if not f then return end
  local r = root(); local list = steps()
  r.step = math.max(1, math.min(#list, tonumber(r.step) or 1))
  local st = list[r.step]
  for i, b in ipairs(f.dots) do b:Hide() end
  -- the Start step is a small window; the module steps and the review need the full size
  local small = st.key == "welcome"
  local wantW, wantH = small and 560 or 640, small and 336 or 470
  if f.fullH ~= wantH or math.abs((tonumber(f:GetWidth()) or 0) - wantW) > 1 then f.fullH = wantH; f:SetWidth(wantW); if f.Apply then f:Apply() end if W.PixelSnap then W.PixelSnap(f) end end
  f.over:SetShown(r.step > 1); f.text:SetWidth(small and 540 or 600)
  do local ar, ag, ab = ns.Theme.C("accent")
    f.title:SetText(("Step %d of %d: |cff%02x%02x%02x%s|r"):format(r.step, #list, ar * 255, ag * 255, ab * 255, st.label))
    -- 5.0.788: a bar under the title shows how far through the setup you are
    if not f.pbarBg then f.pbarBg = f.body:CreateTexture(nil, "ARTWORK"); f.pbarBg:SetPoint("TOPLEFT", 0, -21); f.pbarBg:SetPoint("TOPRIGHT", 0, -21); f.pbarBg:SetHeight(3); f.pbarBg:SetColorTexture(0, 0, 0, .45)
      f.pbar = f.body:CreateTexture(nil, "OVERLAY"); f.pbar:SetPoint("TOPLEFT", 0, -21); f.pbar:SetHeight(3) end
    f.pbar:SetWidth(math.max(4, wantW * 0.94 * r.step / math.max(1, #list))); W.Grad(f.pbar, "H", ar * .45, ag * .45, ab * .45, 1, ar, ag, ab, 1)
  end
  f.rowsF:Hide(); f.optF:Hide(); f.text:Hide(); f.presetF:Hide(); f.sc:Hide(); f.empty:Hide()      -- the "nothing applies" line belongs to the module steps only (it sat on top of the intro text)
  f.back:SetShown(r.step > 1); f.next:SetShown(r.step < #list)
  f.save:SetShown(st.key == "review")
  if st.key == "welcome" then
    f.text:SetText("Mentor goes through one area at a time. Switch its modules on or off and tune their options as you go.\n\nNothing changes until the last step, where every change is listed and you press Save my choices. Leave any time and pick up where you stopped, or start over.\n\nPick a starting point, or press Next to keep things as they are:")
    f.text:Show(); f.presetF:Show()
    f.text:SetWidth(540)
    local th = tonumber(f.text:GetStringHeight()) or 110
    f.presetF:ClearAllPoints(); f.presetF:SetPoint("TOPLEFT", 0, -(34 + th + 14))
    f.tourBtn:ClearAllPoints(); f.tourBtn:SetPoint("TOPLEFT", f.presetF, "BOTTOMLEFT", 0, -6); f.tourBtn:Show()
  elseif st.key == "review" then
    local ch = St.Changes()
    local L = {}
    if #ch == 0 then L[1] = "No changes. Everything stays as it is now." else
      L[1] = ("%d change%s to save:"):format(#ch, #ch == 1 and "" or "s")
      for _, c in ipairs(ch) do L[#L + 1] = ("  %s: %s"):format(M.Get(c.key).label, c.on and "On" or "Off") end
    end
    L[#L + 1] = ""; L[#L + 1] = "Options you changed in the options pane were already applied. Things Mentor does by itself (selling, repairs, quests, chat) are not touched here: see Things Mentor does by itself."
    f.text:SetText(table.concat(L, "\n")); f.text:Show()
    f.tourBtn:ClearAllPoints(); f.tourBtn:SetPoint("TOPLEFT", 0, -300); f.tourBtn:Show()
  else
    f.tourBtn:Hide()
    f.rowsF:Show()
    for i = 1, ROWS do
      local row = f.rows[i]; local key = st.mods[i]
      if key then
        local d = M.Get(key); local on = wantOn(key)
        row:Show(); row.key = key
        row.chk:SetLabel(on and ("|cff5be37fON|r   " .. d.label) or ("|cff8c919bOFF   " .. d.label .. "|r"))      -- green ON / grey OFF: plain to read at a glance
        row.chk:SetSelected(r.sel == key)
        row.stat:SetText(M.Other(key) and ("|cffffb84dUsing " .. M.Other(key) .. "|r") or (d.icon and "" or ""))
        row.opt:SetShown(S.List(key)[1] ~= nil)
        row.icon:SetTexture(d.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
      else row:Hide() end
    end
    f.empty:SetShown(#st.mods == 0)
    -- the options pane of the picked module
    local sel = r.sel and M.Get(r.sel) and M.Get(r.sel).area == st.key and r.sel or nil
    if sel and S.List(sel)[1] and ns.SettingsUI then
      M.Load(sel)
      f.optF:Show(); f.sc:Show()
      f.optTitle:SetText(M.Get(sel).label .. ": options")
      local used = ns.SettingsUI.Draw(f.setf, sel, 244, nil)
      f.setf:SetHeight(math.max(20, (tonumber(used) or 200) + 8)); f.sc:SetVerticalScroll(0)
    else
      f.optF:Show(); f.optTitle:SetText(sel and (M.Get(sel).label .. " has no options.") or "Pick a module's Options to see its settings here.")
    end
  end
  for i = 1, #list do
    local b = f.dots[i]; if not b then b = W.Button(f.body, "", function() root().step = i; paint() end, 22, 18); b:SetPoint("BOTTOMLEFT", 4 + (i - 1) * 26, 4); f.dots[i] = b end
    b:Show(); b:SetLabel(tostring(i)); b:SetSelected(i == r.step)
    do local ar, ag, ab = ns.Theme.C("accent"); local pr, pg, pb = ns.Theme.C("btn"); b:SetColor(i < r.step and { pr + (ar - pr) * .35, pg + (ag - pg) * .35, pb + (ab - pb) * .35 } or nil) end      -- the steps behind you are tinted
  end
end
local function build()
  local f = W.New({ key = "setup", title = "Setup", w = 640, h = 470 })
  f:HookScript("OnHide", function() if ns.Dock and ns.Dock.ReleaseHold then ns.Dock.ReleaseHold() end end)      -- first run: the other cards wait until the setup is closed
  f.title = W.text(f.body, "GameFontNormalLarge", "text"); f.title:SetPoint("TOPLEFT", 0, 0)
  f.text = W.text(f.body, "GameFontHighlight", "text"); f.text:SetPoint("TOPLEFT", 0, -30); f.text:SetWidth(600); f.text:SetJustifyH("LEFT")
  -- starting points
  f.presetF = CreateFrame("Frame", nil, f.body); f.presetF:SetPoint("TOPLEFT", 0, -150); f.presetF:SetSize(544, 72)
  local function preset(label, fn, tip, x, cap)
    local b = W.Button(f.presetF, label, fn, 176, 28); b:SetPoint("TOPLEFT", x, 0)
    local c = W.text(f.presetF, "GameFontDisableSmall", "text"); c:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 2, -5); c:SetWidth(172); c:SetJustifyH("LEFT"); c:SetText(cap or "")
    b:SetScript("OnEnter", function(s) if GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); GameTooltip:SetText(label); GameTooltip:AddLine(tip, .8, .85, .95, true); GameTooltip:Show() end end)
    b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  end
  preset("Everything on", function() local r = root(); r.draft = {}; for _, k in ipairs(visible()) do if M.Get(k).status ~= "soon" and M.Relevant(k) then r.draft[k] = true end end paint() end, "Every module that applies to your character is switched on (nothing acts for you: selling, repairs and chat posts have their own switches).", 0, "All that fit your character.")
  preset("Just the basics", function() local r = root(); r.draft = {}; for _, k in ipairs(visible()) do if M.Get(k).status ~= "soon" and M.Relevant(k) then r.draft[k] = BASICS[k] and true or false end end paint() end, "Only the long-established modules: bags and items, gear, loot, world, places, checks, combat recap, history, talents, professions, trainer, mail, keys, quality of life, press helper, alerts, pet and party. The newer helpers are switched off until you tick them.", 184, "Only the long-established ones.")
  preset("Keep as it is now", function() root().draft = {}; paint() end, "Forget the picks made here.", 368, "Nothing changes yet.")
  -- module rows (left) and options pane (right)
  f.rowsF = CreateFrame("Frame", nil, f.body); f.rowsF:SetPoint("TOPLEFT", 0, -30); f.rowsF:SetSize(352, ROWS * RH)
  f.rows = {}
  for i = 1, ROWS do
    local row = CreateFrame("Frame", nil, f.rowsF); row:SetSize(352, RH); row:SetPoint("TOPLEFT", 0, -(i - 1) * RH)
    row.icon = row:CreateTexture(nil, "ARTWORK"); row.icon:SetSize(18, 18); row.icon:SetPoint("LEFT", 2, 0)
    row.chk = W.Button(row, "", function() local k = row.key; local r = root(); r.draft[k] = not wantOn(k); r.sel = k; paint() end, 176, 20); row.chk:SetPoint("LEFT", 24, 0); row.chk.noIcon = true; row.chk.alignLeft = 8
    row.chk:SetScript("OnEnter", function(s) local k = row.key; local d = k and M.Get(k); if d and GameTooltip then GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); GameTooltip:SetText(d.label); for _, ft in ipairs(d.features or {}) do GameTooltip:AddLine("- " .. ft, .8, .85, .95, true) end if M.Other(k) then GameTooltip:AddLine("Another addon (" .. M.Other(k) .. ") already does this; Mentor stays out of its way.", 1, .7, .3, true) end GameTooltip:Show() end end)
    row.chk:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    row.opt = W.Button(row, "Options", function() root().sel = row.key; paint() end, 64, 20); row.opt:SetPoint("LEFT", row.chk, "RIGHT", 4, 0)
    row.stat = W.text(row, "GameFontDisableSmall", "text"); row.stat:SetPoint("LEFT", row.opt, "RIGHT", 5, 0); row.stat:SetWidth(96); row.stat:SetWordWrap(false); row.stat:SetJustifyH("LEFT")
    f.rows[i] = row
  end
  f.empty = W.text(f.body, "GameFontDisableSmall", "text"); f.empty:SetPoint("TOPLEFT", 0, -34); f.empty:SetText("Nothing in this area applies to your character.")
  f.optF = CreateFrame("Frame", nil, f.body); f.optF:SetPoint("TOPLEFT", 364, -30); f.optF:SetPoint("BOTTOMRIGHT", 0, 60)
  f.optBg = W.fill(f.optF, "BACKGROUND", "inset"); f.optBg:SetAllPoints()
  f.optTitle = W.text(f.optF, "GameFontNormal", "text"); f.optTitle:SetPoint("TOPLEFT", 8, -6); f.optTitle:SetWidth(244); f.optTitle:SetJustifyH("LEFT")
  f.sc = CreateFrame("ScrollFrame", nil, f.optF); f.sc:SetPoint("TOPLEFT", 6, -28); f.sc:SetPoint("BOTTOMRIGHT", -6, 6); f.sc:EnableMouseWheel(true)
  f.setf = CreateFrame("Frame", nil, f.sc); f.setf:SetSize(244, 200); f.sc:SetScrollChild(f.setf)
  f.sc:SetScript("OnMouseWheel", function(sc, dl) local max = math.max(0, (f.setf:GetHeight() or 0) - (sc:GetHeight() or 0)); sc:SetVerticalScroll(math.max(0, math.min(max, (sc:GetVerticalScroll() or 0) - dl * 40))) end)
  f.dots = {}
  f.back = W.Button(f.body, "Back", function() local r = root(); r.step = math.max(1, r.step - 1); paint() end, 80, 24); f.back:SetPoint("BOTTOMRIGHT", -180, 4)
  f.next = W.Button(f.body, "Next", function() local r = root(); r.step = r.step + 1; paint() end, 90, 24); f.next:SetPoint("BOTTOMRIGHT", -84, 4); f.next.primary = true; if f.next.paint then f.next.paint(f.next, false) end
  f.save = W.Button(f.body, "Save my choices", function() St.Save(); paint() end, 150, 24); f.save:SetPoint("BOTTOMRIGHT", 0, 4)
  f.over = W.Button(f.body, "Start over", function() St.StartOver(); paint() end, 90, 24); f.over:SetPoint("BOTTOMRIGHT", 0, 32); f.over:SetFrameLevel(f.body:GetFrameLevel() + 2)
  f.tourBtn = W.Button(f.body, "Show me around (tour)", function() if ns.Tour then ns.Tour.Start() end end, 170, 24); f.tourBtn:SetPoint("TOPLEFT", 0, -300)
  f:HookScript("OnShow", paint)
  return f
end
function St.Open(step)
  if not M.IsOn("setup") then return end
  if not win then win = build() end
  if step then root().step = step end
  win:Show(); win:Raise(); paint()
  if _G.C_Timer and _G.C_Timer.After then _G.C_Timer.After(0, function() if win:IsShown() then W.PixelSnap(win) end end) end
end
function St.Report()
  local r = root(); local list = steps(); local n = 0; for _ in pairs(r.draft) do n = n + 1 end
  return ("Setup | module %s | step %d of %d | draft picks %d (%d would change something) | saved before: %s | tour done: %s"):format(M.StatusText("setup"), r.step or 1, #list, n, #St.Changes(), tostring(r.done == true), tostring(r.tourDone == true))
end
function St.Preview() ns.Preview.Show("setup", "Setup preview", function(p) p:Box(0, 0, 300, 60, .09, .09, .12, .96); p:Text(8, 6, "Step 3 of 8: Gear", 1, .82, .3); p:Text(8, 26, "[x] Arrows   [ ] Vendor plans", .9, .9, .9) end) end
ns.Mark("Tools/Setup")

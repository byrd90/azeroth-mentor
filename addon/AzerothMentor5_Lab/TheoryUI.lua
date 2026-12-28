-- Lab/TheoryUI (5.0): the Theory tab of the Rotation Lab window. One page: Build / Apply / Reset / Copy, live progress, the spell table (icon, damage per
-- cast, per second, per resource, what limits it), the suggested list with a reason per row, stat weights, notes and the "coming soon" lines.
-- Every line is a hover target with a tooltip that explains it; the numbers are the lab's own (Lab/Theory.lua), nothing is computed here.
-- The page lives inside the Lab window's scroll area, so nothing of it can open off screen; game tooltips clamp to the screen themselves.
local ns = AzerothMentor5NS
local R = ns
local L4 = R.L4
local W = R.Window
local U = {}
R.LabTheoryUI = U

local function Th() return L4.LabTheory end
local function icon(name)
  local t
  if _G.C_Spell and _G.C_Spell.GetSpellTexture then local ok, v = pcall(_G.C_Spell.GetSpellTexture, name); if ok then t = v end end
  if not t and ns.Api.Old.GetSpellTexture then local ok, v = pcall(ns.Api.Old.GetSpellTexture, name); if ok then t = v end end
  if type(t) == "string" or type(t) == "number" then return t end
end
local function num(x) if type(x) ~= "number" then return "-" end if x >= 100 then return ("%d"):format(math.floor(x + .5)) end return ("%.1f"):format(x) end

local function showTip(s)
  if not (GameTooltip and s.tipTitle) then return end
  GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
  GameTooltip:SetText(s.tipTitle, 1, 1, 1)
  for _, l in ipairs(s.tipLines or {}) do GameTooltip:AddLine(l, .82, .82, .82, true) end
  if W.Skin then pcall(W.Skin, GameTooltip) end
  GameTooltip:Show()
end
-- one pooled line: an optional icon, a name and up to four right-hand columns; the whole line is the hover target
local COLW = 58
local function line(host, i)
  local r = host.lines[i]
  if not r then
    r = CreateFrame("Button", nil, host); r:SetHeight(18)
    r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints(); r.bg:SetColorTexture(0, 0, 0, 0)
    r.bar = r:CreateTexture(nil, "BORDER"); r.bar:SetPoint("TOPLEFT", 0, -2); r.bar:SetSize(3, 14)
    r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(15, 15); r.icon:SetPoint("LEFT", 3, 0); r.icon:SetTexCoord(.08, .92, .08, .92)
    r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.name:SetJustifyH("LEFT"); r.name:SetWordWrap(false)
    r.col = {}
    for c = 1, 4 do r.col[c] = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.col[c]:SetJustifyH("RIGHT"); r.col[c]:SetWordWrap(false); r.col[c]:SetWidth(COLW - 4) end
    r:SetScript("OnEnter", function(s) local h1, h2, h3 = ns.Theme.C("btnHot"); s.bg:SetColorTexture(h1, h2, h3, .55); showTip(s) end)
    r:SetScript("OnLeave", function(s) s.bg:SetColorTexture(0, 0, 0, 0); if GameTooltip then GameTooltip:Hide() end end)
    host.lines[i] = r
  end
  return r
end
-- kind: "head" (section header), "cols" (column names), "row"
local function put(st, kind, o)
  st.n = st.n + 1
  local r = line(st.host, st.n)
  local w = st.w
  local ncol = o.cols and #o.cols or 0
  r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, st.y); r:SetWidth(w); r:Show()
  local x = 6
  local ac = ns.Theme.AccentRGB()
  local dr, dg, db = ns.Theme.C("dim")
  if kind == "head" then r.bar:SetColorTexture(ac[1], ac[2], ac[3], 1); r.bar:Show(); x = 9 else r.bar:Hide() end
  if o.icon then r.icon:SetTexture(o.icon); r.icon:Show(); x = 22 else r.icon:Hide() end
  r.name:ClearAllPoints(); r.name:SetPoint("LEFT", x, 0); r.name:SetWidth(math.max(40, w - x - ncol * COLW - 4))
  r.name:SetFontObject(kind == "head" and "GameFontNormal" or "GameFontHighlightSmall")
  r.name:SetText(o.text or "")
  if kind == "head" then r.name:SetTextColor(ac[1], ac[2], ac[3]) elseif kind == "cols" or o.dim then r.name:SetTextColor(dr, dg, db) else r.name:SetTextColor(ns.Theme.C("text")) end
  for c = 1, 4 do
    local fs = r.col[c]
    local v = o.cols and o.cols[c]
    if v ~= nil then
      fs:ClearAllPoints(); fs:SetPoint("RIGHT", r, "RIGHT", -(ncol - c) * COLW - 4, 0); fs:SetText(tostring(v)); fs:Show()
      if kind == "cols" then fs:SetTextColor(dr, dg, db) elseif o.colour and o.colour[c] then fs:SetTextColor(o.colour[c][1], o.colour[c][2], o.colour[c][3]) else fs:SetTextColor(ns.Theme.C("text")) end
    else fs:Hide() end
  end
  r.tipTitle, r.tipLines = o.tip, o.tipLines
  st.y = st.y - (kind == "head" and 22 or 18)
  if kind == "head" then st.y = st.y - 0 end
end

local function button(host, key, label, tip, tipText, fn)
  host.btn = host.btn or {}
  local b = host.btn[key]
  if not b then
    b = W.Button(host, label, fn, 80, 20); b.noIcon = true
    W.Tip(b, tip, tipText)
    host.btn[key] = b
  end
  return b
end

-- U.Draw(host, w, redraw) -> height used. redraw() repaints the page (progress while building, and after a button).
function U.Draw(host, w, redraw)
  local T = Th()
  host.lines = host.lines or {}
  local st = { host = host, w = w, y = -2, n = 0 }
  if not T then
    put(st, "row", { text = "The theory files are not loaded.", dim = true, tip = "Theory", tipLines = { "Lab/Tooltip.lua and Lab/Theory.lua did not load." } })
    for i = st.n + 1, #host.lines do host.lines[i]:Hide() end
    return -st.y + 6
  end
  T.onProgress, T.onDone = redraw, redraw
  -- the four buttons, one row
  local bw = math.floor((w - 3 * 4) / 4)
  local defs = {
    { "build", "Build", "Build", "Reads your spell and talent tooltips and your character sheet (out of combat), works out damage per cast, per second and per resource, builds a list and tests it in the lab's simulator. Runs in small slices; nothing changes in your rotation.", function() T.Listen(); T.Start(); redraw() end },
    { "apply", "Apply", "Apply", "Makes the built list the SUGGESTED list for this spec. The rotation helper uses it only when you have no list of your own and the lab has not proven a list in real fights. Reset takes it out again.", function() T.Apply(); redraw() end },
    { "reset", "Reset", "Reset", "Forgets the theory: the suggested list for this class, the built numbers and the cached tooltips. Your rotation goes back to the guide list (or your own). The spell power calibration is kept.", function() T.Reset(); redraw() end },
    { "copy", "Copy", "Copy", "Opens the full theory report as text you can copy: every spell with its numbers, the list with reasons, lists compared, stat weights, your stats, mismatches and the coming soon lines.", function() R.TestWin.Copy(table.concat(T.Lines(), "\n")) end },
  }
  for i, d in ipairs(defs) do
    local b = button(host, d[1], d[2], d[3], d[4], d[5])
    b:ClearAllPoints(); b:SetPoint("TOPLEFT", (i - 1) * (bw + 4), st.y); b:SetWidth(bw); b:Show()
    if d[1] == "build" then b.primary = not T.last and true or nil; if b.paint then b.paint(b, b.hot) end end
  end
  st.y = st.y - 26
  local res = T.last
  -- live progress / one-line state
  local p = T.progress
  if T.Busy() then
    put(st, "row", { text = ("Building: %s  %d%%"):format(tostring(p and p.label or "starting"), math.floor(((p and p.share) or 0) * 100 + .5)), tip = "Progress", tipLines = { "Tooltips are read a few at a time, then the lists are simulated one by one. A pull pauses it; it goes on after the fight." } })
  elseif T.err and not res then
    put(st, "row", { text = "Not built: " .. tostring(T.err), dim = true, tip = "Build", tipLines = { "Tooltips can only be read out of combat. Press Build again after the fight." } })
  elseif not res then
    put(st, "row", { text = "Press Build for a rotation from your tooltips, talents and stats.", dim = true, tip = "Theory", tipLines = { "Mentor reads what a careful player reads, and works out what to press before a single fight is measured. Every number here is an estimate." } })
  else
    local sg = res.specKey and T.Suggested(res.specKey)
    local use = sg and (T.Active(res.specKey) and (sg.state == "auto" and "in use (guide has no spell you know)" or "applied, in use") or "applied, waiting") or "not applied"
    put(st, "row", { text = ("%s-limited   %s   %s%s"):format(res.limit == "resource" and "Resource" or "Time", res.simDps and (num(res.simDps) .. " dps (simulated)") or "not simulated", use, T.stale and "   rebuilding" or ""),
      tip = "Result", tipLines = { ("A %d second fight against %s."):format(math.floor(res.T + .5), (res.packs or 1) > 1.2 and "a pack" or "one enemy"),
        res.limit == "resource" and "Resource-limited: you run out of mana, rage or energy before you run out of time. Damage per point of resource decides, and a wand or a cheap spell fills the gaps." or "Time-limited: your resource lasts the fight. Damage per second of cast time decides.",
        res.freeDps and res.simDps and ("With a bottomless resource the same list would make %s damage per second."):format(num(res.freeDps)) or "",
        "List source: " .. tostring(res.source) .. ". All numbers are estimates from tooltips and your character sheet." } })
  end
  if res then
    -- spells
    put(st, "head", { text = "Spells", tip = "Spells", tipLines = { "Every spell with a number in its tooltip, best damage per second of your time first. Expected values: your hit and crit chance are in." } })
    put(st, "cols", { text = "Spell", cols = { "Cast", "Second", "Resource", "Limit" }, tip = "Columns", tipLines = { "Cast: damage (or healing) of one cast, ticks included.", "Second: that, per second of cast time or global cooldown it takes.", "Resource: per point of mana, rage or energy.", "Limit: with only this spell, what runs out first in this fight: time or the resource." } })
    local shown = 0
    for _, r in ipairs(res.rows or {}) do
      if r.per > 0 and shown < 40 then
        shown = shown + 1
        local ev = r.f.ev or {}
        local tl = { ("%s per cast, %s per second, %s per %s."):format(num(r.per), num(r.dps), num(r.dpr), (r.ctype or "resource"):lower()) }
        if r.m.direct then tl[#tl + 1] = ("Tooltip hit: %s to %s%s."):format(num(r.m.direct.min), num(r.m.direct.max), r.m.school and (" " .. r.m.school) or "") end
        if r.m.weapon then tl[#tl + 1] = ("Weapon based: %d%% of a swing plus %s."):format(math.floor((r.m.weapon.pct or 0) * 100 + .5), num(r.m.weapon.plus or 0)) end
        if r.m.dot and r.m.dot.total then tl[#tl + 1] = ("Over time: %s in %s seconds%s."):format(num(r.m.dot.total), num(r.m.dot.dur or 0), r.m.channel and " (channeled)" or "") end
        if r.m.heal then tl[#tl + 1] = ("Heals %s to %s."):format(num(r.m.heal.min), num(r.m.heal.max)) end
        tl[#tl + 1] = ("Cast %s s, cooldown %s s, cost %s %s."):format(num(r.f.cast), num(r.f.cd), num(r.cost or 0), (r.ctype or ""):lower())
        tl[#tl + 1] = ("Crit %.1f%% for x%.2f, hit %.0f%% (%s)."):format(ev.crit or 0, ev.critMult or 1, (ev.hit or 1) * 100, tostring(ev.kind or "spell"))
        if r.f.coef then tl[#tl + 1] = ("Spell power share: %.0f%% (%s)."):format(((r.f.coef.direct or 0) + (r.f.coef.dot or 0)) * 100, r.f.coef.calibrated and "measured from the tooltip" or "assumed from the cast time") end
        tl[#tl + 1] = "Confidence: " .. tostring(r.conf or "mid") .. ". Limit: " .. (r.limit == "resource" and ("the resource pays for about %d casts, time allows %d."):format(math.floor(r.byRes or 0), math.floor(r.byTime or 0)) or "time (the resource lasts).")
        for _, t in ipairs(r.m.talents or {}) do tl[#tl + 1] = "Talent: " .. t end
        for _, t in ipairs(r.f.note or {}) do tl[#tl + 1] = "Note: " .. t end
        local lowC = r.conf == "low" and { 1, .8, .35 } or nil
        put(st, "row", { icon = icon(r.name), text = r.name, cols = { num(r.per), num(r.dps), num(r.dpr), r.limit == "resource" and "resource" or "time" }, colour = { lowC, lowC, lowC, r.limit == "resource" and { 1, .8, .35 } or { .5, .9, .5 } }, tip = r.name, tipLines = tl })
      end
    end
    if shown == 0 then put(st, "row", { text = "No spell tooltip gave a number.", dim = true, tip = "Spells", tipLines = { "Out of combat, on an English client, press Build again. Text that was not understood is listed under Soon." } }) end
    -- the list
    put(st, "head", { text = "List", tip = "List", tipLines = { "The suggested priority, top first: the first row that can be pressed is the one to press.", "Source: " .. tostring(res.source) .. ". Apply makes it the suggested list; your own list always wins." } })
    local Pr = R.NP and R.NP.Profiles
    for i, r in ipairs(res.list or {}) do
      local sum = ""
      if Pr and Pr.Summary then local ok, s = pcall(Pr.Summary, r); if ok and type(s) == "string" then sum = s end end
      local nm = r.spell or r.note or "item"
      put(st, "row", { icon = r.spell and icon(r.spell) or nil, text = ("%d  %s%s"):format(i, nm, sum ~= "" and ("   |cff9a9da8" .. sum .. "|r") or ""), dim = r.off, tip = nm, tipLines = { tostring(res.why and res.why[i] or ""), "Rule: " .. T.RuleLine(r) } })
    end
    if res.tuned and #res.tuned > 0 then put(st, "row", { text = ("Tuned %+.1f%%"):format((res.tunedGain or 0) * 100), dim = true, tip = "Tuned", tipLines = { "The lab's optimizer moved thresholds and order on the same simulated fights:", table.concat(res.tuned, "; "), res.tunedKept and "Buffs, guide rows, finisher points and melee-only rows were kept as theory set them." or "" } }) end
    for _, c in ipairs(res.cands or {}) do
      put(st, "row", { text = c.name, dim = true, cols = { c.dps and num(c.dps) or "failed" }, tip = "Compared: " .. c.name, tipLines = { "A list the simulator played on the same fights with the tooltip numbers. The best one became the suggested list.", c.dps and ("%s damage per second, plus or minus %s."):format(num(c.dps), num((c.se or 0) * 1.96)) or tostring(c.err) } })
    end
    for _, s in ipairs(res.info and res.info.skipped or {}) do put(st, "row", { text = "Out: " .. s, dim = true, tip = "Left out", tipLines = { s, "Its value per second of your time is below the filler's, so pressing the filler instead makes more." } }) end
    -- stat weights
    if res.weights and #res.weights > 0 then
      put(st, "head", { text = "Weights", tip = "Weights", tipLines = { "What more of each stat does for THIS list, from the simulator. Estimates for your current build and gear; they change when your gear does.", "What if: /am5 lab theory sp=50 crit=2 opens a report with those points added." } })
      put(st, "cols", { text = "Stat", cols = { "Plus", "Dps", "Percent" }, tip = "Columns", tipLines = { "Plus: the points added.", "Dps: the change in simulated damage per second.", "Percent: the same as a share of your damage." } })
      for _, wt in ipairs(res.weights) do
        put(st, "row", { text = wt.label, cols = { "+" .. wt.amount, ("%+.2f"):format(wt.gain), ("%+.2f%%"):format(wt.rel * 100) }, tip = wt.label, tipLines = { ("+1 is about %+.3f damage per second."):format(wt.per1),
          wt.key == "sp" and "Uses each spell's spell power share: measured when Mentor saw the tooltip number move with your spell power, else assumed from the cast time." or wt.key == "ap" and "Counts where the tooltip says weapon damage or attack power, and for auto attacks (14 attack power = 1 damage per second)." or wt.key == "int" and "15 mana per point. Its crit share is not known here and is left out." or wt.key == "spi" and "Scales your regeneration in proportion: an approximation." or "Through the expected value: hit x (1 + crit x (crit multiplier - 1)).",
          wt.gain < 0 and "Below zero: a mana or rage gate in the list no longer fits. Build again after such a change." or "An estimate, not a measurement." } })
      end
      put(st, "row", { text = "Stamina", dim = true, cols = { "n/a" }, tip = "Stamina", tipLines = { "No effect on damage." } })
    end
    -- notes, missing stats, mismatches
    local notes = {}
    for _, nn in ipairs(res.notes or {}) do notes[#notes + 1] = nn end
    local miss = res.stats and res.stats.missing or {}
    if #miss > 0 then notes[#notes + 1] = "Stats the game did not give here: " .. table.concat(miss, ", ") .. "." end
    local okm, mm = pcall(T.Mismatches)
    if okm then for _, x in ipairs(mm) do notes[#notes + 1] = x.text end end
    if #notes > 0 then
      put(st, "head", { text = "Notes", tip = "Notes", tipLines = { "What theory could not do, stats the game did not give, and spells whose measured damage does not match their tooltip." } })
      for _, nn in ipairs(notes) do put(st, "row", { text = nn, dim = not nn:find("MISMATCH"), tip = nn:find("MISMATCH") and "Mismatch" or "Note", tipLines = { nn } }) end
    end
    -- coming soon
    local soon = res.soon or {}
    put(st, "head", { text = "Soon", tip = "Soon", tipLines = { "Tooltip and talent text with a number or a rule word that Mentor did not understand yet. Nothing is dropped silently: send this list (Copy) so the wording can be taught." } })
    if #soon == 0 then put(st, "row", { text = "Every line was understood.", dim = true, tip = "Soon", tipLines = { "No unread tooltip text for the spells and talents you have." } }) end
    for i, s in ipairs(soon) do
      if i > 40 then put(st, "row", { text = ("and %d more (Copy shows all)"):format(#soon - 40), dim = true, tip = "Soon", tipLines = { "The full list is in the report." } }); break end
      put(st, "row", { icon = s.kind == "spell" and icon(s.from) or nil, text = tostring(s.from) .. ": " .. tostring(s.text), dim = true, tip = tostring(s.from) .. (s.kind == "talent" and " (talent)" or ""), tipLines = { tostring(s.text), "Not understood yet, so it is not in the numbers." } })
    end
  end
  for i = st.n + 1, #host.lines do host.lines[i]:Hide() end
  return -st.y + 8
end
-- the page is leaving: stop repainting it
function U.Leave() local T = Th(); if T then T.onProgress, T.onDone = nil, nil end end

R.Mark("Lab/TheoryUI")

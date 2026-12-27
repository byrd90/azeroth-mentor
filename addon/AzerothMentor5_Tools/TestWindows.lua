-- Core/TestWindows: the blank test windows. One main window: pick an area, see its 4.6 features, mark each Works / Broken / Do not need / Change it,
-- add a note, and Export everything as text to copy. Marks are saved in AzerothMentor5DB.tests.
local ns = AzerothMentor5NS   -- shared with the core add-on (a companion gets its own private table otherwise)
local TW = {}
ns.TestWin = TW

local RESULTS = { "works", "broken", "skip", "change", "look", "done" }
local LABEL = { works = "Works", broken = "Broken", skip = "Do not need", change = "Change it", look = "Needs looks", done = "Complete" }
local COLOR = { works = { .25, .6, .3 }, broken = { .7, .25, .25 }, skip = { .4, .4, .45 }, change = { .75, .55, .15 }, look = { .45, .35, .7 }, done = { .15, .5, .5 } }   -- the meaning colours stay the same in every theme

local function tests() AzerothMentor5DB = AzerothMentor5DB or {}; AzerothMentor5DB.tests = AzerothMentor5DB.tests or {}; return AzerothMentor5DB.tests end
local function peek(area, feat) local a = tests()[area]; return (a and a[feat]) or {} end
local function get(area, feat) local t = tests(); t[area] = t[area] or {}; t[area][feat] = t[area][feat] or {}; return t[area][feat] end

function TW.Mark(area, feat, result, note)
  local r = get(area, feat)
  if result ~= nil then r.r = (result ~= "") and result or nil end
  if note ~= nil then r.note = (note ~= "") and note or nil end
  if TW.win then TW.PaintAreas() end
  if TW.Rebuild and result ~= nil then TW.Rebuild() end
  r.ver = ns.version; r.build = tostring(area):sub(1, 2) == "c5" and "5.0" or "4.6"; r.date = (_G.date and date("%Y-%m-%d")) or nil
end

-- a feature marked Broken / Change it that a later build says it fixed: it needs a retest. ns.TestFixed["area|feature"] = "5.0.0-betaNNN" (TestData.lua)
local function vnum(v) v = tostring(v or ""); local b = tonumber(v:match("beta(%d+)")); if b then return b end local p = tonumber(v:match("^5%.0%.(%d+)$")); return p and (1000 + p) or 0 end   -- 5.0.0-betaNNN = NNN; public 5.0.N = 1000 + N
local function needsRetest(area, feat)
  local r = peek(area, feat)
  if r.r ~= "broken" and r.r ~= "change" then return nil end
  local fx = ns.TestFixed and ns.TestFixed[area .. "|" .. feat]
  if fx and vnum(fx) > vnum(r.ver) and vnum(ns.version) >= vnum(fx) then return fx end
end
-- what each feature needs from you (TestFixes.lua)
local fxIndex
local function fixRow(area, feat)
  if not fxIndex then fxIndex = {}; for _, e in ipairs(ns.TestFixes or {}) do fxIndex[e[1] .. "|" .. e[2]] = e end end
  return fxIndex[area .. "|" .. feat]
end
-- windows that still have something to test: opening one asks "did this work?" (the core keeps the key list; rebuilt once per update and whenever a mark changes)
-- windows and cards that count as "using" an area (data in TestFixes.lua). The core keeps the key list; it is rebuilt once per update and whenever a mark changes.
local function areaOf(key)
  local bare = tostring(key):gsub("^card_", "")
  local a = ns.TestKeys and ns.TestKeys[bare]
  if a then return a end
  local pre = bare:match("^[a-z]+_")
  return pre and ns.TestKeyPrefix and ns.TestKeyPrefix[pre] or nil
end
-- features of an area that still deserve a look: a fix to retest, ones you marked Needs looks, and ones not tested yet (Complete and Works are left alone)
local function candidates(a)
  local out = {}
  for _, feat in ipairs(a.feats) do
    local r = peek(a.key, feat).r
    local rt = needsRetest(a.key, feat)
    if rt then out[#out + 1] = { feat = feat, kind = "retest", fix = rt }
    elseif r == "look" then out[#out + 1] = { feat = feat, kind = "look" }
    elseif not r then out[#out + 1] = { feat = feat, kind = "new" } end
  end
  table.sort(out, function(x, y) local o = { retest = 1, look = 2, new = 3 }; return o[x.kind] < o[y.kind] end)
  return out
end
local function areaByKey(k) for _, a in ipairs(ns.TestData) do if a.key == k then return a end end end
function TW.Rebuild()
  local keys, has = {}, {}
  for _, a in ipairs(ns.TestData) do has[a.key] = #candidates(a) > 0 end
  for bare, area in pairs(ns.TestKeys or {}) do if has[area] then keys[bare] = true end end
  for pre, area in pairs(ns.TestKeyPrefix or {}) do if has[area] then keys[pre] = true end end
  AzerothMentor5DB.askKeys = keys
  AzerothMentor5DB.askVer = ns.version
end
-- how far an area has got: checked = any mark, issue = Broken or Change it
local function tally(a)
  local done, bad, good, retest = 0, 0, 0, 0
  for _, feat in ipairs(a.feats) do
    local r = peek(a.key, feat).r
    if needsRetest(a.key, feat) then retest = retest + 1 end
    if r then done = done + 1; if r == "broken" or r == "change" then bad = bad + 1 elseif r == "works" or r == "done" then good = good + 1 end end
  end
  return done, #a.feats, bad, good, retest
end
local CNT = { retest = "|cffffb04a", none = "|cff8a8a90", part = "|cff6fa8e8", ok = "|cff5fd37a", bad = "|cffff6a5f" }
function TW.PaintAreas()
  local f = TW.win; if not f or not f.areas then return end
  for _, a in ipairs(ns.TestData) do
    local b = f.areas[a.key]
    if b then
      local done, total, bad, _, retest = tally(a)
      local st = (retest > 0 and "retest") or (bad > 0 and "bad") or (done == total and total > 0 and "ok") or (done > 0 and "part") or "none"
      b.cnt:SetText(CNT[st] .. (retest > 0 and ("R" .. retest .. " ") or "") .. done .. "/" .. total .. "|r")
      b:SetColor(st == "retest" and { .62, .42, .1 } or st == "bad" and { .5, .18, .18 } or st == "ok" and { .18, .42, .22 } or st == "part" and { .2, .3, .45 } or nil)
      b.tipText = ("%s: %d of %d checked, %d with an issue%s"):format(a.label, done, total, bad, retest > 0 and (", " .. retest .. " fixed and waiting for your retest") or "")
    end
  end
end

-- what is needed from you: features to retest (fixed in the installed build), features still waiting for a fix, and areas not touched yet
function TW.Todo()
  local retest, waiting, untouched = {}, {}, {}
  for _, a in ipairs(ns.TestData) do
    local done = 0
    for _, feat in ipairs(a.feats) do
      local r = peek(a.key, feat)
      if r.r then done = done + 1 end
      local fx = needsRetest(a.key, feat)
      if fx then retest[#retest + 1] = ("%s > %s   (fixed in %s)"):format(a.label, feat, tostring(fx):gsub("5.0.0%-", ""))
      elseif r.r == "broken" or r.r == "change" then waiting[#waiting + 1] = ("%s > %s   [%s]%s"):format(a.label, feat, LABEL[r.r], r.note and (" - " .. r.note) or "") end
    end
    if done < #a.feats then untouched[#untouched + 1] = ("%s: %d of %d still to check"):format(a.label, #a.feats - done, #a.feats) end
  end
  local L = { "# What is needed from you (installed " .. tostring(ns.version) .. ")", "", "RETEST NOW - a newer build says these are fixed (click the button; it turns Works or stays Broken):" }
  if #retest == 0 then L[#L + 1] = "  nothing to retest yet" end
  for _, l in ipairs(retest) do L[#L + 1] = "  " .. l end
  L[#L + 1] = ""; L[#L + 1] = "WAITING ON A FIX - nothing for you to do until a new build says it is fixed:"
  if #waiting == 0 then L[#L + 1] = "  nothing" end
  for _, l in ipairs(waiting) do L[#L + 1] = "  " .. l end
  L[#L + 1] = ""; L[#L + 1] = "NOT CHECKED YET:"
  for _, l in ipairs(untouched) do L[#L + 1] = "  " .. l end
  return table.concat(L, "\n")
end
function TW.RetestCount() local n = 0; for _, a in ipairs(ns.TestData) do for _, feat in ipairs(a.feats) do if needsRetest(a.key, feat) then n = n + 1 end end end; return n end

function TW.Export()
  local lines = { "# Azeroth Mentor test results (5.0 " .. tostring(ns.version) .. ")" }
  local class = (_G.UnitClass and select(2, UnitClass("player"))) or "?"
  for _, a in ipairs(ns.TestData) do
    for _, feat in ipairs(a.feats) do
      local r = (tests()[a.key] or {})[feat]
      if r and (r.r or r.note) then
        lines[#lines + 1] = ('area=%s feature="%s" result=%s game=%s class=%s note="%s"'):format(a.key, feat, r.r or "none", ns.Game.key, tostring(class), tostring(r.note or ""):gsub('"', "'"))
      end
    end
  end
  if #lines == 1 then lines[2] = "(nothing marked yet)" end
  return table.concat(lines, "\n")
end

local function copyWindow(text)
  local c = TW.copy
  if not c then c = ns.Window.TextWindow("copy", "Report (Copy text for Ctrl+C)", 560, 440, true); TW.copy = c end
  if not c.reload then c.reload = ns.Window.Button(c.bar, "Reload", function() ReloadUI() end, 70, 20); c.reload:SetPoint("RIGHT", 0, 0) end
  c:SetText(text); c:Show(); c:Raise(); c:Select()
end
TW.Copy = copyWindow

-- ---------- "did this work?" ----------
-- Opening a window or card of an area that still has something to look at pops a small box after a short wait, once per area per session: the features still to look at,
-- each with Works / Broken / Change it. Tick what you actually tried; leave the rest.
local asked = {}
local MAXQ = 6
function TW.Ask(key)
  if AzerothMentor5DB.askOff or TW.asking or not ns.DebugUI() then return end
  local ak = areaOf(key); local a = ak and areaByKey(ak)
  if not a or asked[ak] or #candidates(a) == 0 then return end
  TW.asking = true
  ns.Sched.After(12, function()
    TW.asking = nil
    if AzerothMentor5DB.askOff or asked[ak] or ns.Api.InCombat() then return end
    local list = candidates(a); if #list == 0 then return end
    asked[ak] = true
    local q = TW.ask
    if not q then
      q = ns.Window.New({ key = "testask", title = "Did it work?", w = 440, h = 200 }); TW.ask = q
      q.t = ns.Window.text(q.body, "GameFontNormal", "accent"); q.t:SetPoint("TOPLEFT", 0, 0); q.t:SetWidth(420); q.t:SetJustifyH("LEFT")
      q.rows = {}
      for i = 1, MAXQ do
        local r = CreateFrame("Frame", nil, q.body); r:SetSize(420, 24); r:SetPoint("TOPLEFT", 0, -22 - (i - 1) * 26); r:EnableMouse(true)
        r.name = ns.Window.text(r, "GameFontHighlightSmall", "text"); r.name:SetPoint("LEFT", 0, 0); r.name:SetWidth(206); r.name:SetJustifyH("LEFT"); r.name:SetWordWrap(false)
        r.b = {}
        for k, def in ipairs({ { "works", "Works" }, { "broken", "Broken" }, { "change", "Change" } }) do
          local b = ns.Window.Button(r, def[2], function() TW.Mark(r.area, r.feat, def[1]); r.state = def[1]; q.paint(r); if def[1] ~= "works" and TW.win and TW.win:IsShown() then TW.Show(r.area) end
            if def[1] ~= "works" then q.row = r; q.cm.lab:SetText(def[2] .. " - " .. (r.feat or "") .. ": what should change?"); q.cm:SetText(peek(r.area, r.feat).note or ""); q.cm:SetFocus() end end, 62, 20)
          b:SetPoint("LEFT", 210 + (k - 1) * 66, 0); b:SetColor(COLOR[def[1]]); r.b[k] = b
        end
        r:SetScript("OnEnter", function(s) GameTooltip:SetOwner(s, "ANCHOR_TOPLEFT"); GameTooltip:SetText(s.feat or "", 1, 1, 1, 1, true); local e = s.feat and fixRow(s.area, s.feat); GameTooltip:AddLine(e and e.need or "Use the feature, then say if it worked as expected.", .8, .8, .8, true); GameTooltip:Show() end)
        r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        q.rows[i] = r
      end
      function q.paint(r) for _, b in ipairs(r.b) do b:SetAlpha(1) end; if r.state then r.name:SetTextColor(unpack(COLOR[r.state])) else r.name:SetTextColor(ns.Theme.C("text")) end end
      q.cm = CreateFrame("EditBox", nil, q.body, "InputBoxTemplate"); q.cm:SetSize(412, 20); q.cm:SetPoint("BOTTOMLEFT", 6, 28); q.cm:SetAutoFocus(false)
      q.cm.lab = ns.Window.text(q.body, "GameFontDisableSmall", "dim"); q.cm.lab:SetPoint("BOTTOMLEFT", q.cm, "TOPLEFT", -6, 2); q.cm.lab:SetText("Comment (pick Broken or Change above, then type here):")
      q.cm:SetScript("OnTextChanged", function(s, user) if user and q.row then TW.Mark(q.row.area, q.row.feat, nil, s:GetText()) end end)
      q.cm:SetScript("OnEnterPressed", function(s) s:ClearFocus() end); q.cm:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
      q.open = ns.Window.Button(q.body, "Open in Test windows", function() if q.area then TW.Show(q.area) end end, 130, 22); q.open:SetPoint("BOTTOMLEFT", 0, 0)
      q.later = ns.Window.Button(q.body, "Not now", function() q:Hide() end, 70, 22); q.later:SetPoint("LEFT", q.open, "RIGHT", 6, 0)
      q.off = ns.Window.Button(q.body, "Stop asking", function() AzerothMentor5DB.askOff = true; q:Hide() end, 84, 22); q.off:SetPoint("BOTTOMRIGHT", 0, 0)
    end
    q.area = ak
    q.t:SetText("You used " .. a.label .. ". Mark what you tried:")
    local n = math.min(#list, MAXQ)
    for i = 1, MAXQ do
      local r = q.rows[i]
      if i <= n then
        local c = list[i]; r.area, r.feat, r.state = ak, c.feat, nil
        r.name:SetText((c.kind == "retest" and "|cffffb04aFixed? |r" or c.kind == "look" and "|cffa58cff Look: |r" or "") .. c.feat)
        q.paint(r); r:Show()
      else r:Hide() end
    end
    q.row = nil; q.cm:SetText(""); q.cm.lab:SetText("Comment (pick Broken or Change above, then type here):"); q.fullH = 150 + n * 26; q:Apply(); q:Show(); q:Raise()
  end)
end

function TW.Show(areaKey)
  local f = TW.win
  if not f then
    f = ns.Window.New({ key = "tests", title = "Test windows (mark 4.6 features)", w = 730, h = 580 })
    f.sub = ns.Window.text(f.body, "GameFontHighlightSmall", "dim"); f.sub:SetPoint("TOPLEFT", 0, 0); f.sub:SetWidth(700); f.sub:SetJustifyH("LEFT")
    f.sub:SetText("Blank test windows. While you play 4.6, pick an area and mark each feature: Works, Broken, Do not need, Change it. Export copies it all as text.")
    f.areas = {}
    local cols = 4
    for i, a in ipairs(ns.TestData) do
      local b = ns.Window.Button(f.body, a.label, function() TW.Show(a.key) end, 172, 20)
      b:SetPoint("TOPLEFT", ((i - 1) % cols) * 176, -34 - math.floor((i - 1) / cols) * 24)
      b.text:ClearAllPoints(); b.text:SetPoint("LEFT", 6, 0); b.text:SetWidth(118); b.text:SetJustifyH("LEFT"); b.text:SetWordWrap(false); b.key = a.key; f.areas[a.key] = b
      b.cnt = ns.Window.text(b, "GameFontHighlightSmall", "dim"); b.cnt:SetPoint("RIGHT", -4, 0); b.cnt:SetWidth(44); b.cnt:SetJustifyH("RIGHT")
      b:HookScript("OnEnter", function(s) if s.tipText then GameTooltip:SetOwner(s, "ANCHOR_TOP"); GameTooltip:SetText(s.tipText); GameTooltip:AddLine("Green: all checked, none wrong. Red: has Broken or Change it. Blue: partly checked.", .7, .7, .7, true); GameTooltip:Show() end end)
      b:HookScript("OnLeave", function() GameTooltip:Hide() end)
    end
    f.exp = ns.Window.Button(f.body, "Export results", function() TW.Copy(TW.Export()) end, 120, 22); f.exp:SetPoint("BOTTOMLEFT", 0, 0)
    f.dev = ns.Window.Button(f.body, "Dev tools", function() ns.Dev.Show() end, 90, 22); f.dev:SetPoint("LEFT", f.exp, "RIGHT", 6, 0)
    f.new = ns.Window.Button(f.body, "What's new", function() ns.Dev.Notes() end, 90, 22); f.new:SetPoint("LEFT", f.dev, "RIGHT", 6, 0)
    f.look = ns.Window.Button(f.body, "Look", function() ns.Look.Show() end, 70, 22); f.look:SetPoint("LEFT", f.new, "RIGHT", 6, 0)
    f.clear = ns.Window.Button(f.body, "Clear this area", function() if f.area then tests()[f.area] = nil; TW.Show(f.area) end end, 120, 22); f.clear:SetPoint("LEFT", f.exp, "RIGHT", 6, 0); f.dev:ClearAllPoints(); f.dev:SetPoint("LEFT", f.clear, "RIGHT", 6, 0)
    f.todo = ns.Window.Button(f.body, "To do", function() TW.Copy(TW.Todo()) end, 64, 22); f.todo:SetPoint("LEFT", f.look, "RIGHT", 6, 0)
    f.ask = ns.Window.Button(f.body, "", function() AzerothMentor5DB.askOff = not AzerothMentor5DB.askOff or nil; f.ask:SetLabel(AzerothMentor5DB.askOff and "Ask me: off" or "Ask me: on") end, 90, 22); f.ask:SetPoint("LEFT", f.todo, "RIGHT", 6, 0)
    f.ask:SetLabel(AzerothMentor5DB.askOff and "Ask me: off" or "Ask me: on")
    f.ask:HookScript("OnEnter", function(s) GameTooltip:SetOwner(s, "ANCHOR_TOP"); GameTooltip:SetText("Ask me"); GameTooltip:AddLine("When you open a window that is still to be tested (or was fixed), a small question asks if it worked. Click to turn that on or off.", .8, .8, .8, true); GameTooltip:Show() end)
    f.ask:HookScript("OnLeave", function() GameTooltip:Hide() end)
    f.ver = ns.Window.text(f.body, "GameFontDisableSmall", "dim"); f.ver:SetPoint("BOTTOMRIGHT", 0, 4); f.ver:SetText("5.0 " .. tostring(ns.version) .. "  " .. ns.Game.label)
    f.rows = {}
    TW.win = f
  end
  f:Show(); f:Raise()
  areaKey = areaKey or f.area or ns.TestData[1].key
  f.area = areaKey
  local area; for _, a in ipairs(ns.TestData) do if a.key == areaKey then area = a end end
  for k, b in pairs(f.areas) do b:SetSelected(k == areaKey) end
  TW.PaintAreas()
  for _, r in ipairs(f.rows) do r:Hide() end
  local y0 = -34 - math.ceil(#ns.TestData / 4) * 24 - 14
  local shown = {}
  for _, feat in ipairs(area.feats) do shown[#shown + 1] = feat end
  for i = #shown + 1, #f.rows do f.rows[i]:Hide() end
  local need = math.abs(y0) + #shown * 28 + 80
  f.fullH = math.max(470, need); f:Apply()
  for i, feat in ipairs(shown) do
    local r = f.rows[i]
    if not r then
      r = CreateFrame("Frame", nil, f.body); r:SetSize(704, 24)
      r.name = ns.Window.text(r, "GameFontNormal", "accent"); r.name:SetPoint("LEFT", 0, 0); r.name:SetWidth(250); r.name:SetJustifyH("LEFT"); r.name:SetWordWrap(false); r.name:SetMaxLines(1)
      r.btn = ns.Window.Button(r, "", nil, 100, 20); r.btn:SetPoint("LEFT", 256, 0)
      r.note = CreateFrame("EditBox", nil, r, "InputBoxTemplate"); r.note:SetSize(150, 20); r.note:SetPoint("LEFT", r.btn, "RIGHT", 12, 0); r.note:SetAutoFocus(false)
      r.yes = ns.Window.Button(r, "Complete", nil, 62, 20); r.yes:SetPoint("LEFT", r.note, "RIGHT", 6, 0); r.yes:SetColor({ .25, .6, .3 })
      r.no = ns.Window.Button(r, "Needs looks", nil, 74, 20); r.no:SetPoint("LEFT", r.yes, "RIGHT", 4, 0); r.no:SetColor({ .7, .25, .25 })
      r:EnableMouse(true)
      r:SetScript("OnEnter", function(s)
        local e = s.feat and fixRow(s.area, s.feat)
        GameTooltip:SetOwner(s, "ANCHOR_TOPLEFT"); GameTooltip:SetText(s.feat or "", 1, 1, 1, 1, true)
        GameTooltip:AddLine(e and e.need or "No special steps: use the feature in play and mark it.", .8, .8, .8, true)
        local fx = s.feat and needsRetest(s.area, s.feat); if fx then GameTooltip:AddLine("Fixed in " .. tostring(fx):gsub("5.0.0%-", "") .. ". Is it fixed? Fixed = Works, Still = Broken.", 1, .7, .3, true) end
        GameTooltip:Show()
      end)
      r:SetScript("OnLeave", function() GameTooltip:Hide() end)
      r.note:SetScript("OnEnterPressed", function(s) s:ClearFocus() end)
      r.note:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
      f.rows[i] = r
    end
    r:ClearAllPoints(); r:SetPoint("TOPLEFT", f.body, "TOPLEFT", 0, y0 - (i - 1) * 28)
    r.name:SetText(feat); r.feat, r.area = feat, area.key
    local function paint()
      local cur = peek(area.key, feat).r
      local fx = needsRetest(area.key, feat)
      if fx then r.btn:SetLabel("Retest (" .. tostring(fx):gsub("5.0.0%-", "") .. ")"); r.btn:SetColor({ .2, .4, .7 })
      else r.btn:SetLabel(cur and LABEL[cur] or "Not tested"); r.btn:SetColor(cur and COLOR[cur] or nil) end
      r.yes:SetLabel(fx and "Fixed" or "Complete"); r.no:SetLabel(fx and "Still" or "Needs looks")
      r.yes:SetColor(fx and { .25, .6, .3 } or COLOR.done); r.no:SetColor(fx and { .7, .25, .25 } or COLOR.look)
      r.yes:SetSelected(not fx and cur == "done"); r.no:SetSelected(not fx and cur == "look")
      if fx then r.name:SetTextColor(1, .7, .3) else r.name:SetTextColor(ns.Theme.C("accent")) end
      f.todo:SetLabel(TW.RetestCount() > 0 and ("To do " .. TW.RetestCount()) or "To do")
    end
    r.btn:SetScript("OnClick", function()
      local cur, nxt = peek(area.key, feat).r, 1
      if needsRetest(area.key, feat) then cur = "none"; nxt = 1 end     -- a retest starts again at Works
      for n, k in ipairs(RESULTS) do if k == cur then nxt = n + 1 end end
      TW.Mark(area.key, feat, RESULTS[nxt] or "")
      paint(); TW.PaintAreas()
      if RESULTS[nxt] == "change" and (r.note:GetText() or "") == "" then r.note:SetFocus() end
    end)
    r.yes:SetScript("OnClick", function() local cur = peek(area.key, feat).r; TW.Mark(area.key, feat, needsRetest(area.key, feat) and "works" or (cur == "done" and "works" or "done")); paint(); TW.PaintAreas() end)
    r.no:SetScript("OnClick", function() local cur = peek(area.key, feat).r; TW.Mark(area.key, feat, needsRetest(area.key, feat) and "broken" or (cur == "look" and "works" or "look")); paint(); TW.PaintAreas() end)
    r.note:SetText(peek(area.key, feat).note or "")
    r.note:SetScript("OnTextChanged", function(s, user) if user then TW.Mark(area.key, feat, nil, s:GetText()) end end)
    paint(); r:Show()
  end
end

function TW.Toggle() local f = TW.win; if f and f:IsShown() then f:Hide() else TW.Show() end end

ns.Mark("Core/TestWindows")

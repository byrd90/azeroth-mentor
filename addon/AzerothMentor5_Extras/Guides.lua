-- Learn guides (ported from the 4.6 Learn pages and Leveling page): Tips, How the game works, Choosing things, Play it safe, Stats explained, and Leveling
-- (where to quest, the road to 60, class quests, leveling tips). One reading window: tabs along the top, cards you scroll. The texts load from the ZoneData folder when it opens;
-- nothing runs while it is closed.
-- Hover a card: the glossary words in it show their meaning (4.6 did this on the words themselves).
-- Differs from 4.6: no Simple / Normal reading switch (the normal text is shown); the Priest guide is the Class guide's job; quests are not ticked off here (the Home Next steps keep track).
local ns = AzerothMentor5NS
local G = {}
ns.Guides = G
local win, pool, items = nil, {}, {}
local tab, sub = "tips", "zones"
local TABS = { { "tips", "Tips" }, { "game", "How the game works" }, { "choose", "Choosing things" }, { "safe", "Play it safe" }, { "stats", "Stats explained" }, { "level", "Leveling" } }
local SUBS = { { "zones", "Where to quest" }, { "road", "Road to 60" }, { "quests", "Class quests" }, { "tips", "Leveling tips" } }
local function data() ns.Load("zd"); return ns.GuideData end
local function me()
  local p = ns.State and ns.State.Player() or {}
  local _, tok = ns.Api.Safe(_G.UnitClass, "player")
  local fac = ns.Api.Safe(_G.UnitFactionGroup, "player")
  return { level = tonumber(p.level) or 1, tok = type(tok) == "string" and tok or nil, faction = type(fac) == "string" and fac or "Alliance" }
end
local function lines(...) local o = {}; for _, x in ipairs({ ... }) do if type(x) == "table" then for _, y in ipairs(x) do o[#o + 1] = y end elseif x then o[#o + 1] = x end end return o end
local I = "Interface\\Icons\\"

-- the cards of the open tab
function G.Items()
  local D, P, out = data(), me(), {}
  if not D then return out end
  if tab == "tips" then
    for _, sec in ipairs(D.TIP_SECTIONS or {}) do
      local first = true
      for _, t in ipairs(D.TIPS or {}) do
        if t.sec == sec.key and not (t.cls and P.tok and not t.cls[P.tok]) then      -- a tip for other classes is left out
          if first then out[#out + 1] = { head = sec.label }; first = false end
          local tag = t.lv and (t.lv[1] .. "-" .. t.lv[2] .. ((P.level >= t.lv[1] and P.level <= t.lv[2]) and "  (you)" or "")) or nil
          if t.pre then tag = tag and (tag .. "  Guide notes") or "Guide notes" end
          out[#out + 1] = { title = t.title, icon = t.icon, tag = tag, body = lines(t.text, t.why and ("Why: " .. t.why)), here = t.lv and P.level >= t.lv[1] and P.level <= t.lv[2] }
        end
      end
    end
  elseif tab == "level" then
    if sub == "zones" then
      local nd = ns.NextData
      local any = false
      for _, z in ipairs(((nd and nd.LEVEL_PATH) or {})[P.faction] or {}) do
        local here = P.level >= z[1] and P.level <= z[2]
        if here or (z[1] > P.level and z[1] <= P.level + 10) then any = true; out[#out + 1] = { title = z[3], icon = I .. "INV_Misc_Map_01", tag = z[1] .. "-" .. z[2] .. (here and "  (you)" or ""), body = lines(z[4]), here = here } end
      end
      if not any then out[#out + 1] = { title = "You are at the top", body = lines("Level 60: dungeons and raids are next."), here = true } end
      if D.PATH_NOTE then out[#out + 1] = { note = D.PATH_NOTE } end
      if D.CONTESTED_NOTE then out[#out + 1] = { note = D.CONTESTED_NOTE } end
    elseif sub == "road" then
      for i, st in ipairs(D.PATH_STAGES or {}) do
        local here = P.level >= st[1] and P.level <= st[2]
        local ls = {}
        local tip = D.PATH_TIPS and P.tok and D.PATH_TIPS[P.tok] and D.PATH_TIPS[P.tok][i]; if tip then ls[#ls + 1] = tip end
        for _, m in ipairs(D.PATH_MILES or {}) do if m[1] >= st[1] and m[1] <= st[2] then ls[#ls + 1] = "Level " .. m[1] .. ": " .. m[2] end end
        out[#out + 1] = { title = "Levels " .. st[1] .. " to " .. st[2], tag = here and "You are here" or (P.level > st[2] and "Done" or nil), body = ls, here = here }
      end
      out[#out + 1] = { note = "Forever milestones use community guide notes. Check the details in your game." }
    elseif sub == "quests" then
      local nd = ns.NextData
      local list = nd and nd.CLASS_QUESTS and P.tok and nd.CLASS_QUESTS[P.tok]
      if not list then out[#out + 1] = { title = "No class quests listed", body = lines("Your class has none on file.") } end
      for _, q in ipairs(list or {}) do if not q.side or q.side == P.faction then out[#out + 1] = { title = q.name, icon = q.icon and (I .. q.icon) or nil, tag = "Level " .. tostring(q.level or "?") .. ((P.level >= (q.level or 0)) and "  (open)" or ""), body = lines(tostring(q.text or "") .. (q.fnote or "")), here = P.level >= (q.level or 0) } end end
    else
      ns.Load("cdata")
      local def = ns.ClassData and ns.ClassData.classes and P.tok and ns.ClassData.classes[P.tok]
      if def and def.levelTips then out[#out + 1] = { head = "Leveling: for your class" }; for _, t in ipairs(def.levelTips) do out[#out + 1] = { title = t } end end
      out[#out + 1] = { head = "Quest or grind?" }; out[#out + 1] = { title = "Quests first", body = lines(D.GRIND_VS_QUEST, D.GRIND_FOREVER) }
      out[#out + 1] = { head = "Between fights" }; out[#out + 1] = { title = "Rest and recover", body = lines(D.DOWNTIME_TIPS, D.DOWNTIME_FOREVER) }
    end
  else
    for _, c in ipairs(D.LIB_CATS or {}) do if c.key == tab and c.blurb then out[#out + 1] = { note = c.blurb } end end
    for _, e in ipairs(D.LIBRARY or {}) do
      if e.cat == tab then
        local okc = not e.classes
        if e.classes then for _, c in ipairs(e.classes) do if c == P.tok then okc = true end end end
        if okc then out[#out + 1] = { title = e.title, icon = e.icon, body = lines(e.normal or e.simple, (e.todoN or e.todo) and ("Try: " .. (e.todoN or e.todo)), e.forever and ("Forever: " .. e.forever)) } end
      end
    end
  end
  return out
end

-- drawing: a pool of card rows stacked in the scroll area
local function row(i)
  local r = pool[i]; if r then return r end
  r = CreateFrame("Frame", nil, win.content); r:EnableMouse(true)
  r:SetScript("OnEnter", function(x)      -- the glossary words in this card, each with its meaning
    local terms = (x.text and ns.Gloss and ns.Gloss.TermsIn(x.text)) or {}
    if #terms == 0 or not GameTooltip then return end
    GameTooltip:SetOwner(x, "ANCHOR_RIGHT"); GameTooltip:SetText("Words in this card", 1, .82, .3)
    for _, e in ipairs(terms) do GameTooltip:AddLine(e.t .. ": " .. e.d, .85, .9, 1, true) end
    GameTooltip:Show()
  end)
  r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints()
  r.ico = r:CreateTexture(nil, "ARTWORK"); r.ico:SetSize(22, 22); r.ico:SetPoint("TOPLEFT", 6, -6); r.ico:SetTexCoord(.07, .93, .07, .93)
  r.t = r:CreateFontString(nil, "OVERLAY", "GameFontNormal"); r.t:SetJustifyH("LEFT"); r.t:SetWordWrap(false)
  r.tag = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); r.tag:SetPoint("TOPRIGHT", -8, -8); r.tag:SetJustifyH("RIGHT")
  r.b = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.b:SetJustifyH("LEFT"); r.b:SetJustifyV("TOP"); ns.Theme.Text(r.b, "text")
  pool[i] = r
  return r
end
function G.Paint()
  if not (win and win:IsShown()) then return end
  items = G.Items()
  -- the buttons wrap onto more rows when the window is narrow (as a tab of the main window)
  local bw = tonumber(win.body:GetWidth()) or 0; if bw < 200 then bw = 620 end
  local top = 6 - (tonumber(ns.Window.Flow(win.tabs, 0, 0, bw, 4, 24)) or -24)
  if tab == "level" then for _, b in ipairs(win.subs) do b:Show() end; top = 6 - (tonumber(ns.Window.Flow(win.subs, 0, -(top - 2), bw, 4, 22)) or -(top + 20)) end
  win.scroll:ClearAllPoints(); win.scroll:SetPoint("TOPLEFT", win.body, "TOPLEFT", 0, -top); win.scroll:SetPoint("BOTTOMRIGHT", win.body, "BOTTOMRIGHT", -2, 0)      -- placed first: measured before that, the first opening drew every card in a narrow strip
  local W = tonumber(win.scroll:GetWidth()) or 0; if W < 300 then W = (tonumber(win:GetWidth()) or 640) - 24 end; W = W - 4
  local y = 0
  for i, it in ipairs(items) do
    local r = row(i); r.text = ((it.title or "") .. " " .. table.concat(it.body or {}, " ")); r:Show(); r:ClearAllPoints(); r:SetPoint("TOPLEFT", win.content, "TOPLEFT", 0, -y); r:SetWidth(W)
    local h
    r.ico:Hide(); r.tag:SetText(""); r.t:ClearAllPoints(); r.b:ClearAllPoints()
    if it.head then
      r.bg:SetColorTexture(0, 0, 0, 0); r.t:SetFontObject("GameFontNormal"); r.t:SetPoint("TOPLEFT", 4, -6); r.t:SetWidth(W - 8); r.t:SetText(it.head); ns.Theme.Text(r.t, "accent"); r.b:SetText(""); h = 28
    elseif it.note then
      r.bg:SetColorTexture(0, 0, 0, 0); r.t:SetText(""); r.b:SetPoint("TOPLEFT", 6, -2); r.b:SetWidth(W - 12); r.b:SetText(it.note); ns.Theme.Text(r.b, "dim")
      h = (tonumber(r.b:GetStringHeight()) or 14) + 8
    else
      ns.Theme.Fill(r.bg, "btn"); r.bg:SetAlpha(it.here and .9 or .45)
      local x = 8
      if it.icon then r.ico:SetTexture(it.icon); r.ico:Show(); x = 34 end
      r.t:SetFontObject("GameFontHighlight"); r.t:SetPoint("TOPLEFT", x, -7); local solo = not it.tag and not (it.body and #it.body > 0); r.t:SetWordWrap(solo); r.tag:SetText(it.tag or ""); r.t:SetWidth(W - x - (solo and 10 or math.max(20, math.ceil(tonumber(r.tag:GetStringWidth()) or 100) + 22))); r.t:SetText(it.title or ""); ns.Theme.Text(r.t, it.here and "accent" or "text")      -- a card that is only a line of text wraps, it is never cut off
      r.tag:SetText(it.tag or ""); ns.Theme.Text(r.tag, "dim")
      local body = table.concat(it.body or {}, "\n")
      r.b:SetPoint("TOPLEFT", x, -26); r.b:SetWidth(W - x - 10); r.b:SetText(body); ns.Theme.Text(r.b, "dim")
      h = (body ~= "" and (26 + (tonumber(r.b:GetStringHeight()) or 14) + 8)) or math.max(30, (tonumber(r.t:GetStringHeight()) or 14) + 16)
    end
    r:SetHeight(h); y = y + h + 4
  end
  for i = #items + 1, #pool do pool[i]:Hide() end
  win.content:SetSize(W, math.max(10, y))
  local need = math.max(200, math.min(560, math.floor(y + top + 44))); if win.fullH ~= need and not win.dragging then win.fullH = need; win:Apply() end      -- as tall as its text, never a big empty window
  local view = tonumber(win.scroll:GetHeight()) or 300
  local maxS = math.max(0, y - view)
  if (tonumber(win.scroll:GetVerticalScroll()) or 0) > maxS then win.scroll:SetVerticalScroll(maxS) end
  for _, b in ipairs(win.tabs) do b:SetSelected(b.key == tab) end
  for _, b in ipairs(win.subs) do b:SetSelected(b.key == sub); b:SetShown(tab == "level") end
end
function G.Open(which, subKey)
  if not ns.Modules.IsOn("guides") then return end
  if not data() then return end
  if which then tab = which end
  if subKey then sub = subKey end
  if not win then
    win = ns.Window.New({ key = "guides", title = "Learn guides", w = 640, h = 560 })
    win.tabs, win.subs = {}, {}; win.TabPaint = function() G.Paint() end
    local x = 0
    for _, t in ipairs(TABS) do
      local w = math.max(60, #t[2] * 6 + 18)
      local b = ns.Window.Button(win.body, t[2], function() tab = t[1]; win.scroll:SetVerticalScroll(0); G.Paint() end, w, 22); b.key = t[1]; b:SetPoint("TOPLEFT", x, 0); x = x + w + 4; win.tabs[#win.tabs + 1] = b
    end
    x = 0
    for _, t in ipairs(SUBS) do
      local w = math.max(60, #t[2] * 6 + 18)
      local b = ns.Window.Button(win.body, t[2], function() sub = t[1]; win.scroll:SetVerticalScroll(0); G.Paint() end, w, 20); b.key = t[1]; b:SetPoint("TOPLEFT", x, -26); x = x + w + 4; win.subs[#win.subs + 1] = b
    end
    win.scroll = CreateFrame("ScrollFrame", nil, win.body)
    win.content = CreateFrame("Frame", nil, win.scroll); win.content:SetSize(560, 10); win.scroll:SetScrollChild(win.content)
    win.scroll:EnableMouseWheel(true)
    win.scroll:SetScript("OnMouseWheel", function(s, d)
      local view, tall = tonumber(s:GetHeight()) or 300, tonumber(win.content:GetHeight()) or 0
      s:SetVerticalScroll(math.max(0, math.min(math.max(0, tall - view), (tonumber(s:GetVerticalScroll()) or 0) - d * 48)))
    end)
    ns.Theme.Watch(win.scroll, function() G.Paint() end)
    win:HookScript("OnShow", G.Paint)
  end
  win:Show(); win:Raise(); G.Paint()
end
function G.Report()
  local D = data(); local P = me()
  local n = {}; for _, t in ipairs(TABS) do local keep = tab; tab = t[1]; local c = 0; for _, it in ipairs(D and G.Items() or {}) do if it.title then c = c + 1 end end; tab = keep; n[#n + 1] = t[2] .. " " .. c end
  return ("Learn guides | module %s | level %d class %s %s | cards: %s | window %s"):format(ns.Modules.StatusText("guides"), P.level, tostring(P.tok), P.faction, table.concat(n, ", "), win and win:IsShown() and "open" or "closed")
end
function G.Preview()
  ns.Preview.Show("guides", "Learn guides preview", function(p)
    p:Box(0, 0, 300, 80, .09, .09, .12, .96); p:Text(8, 6, "Westfall   10-16  (you)", 1, .82, .3); p:Text(8, 24, "From Goldshire, follow the road south-west.", .8, .85, .95); p:Text(8, 46, "Road to 60: levels 10 to 19", 1, .82, .3); p:Text(8, 62, "Talents start: 1 point per level.", .8, .85, .95)
  end)
end
ns.Mark("Extras/Guides")

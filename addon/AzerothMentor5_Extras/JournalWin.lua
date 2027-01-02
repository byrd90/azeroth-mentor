-- The Dungeon journal window (5.0.682, laid out our own way in 5.0.698). Home: one line per dungeon with a small picture and a level ruler: its levels as a bar from 10 to 60, and a mark where you are.
-- A dungeon: a header, then Route (the bosses in the order you meet them, and what the picked one drops), Quests and Map (the game's own floor map). Pickup, Look-ahead and Runs are lists. The data and the rules live in Journal.lua.
-- Pictures are the game's own files, asked for by number (DungeonData/JournalPics.lua). One that a client does not have is skipped: the tile keeps its own dark colour, so it never looks broken.
-- Nothing runs while the window is closed.
local ns = AzerothMentor5NS
local J = ns.Journal
local S, A, W = ns.Settings, ns.Api, ns.Window
local sel, X = J.sel, J.X
local I = "Interface\\Icons\\"
local WHITE, DISC = "Interface\\Buttons\\WHITE8X8", "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local GREEN, GOLD, BLUE, GREY = { .30, .85, .42 }, { 1, .80, .30 }, { .42, .66, 1 }, { .56, .57, .64 }
local QC = { [0] = { .62, .62, .62 }, [1] = { 1, 1, 1 }, [2] = { .12, 1, 0 }, [3] = { .25, .55, 1 }, [4] = { .70, .35, 1 }, [5] = { 1, .5, 0 } }
local win
local C = function(t) return ns.Theme.C(t) end
local function get(k) return S.Get("journal", k) end
local function m() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; return AzerothMentor5DB.m end
local function stars() local d = m(); d.journalStars = d.journalStars or {}; return d.journalStars end
local function txt(p, size, token, bold)
  local fs = W.text(p, size and size >= 16 and "GameFontNormalLarge" or size and size >= 13 and "GameFontNormal" or "GameFontHighlightSmall", token or "text", bold and "title" or nil)
  fs:SetJustifyH("LEFT"); fs:SetWordWrap(false)
  return fs
end
local function hex(c) return ("|cff%02x%02x%02x"):format(c[1] * 255, c[2] * 255, c[3] * 255) end
local function tip(owner, title, lines, link, anchor)
  if not GameTooltip then return end
  GameTooltip:SetOwner(owner, anchor or "ANCHOR_RIGHT")
  if link then pcall(GameTooltip.SetHyperlink, GameTooltip, link) else GameTooltip:SetText(title or "", 1, 1, 1) end
  for _, l in ipairs(lines or {}) do if l and l ~= "" then GameTooltip:AddLine(l, .8, .85, .95, true) end end
  if not link and W.Skin then pcall(W.Skin, GameTooltip) end
  GameTooltip:Show()
end
local function untip() if GameTooltip then GameTooltip:Hide() end end

-- ---------- pictures ----------
local function pics() ns.Load("dj"); return ns.Data and rawget(ns.Data, "JPIC") or { art = {}, face = {} } end
local function hasFile(path) local f = _G.GetFileIDFromPath; if not f then return true end local ok, id = pcall(f, path); return ok and id and id ~= 0 or false end
-- the best picture for a dungeon: file, the part of the file that is picture { l, r, t, b }, width : height. big = the wide header
local function artOf(slug, big)
  if get("art") == false then return nil end
  local a = pics().art[slug]; if not a then return nil end
  local btn = a[1] and hasFile("Interface\\EncounterJournal\\UI-EJ-DUNGEONBUTTON-" .. a[2]) and { a[1], { 0, .6836, 0, .7422 }, 1.81 } or nil
  local scr = a[3] and (not a[4] or hasFile("Interface\\Glues\\LoadingScreens\\LoadScreen" .. a[4])) and { a[3], { .03, .97, .06, .94 }, a[4] and 1.42 or 1.90 } or nil
  if big then return scr or btn end
  return btn or scr
end
J.ArtOf = artOf
-- fills w x h with the middle of the picture, never stretched. cy = where the middle is, 0 top to 1 bottom
local function cover(t, art, w, h, cy)
  local c, want = art[2], w / math.max(1, h)
  local l, r, tp, b = c[1], c[2], c[3], c[4]
  if want > art[3] then local span = (b - tp) * art[3] / want; local mid = tp + (b - tp) * (cy or .5); mid = math.max(tp + span / 2, math.min(b - span / 2, mid)); tp, b = mid - span / 2, mid + span / 2
  else local span = (r - l) * want / art[3]; local mid = (l + r) / 2; l, r = mid - span / 2, mid + span / 2 end
  t:SetTexCoord(l, r, tp, b)
end
-- the tile's own colour, used behind every picture: dark, a little different per dungeon
local function tint(slug)
  local n = 0; for i = 1, #slug do n = (n * 31 + slug:byte(i)) % 360 end
  local h = n / 60; local x = 1 - math.abs(h % 2 - 1)
  local r, g, b = 0, 0, 0
  if h < 1 then r, g = 1, x elseif h < 2 then r, g = x, 1 elseif h < 3 then g, b = 1, x elseif h < 4 then g, b = x, 1 elseif h < 5 then r, b = x, 1 else r, b = 1, x end
  return .10 + r * .11, .11 + g * .10, .14 + b * .12
end
local function shade(t, dir, a1, a2, r, g, b)      -- from alpha a1 (bottom or left) to a2 (top or right)
  t:SetTexture(WHITE); t:SetVertexColor(1, 1, 1, 1)
  r, g, b = r or 0, g or 0, b or 0
  if t.SetGradient and _G.CreateColor and pcall(t.SetGradient, t, dir, _G.CreateColor(r, g, b, a1), _G.CreateColor(r, g, b, a2)) then return end
  t:SetColorTexture(r, g, b, (a1 + a2) / 2)
end
local function paintArt(o, slug, w, h, big)
  o.back:SetColorTexture(tint(slug))
  local art = artOf(slug, big)
  if art then
    o.art:SetTexture(art[1]); cover(o.art, art, w, h, big and .40 or .45); o.art:Show()
  else o.art:Hide() end
end
local function newFace(parent, size, model)
  local f = CreateFrame("Frame", nil, parent); f:SetSize(size, size)
  f.ring = f:CreateTexture(nil, "BACKGROUND"); f.ring:SetPoint("TOPLEFT", -2, 2); f.ring:SetPoint("BOTTOMRIGHT", 2, -2); f.ring:SetTexture(DISC)
  f.disc = f:CreateTexture(nil, "BORDER"); f.disc:SetAllPoints(); f.disc:SetTexture(DISC); f.disc:SetVertexColor(.10, .10, .14)
  f.t = f:CreateTexture(nil, "ARTWORK"); f.t:SetAllPoints()
  f.sk = f:CreateTexture(nil, "ARTWORK"); f.sk:SetPoint("CENTER"); f.sk:SetSize(size * .62, size * .62); f.sk:SetTexture(I .. "INV_Misc_Bone_HumanSkull_01"); f.sk:SetTexCoord(.08, .92, .08, .92); f.sk:SetVertexColor(.75, .75, .8, .85); f.sk:Hide()
  f.wantModel = model
  ns.Theme.Watch(f.ring, function(t) if not f.on then t:SetVertexColor(C("line")) end end)
  function f:Ring(on) f.on = on; if on then f.ring:SetVertexColor(C("accent")) else f.ring:SetVertexColor(C("line")) end end
  -- the boss: the game's journal portrait, else its face (seen by you, or shipped), else (only where asked) the live model, else a skull
  function f:Boss(d, b)
    local id = tonumber(b[2]) or X.seen(b[1]); local t = f.t
    if f.model then f.model:Hide() end
    f.sk:Hide(); t:Show(); t:SetDesaturated(false); t:SetVertexColor(1, 1, 1, 1)
    local c = X.cacheOf(d); local r = c and c[b[1]]
    local p = pics().face[(tostring(b[1]):lower():gsub("[^%w]", ""))]
    if p and hasFile("Interface\\EncounterJournal\\UI-EJ-BOSS-" .. p[2]) then t:SetTexture(p[1]); t:SetTexCoord(.24, .76, 0, 1); return end
    if r and r.icon then t:SetTexture(r.icon); t:SetTexCoord(.24, .76, 0, 1); return end
    local fl = ns.Data and rawget(ns.Data, "FACE"); local face = fl and ((id and fl[id]) or fl[(tostring(b[1]):lower():gsub("^the ", ""):gsub("[^%w]", ""))]) or id and ((m().bossFace and m().bossFace[id]) or (ns.Seed and ns.Seed.mobs and ns.Seed.mobs[id] and ns.Seed.mobs[id].d))
    if face and _G.SetPortraitTextureFromCreatureDisplayID then t:SetTexCoord(0, 1, 0, 1); if pcall(_G.SetPortraitTextureFromCreatureDisplayID, t, face) then return end end
    if id and f.wantModel then
      if f.model == nil then local ok, mm = pcall(CreateFrame, "PlayerModel", nil, f); f.model = ok and type(mm) == "table" and mm.SetCreature and mm or false; if f.model then f.model:SetPoint("TOPLEFT", 3, -3); f.model:SetPoint("BOTTOMRIGHT", -3, 3); f.model:EnableMouse(false) end end
      if f.model then f.model:Show(); if pcall(f.model.SetCreature, f.model, id) then if f.model.SetPortraitZoom then pcall(f.model.SetPortraitZoom, f.model, 1) end t:Hide(); return end f.model:Hide() end
    end
    t:Hide(); f.sk:Show()      -- a picture of its own: a texture with a round mask refuses SetTexCoord from then on (that broke this page in 5.0.682)
  end
  return f
end

-- ---------- small parts ----------
local function pill(parent)      -- a dark see-through label that reads on any picture
  local p = CreateFrame("Frame", nil, parent); p:SetHeight(17); p:SetFrameLevel((parent:GetFrameLevel() or 1) + 2)
  p.bg = W.RTex(p, "BACKGROUND", nil, "small"); p.bg:SetAllPoints()
  p.ic = p:CreateTexture(nil, "ARTWORK"); p.ic:SetSize(12, 12); p.ic:SetPoint("LEFT", 4, 0)
  p.t = txt(p)
  function p:Set(text, col, icon)
    if not text then p:Hide(); return 0 end
    p.bg:SetColorTexture(col[1] * .20, col[2] * .20, col[3] * .20, .88)
    p.t:SetText(text); p.t:SetTextColor(math.min(1, col[1] + .12), math.min(1, col[2] + .12), math.min(1, col[3] + .12))
    p.ic:SetShown(icon and true or false); if icon then p.ic:SetTexture(icon) end
    p.t:SetWidth(0); local tw = math.ceil(tonumber(p.t:GetStringWidth()) or #text * 6); local w = tw + (icon and 26 or 12)
    p.t:ClearAllPoints(); p.t:SetPoint("LEFT", icon and 19 or 6, 0); p:SetWidth(w); p:Show()
    return w
  end
  return p
end
-- a list of same-sized cells with its own scroll bar: mouse wheel, or drag the bar. o = { cw = smallest cell width, h, gap, make = fn(cell), paint = fn(cell, item) , stretch }
local function grid(parent, o)
  local g = CreateFrame("Frame", nil, parent); g.cells, g.items, g.off = {}, {}, 0
  if g.SetClipsChildren then g:SetClipsChildren(true) end
  g.track = g:CreateTexture(nil, "BACKGROUND"); g.track:SetWidth(4); g.track:SetPoint("TOPRIGHT"); g.track:SetPoint("BOTTOMRIGHT"); ns.Theme.Fill(g.track, "btn", .7)
  g.th = CreateFrame("Button", nil, g); g.th:SetWidth(10); g.th.t = g.th:CreateTexture(nil, "ARTWORK"); g.th.t:SetPoint("TOPRIGHT"); g.th.t:SetPoint("BOTTOMRIGHT"); g.th.t:SetWidth(4); ns.Theme.Fill(g.th.t, "accent", .9)
  local function maxOff() return math.max(0, math.ceil(#g.items / g.cols) - g.vis) end
  function g:Go(off) off = math.max(0, math.min(maxOff(), math.floor(off + .5))); if off ~= g.off then g.off = off; untip(); g:Paint() end end
  g:EnableMouseWheel(true); g:SetScript("OnMouseWheel", function(_, d) g:Go(g.off - d * (o.step or 1)) end)
  g.th:SetScript("OnMouseDown", function(s)
    local _, y0 = GetCursorPosition(); local o0 = g.off
    s:SetScript("OnUpdate", function()
      if _G.IsMouseButtonDown and not _G.IsMouseButtonDown("LeftButton") then s:SetScript("OnUpdate", nil); return end
      local _, y = GetCursorPosition(); local k = tonumber(g:GetEffectiveScale()) or 1; local room = (g:GetHeight() or 1) - (s:GetHeight() or 1)
      if room > 0 then g:Go(o0 + (y0 - y) / k / room * maxOff()) end
    end)
  end)
  g.th:SetScript("OnMouseUp", function(s) s:SetScript("OnUpdate", nil) end); g.th:SetScript("OnHide", function(s) s:SetScript("OnUpdate", nil) end)
  g.none = txt(g, 12, "dim"); g.none:SetPoint("TOPLEFT", 8, -10); g.none:SetPoint("TOPRIGHT", -12, -10); g.none:SetWordWrap(true); g.none:Hide()
  g.cols, g.vis = 1, 1
  function g:Set(items, off, none) g.items = items or {}; if off then g.off = off end; g.none:SetText(none or ""); g:Paint() end
  function g:Paint()
    local w, h = tonumber(g:GetWidth()) or 100, tonumber(g:GetHeight()) or 100
    if g.pw then w, h = g.pw, g.ph end
    local gap = o.gap or 6
    g.cols = math.max(1, math.min(o.max or 9, math.floor((w - 10 + gap) / (o.cw + gap))))
    g.vis = math.max(1, math.floor((h + gap) / (o.h + gap)))
    local ch = o.stretch and math.floor((h - (g.vis - 1) * gap) / g.vis) or o.h
    if o.stretch and #g.items <= g.cols * g.vis then ch = math.min(ch, o.h * 1.25) end
    g.off = math.max(0, math.min(g.off, maxOff()))
    local bar = maxOff() > 0
    local cw = math.floor((w - (bar and 10 or 0) - (g.cols - 1) * gap) / g.cols)
    local n = g.cols * g.vis
    for i = 1, math.max(n, #g.cells) do
      local it = i <= n and g.items[g.off * g.cols + i] or nil
      local c = g.cells[i]
      if it and not c then c = CreateFrame("Button", nil, g); g.cells[i] = c; c:RegisterForClicks("AnyUp"); o.make(c) end
      if c then
        c.it = it
        if it then
          c:SetSize(cw, ch); c:ClearAllPoints(); c:SetPoint("TOPLEFT", ((i - 1) % g.cols) * (cw + gap), -math.floor((i - 1) / g.cols) * (ch + gap)); c.w, c.h = cw, ch
          c:Show(); o.paint(c, it)
        else c:Hide() end
      end
    end
    g.none:SetShown(#g.items == 0)
    g.track:SetShown(bar); g.th:SetShown(bar)
    if bar then
      local rows = math.ceil(#g.items / g.cols); local thh = math.max(24, h * g.vis / rows)
      g.th:SetHeight(thh); g.th:ClearAllPoints(); g.th:SetPoint("TOPRIGHT", 0, -(h - thh) * g.off / math.max(1, maxOff()))
    end
  end
  return g
end
local function row(c)      -- the look of a clickable card: quiet fill, accent edge when picked, lighter under the mouse
  c.bg = W.fill(c, "BACKGROUND", "panel", 1, "card"); c.bg:SetAllPoints()
  c.on = c:CreateTexture(nil, "BORDER"); c.on:SetAllPoints(); ns.Theme.Fill(c.on, "accent", .16); c.on:Hide()
  c.bar = c:CreateTexture(nil, "ARTWORK"); c.bar:SetPoint("TOPLEFT"); c.bar:SetPoint("BOTTOMLEFT"); c.bar:SetWidth(3); ns.Theme.Fill(c.bar, "accent", 1); c.bar:Hide()
  c.hl = c:CreateTexture(nil, "BORDER", nil, 1); c.hl:SetAllPoints(); c.hl:SetColorTexture(1, 1, 1, .06); c.hl:Hide()
  c:SetScript("OnEnter", function(s) s.hl:Show(); if s.Tip then s:Tip() end end)
  c:SetScript("OnLeave", function(s) s.hl:Hide(); untip() end)
  function c:Pick(on) c.on:SetShown(on and true or false); c.bar:SetShown(on and true or false) end
end

J.Kit = { txt = txt, hex = hex, tip = tip, untip = untip, shade = shade, pill = pill, grid = grid, row = row, QC = QC, GREEN = GREEN, GOLD = GOLD, GREY = GREY, BLUE = BLUE, artOf = artOf, cover = cover }      -- shared with the Gear and Professions windows
-- ---------- facts for the tiles ----------
local function fitOf(d, lv)
  local lo, hi = tonumber(d.lo), tonumber(d.hi); if not (lo and hi) then return nil end
  if lv < lo then return "soon", lo - lv elseif lv > hi then return "past", lv - hi end return "fits", 0
end
local function openQuests(d)
  local fac, n = X.side(), 0
  for _, q in ipairs(X.questsOf(d)) do if (q[3] == "Both" or q[3] == fac) and not (q.qid and X.doneQuest(q.qid)) then n = n + 1 end end
  return n
end
local facts, factsAt = {}, nil
local function factOf(slug, d)
  local lv = X.level(); if factsAt ~= lv then facts, factsAt = {}, lv end
  local f = facts[slug]
  if not f then
    local lo = tonumber(d.lo) or 0
    f = { q = openQuests(d), up = lv >= lo - 6 and J.Upgrades(d, lv, true) or { now = 0, ahead = {}, items = {} } }
    f.by = {}; for _, it in ipairs(f.up.items) do f.by[it.boss] = (f.by[it.boss] or 0) + 1 end
    facts[slug] = f
  end
  return f
end
function J.Forget() facts = {} end      -- gear, quests or level changed: counted again the next time it is drawn
-- what a search word finds in a dungeon: the dungeon itself, a boss, an item or a quest
local function find(d, w)
  if tostring(d.name):lower():find(w, 1, true) or tostring(d.zone or ""):lower():find(w, 1, true) then return { t = "" } end
  for _, b in ipairs(d.boss) do if tostring(b[1]):lower():find(w, 1, true) then return { t = tostring(b[1]), boss = b } end end
  for _, b in ipairs(d.boss) do local l = X.lootOf(d, b); for i = 2, #l, 2 do if tostring(l[i]):lower():find(w, 1, true) then return { t = tostring(l[i]) .. ", " .. tostring(b[1]), boss = b, item = tonumber(l[i - 1]) } end end end
  for _, q in ipairs(X.questsOf(d)) do if tostring(q[1]):lower():find(w, 1, true) then return { t = tostring(q[1]), quest = q } end end
end

-- ---------- home: the tiles ----------
local function openDungeon(slug, tab, hit)
  sel.dungeon, sel.boss, sel.quest, sel.item = slug, hit and hit.boss or nil, hit and hit.quest or nil, hit and hit.item or nil
  win.tab = (hit and hit.quest and "quests") or tab or "bosses"; J.Paint()
end
local function makeTile(c)
  c.bg = W.fill(c, "BACKGROUND", "panel", 1, "card"); c.bg:SetAllPoints()
  c.back = c:CreateTexture(nil, "BORDER"); c.back:SetPoint("LEFT", 6, 0); c.back:SetSize(84, 48); c.art = c:CreateTexture(nil, "ARTWORK"); c.art:SetAllPoints(c.back)
  c.hl = c:CreateTexture(nil, "BORDER", nil, 1); c.hl:SetAllPoints(); c.hl:SetColorTexture(1, 1, 1, .05); c.hl:Hide()
  c.name = txt(c, 13, "text", true); c.name:SetPoint("TOPLEFT", 100, -7); c.sub = txt(c, 11, "dim"); c.sub:SetPoint("TOPLEFT", 100, -25)
  c.lv = txt(c, 11); c.lv:SetPoint("BOTTOMRIGHT", -10, 6); c.lv:SetJustifyH("RIGHT"); c.lv:SetWidth(40)
  c.rul = c:CreateTexture(nil, "ARTWORK"); c.rul:SetHeight(4); c.rul:SetPoint("BOTTOMLEFT", 100, 10); ns.Theme.Fill(c.rul, "btn", 1)
  c.rng = c:CreateTexture(nil, "ARTWORK", nil, 1); c.rng:SetHeight(4); c.me = c:CreateTexture(nil, "ARTWORK", nil, 2); c.me:SetSize(2, 10); c.me:SetColorTexture(1, 1, 1, .95)
  c.p2, c.p3 = pill(c), pill(c)
  c.star = CreateFrame("Button", nil, c); c.star:SetSize(18, 18); c.star:SetPoint("TOPRIGHT", -6, -6); c.star:SetFrameLevel((c:GetFrameLevel() or 1) + 3)
  c.star.t = c.star:CreateTexture(nil, "OVERLAY"); c.star.t:SetAllPoints(); c.star.t:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_1")
  c.star:SetScript("OnClick", function() local s = stars(); s[c.it.slug] = (not s[c.it.slug]) or nil; J.Paint() end)
  c.star:SetScript("OnEnter", function(s) c.hl:Show(); s:Show(); tip(s, stars()[c.it.slug] and "Unstar" or "Star", { "Starred dungeons come first." }) end)
  c.star:SetScript("OnLeave", function() c.hl:Hide(); untip(); if not stars()[c.it.slug] then c.star:Hide() end end)
  c:SetScript("OnEnter", function(s)
    s.hl:Show(); s.star:Show(); s.star.t:SetAlpha(stars()[s.it.slug] and 1 or .45)
    local d, f = s.it.d, factOf(s.it.slug, s.it.d)
    tip(s, tostring(d.name), { ("Levels %s to %s, %s%s."):format(tostring(d.lo), tostring(d.hi), tostring(d.zone or "?"), d.place and d.place ~= "" and (", " .. d.place) or ""),
      ("%d bosses. %d open quests for you."):format(#d.boss, f.q), f.up.now > 0 and hex(GREEN) .. ("%d armor drops beat what you wear now.|r"):format(f.up.now) or nil, #f.up.ahead > 0 and hex(GOLD) .. ("%d more unlock in the next levels.|r"):format(#f.up.ahead) or nil,
      d.missing and "Only the boss names are known so far." or nil, "Right-click to star it." })
  end)
  c:SetScript("OnLeave", function(s) s.hl:Hide(); if not stars()[s.it and s.it.slug or ""] and not ns.Api.Over(s.star) then s.star:Hide() end untip() end)
  c:SetScript("OnClick", function(s, b) if b == "RightButton" then local t = stars(); t[s.it.slug] = (not t[s.it.slug]) or nil; J.Paint() else openDungeon(s.it.slug, nil, s.it.hit) end end)
end
local function paintTile(c, it)
  local d, lv = it.d, X.level(); local f = factOf(it.slug, d); local fit, gap = fitOf(d, lv)
  paintArt(c, it.slug, 84, 48)
  local col = fit == "fits" and GREEN or fit == "soon" and GOLD or GREY
  c.name:SetText(tostring(d.name)); c.name:SetTextColor(C(fit == "past" and "dim" or "text")); c.sub:SetText(it.hit and it.hit.t ~= "" and (hex(GOLD) .. it.hit.t .. "|r") or tostring(d.zone or ""))
  c.lv:SetText(d.raid and "Raid" or ("%s-%s"):format(tostring(d.lo or "?"), tostring(d.hi or "?"))); c.lv:SetTextColor(col[1], col[2], col[3])
  -- the ruler: level 10 to 60, this dungeon's levels coloured, a white mark where you are
  local rw = math.max(40, c.w - 100 - 56); local function at(v) return rw * math.max(0, math.min(1, ((tonumber(v) or 10) - 10) / 50)) end
  c.rul:SetWidth(rw); local x1, x2 = at(d.lo), at(d.hi); c.rng:ClearAllPoints(); c.rng:SetPoint("LEFT", c.rul, "LEFT", x1, 0); c.rng:SetWidth(math.max(3, x2 - x1)); c.rng:SetColorTexture(col[1], col[2], col[3], .9)
  c.me:ClearAllPoints(); c.me:SetPoint("CENTER", c.rul, "LEFT", at(lv), 0)
  local w3 = c.p3:Set(f.q > 0 and tostring(f.q) or nil, GOLD, "Interface\\GossipFrame\\AvailableQuestIcon"); c.p3:ClearAllPoints(); c.p3:SetPoint("TOPRIGHT", -30, -7)
  local w2 = c.p2:Set(f.up.now > 0 and ("+" .. f.up.now) or nil, GREEN, I .. "INV_Chest_Chain_05"); c.p2:ClearAllPoints(); c.p2:SetPoint("TOPRIGHT", -30 - (w3 > 0 and w3 + 4 or 0), -7)
  c.name:SetWidth(math.max(60, c.w - 100 - 34 - w3 - w2 - (w3 > 0 and 4 or 0) - (w2 > 0 and 4 or 0))); c.sub:SetWidth(math.max(60, c.w - 112))
  c.star:SetShown(stars()[it.slug] and true or false); c.star.t:SetAlpha(1)
end
local function homeItems()
  local out, w = {}, win.word
  local lv, st = X.level(), stars()
  for _, e in ipairs(J.Dungeons(true)) do
    local hit = w and find(e.d, w); local fit, gap = fitOf(e.d, lv)
    if (not w or hit) and (w or win.show == "all" or (win.show == "fits" and fit and gap <= (fit == "soon" and 3 or 0)) or (win.show == "stars" and st[e.slug])) then out[#out + 1] = { slug = e.slug, d = e.d, hit = hit, st = st[e.slug] and 0 or 1, k = #out } end
  end
  table.sort(out, function(a, b) if a.st ~= b.st then return a.st < b.st end return a.k < b.k end)
  return out
end

-- ---------- a dungeon: bosses and their loot ----------
local function makeBoss(c)
  row(c); c.bg:SetAlpha(0); c.bar:ClearAllPoints(); c.bar:SetPoint("BOTTOMLEFT", 8, 0); c.bar:SetPoint("BOTTOMRIGHT", -8, 0); c.bar:SetHeight(2)
  c.way = c:CreateTexture(nil, "BORDER"); c.way:SetHeight(2); ns.Theme.Fill(c.way, "line", 1)      -- the way from boss to boss
  c.face = newFace(c, 36); c.face:SetPoint("TOP", 0, -8)
  c.name = txt(c, 11); c.name:SetPoint("TOP", 0, -48); c.name:SetWordWrap(true); if c.name.SetMaxLines then c.name:SetMaxLines(2) end; c.name:SetJustifyH("CENTER"); c.sub = txt(c, 11, "dim"); c.sub:SetPoint("TOP", c.name, "BOTTOM", 0, -2)      -- a long name takes two lines
  c.p = pill(c); c.p:SetPoint("TOPRIGHT", -2, -1)
  c:SetScript("OnClick", function(s) sel.boss, sel.item = s.it.b, nil; J.Paint() end)
end
local function bossLevel(d, b) local j = X.jx(d); local r = j.bosses and j.bosses[b[1]]; if r and r.level then return r.level end local F = ns.FDB; if F and tonumber(b[2]) then local _, lo, hi = F.Npc(b[2]); return hi or lo end end
local function paintBoss(c, it)
  local d, b = it.d, it.b; local n = math.floor(#X.lootOf(d, b) / 2); local up = factOf(sel.dungeon, d).by[b[1]] or 0; local lv = bossLevel(d, b)
  c.face:Boss(d, b); c:Pick(sel.boss == b); c.face:Ring(sel.boss == b)
  c.way:ClearAllPoints(); c.way:SetPoint("LEFT", c, it.first and "TOP" or "TOPLEFT", 0, -26); c.way:SetPoint("RIGHT", c, it.last and "TOP" or "TOPRIGHT", it.last and 0 or 6, -26); c.way:SetShown(not (it.first and it.last))      -- from the first boss to the last
  c.name:SetWidth(c.w - 4); c.name:SetText(tostring(b[1])); c.sub:SetText(n > 0 and (n .. (n == 1 and " drop" or " drops")) or "-")
  c.p:Set(up > 0 and ("+" .. up) or nil, GREEN, I .. "INV_Chest_Chain_05")
  c.Tip = function(s) tip(s, tostring(b[1]), { lv and ("Level " .. lv) or "", up > 0 and ("%d of its armor drops beat what you wear."):format(up) or nil, b[4] and ("Found in: " .. tostring(b[4])) or nil }) end
end
local function makeLoot(c)
  row(c); c.ed = c:CreateTexture(nil, "BORDER", nil, 2); c.ed:SetSize(36, 36); c.ed:SetPoint("LEFT", 6, 0)
  c.ic = c:CreateTexture(nil, "ARTWORK"); c.ic:SetSize(34, 34); c.ic:SetPoint("CENTER", c.ed, "CENTER"); c.ic:SetTexCoord(.07, .93, .07, .93)
  c.name = txt(c, 12); c.name:SetPoint("TOPLEFT", 50, -8); c.name:SetPoint("TOPRIGHT", -8, -8)
  c.sub = txt(c, 11, "dim"); c.sub:SetPoint("BOTTOMLEFT", 50, 8); c.sub:SetPoint("BOTTOMRIGHT", -8, 8)
  c.p = pill(c); c.p:SetPoint("BOTTOMRIGHT", -7, 7)
  c.Tip = function(s) tip(s, s.it.name, { s.it.chance and ("Drops about %s of the time."):format(s.it.chance) or nil, "Shift-click to link it, Ctrl-click to try it on." }, "item:" .. s.it.id) end
  c:SetScript("OnClick", function(s) local l = select(2, A.Safe(ns.Api.Old.GetItemInfo, s.it.id)); if type(l) == "string" and _G.HandleModifiedItemClick then pcall(_G.HandleModifiedItemClick, l) end end)
end
local function pct(v) v = v * 100; return v >= 10 and ("%.0f%%"):format(v) or v >= 1 and ("%.1f%%"):format(v) or ("%.2f%%"):format(v) end
local function lootItems(d, b)
  local out, l = {}, X.lootOf(d, b); local F = ns.FDB; local D = F and F.Db(true); local lv = X.level()
  for i = 1, #l, 2 do
    local id = tonumber(l[i])
    if id and id > 0 then
      local r = X.itemRow(id, l[i + 1]); local e = D and D.item and D.item[id]
      local q = select(3, A.Safe(ns.Api.Old.GetItemInfo, id)) or (e and tonumber(e[2])) or 1
      local cls, sub = e and tonumber(e[5]), e and tonumber(e[6])
      if not cls then local gi = (_G.C_Item and _G.C_Item.GetItemInfoInstant) or ns.Api.Old.GetItemInfoInstant; if gi then local _, _, _, _, _, c6, c7 = A.Safe(gi, id); cls, sub = tonumber(c6), tonumber(c7) end end      -- not in Mentor's item data: ask the game
      local ok = X.canUse(cls, sub)      -- 5.0.810: weapons too (a paladin was shown crossbows and fist weapons)
      local cp = X.compare(id); local up
      if ok and cp then up = cp.kind == "empty" and "Empty slot" or ("+%d%%"):format((tonumber(cp.pct) or 0) + .5) end
      local ch
      if F and F.Have and F.Have("drop") and tonumber(b[2]) then for _, s in ipairs(F.Sources(id) or {}) do if s.npc == tonumber(b[2]) and s.chance > 0 then ch = pct(s.chance) end end end
      local req = e and tonumber(e[3]) or nil
      if win.usable ~= true or ok then out[#out + 1] = { id = id, name = X.plain(r.a, l[i + 1]), what = r.b, icon = r.icon, q = q, up = up, chance = ch, req = req and req > lv and req or nil, no = not ok, k = i } end
    end
  end
  table.sort(out, function(x, y) if (x.up and 1 or 0) ~= (y.up and 1 or 0) then return x.up ~= nil end if x.no ~= y.no then return not x.no end if x.q ~= y.q then return x.q > y.q end return x.k < y.k end)
  return out
end
local function paintLoot(c, it)
  local q = QC[it.q] or QC[1]
  c.ed:SetColorTexture(q[1], q[2], q[3], .9); c.ic:SetTexture(it.icon); c.name:SetText(it.name); c.name:SetTextColor(q[1], q[2], q[3])
  local s = it.what ~= "" and it.what or "Item"; if it.chance then s = s .. "   " .. it.chance end
  c.sub:SetText(s); c:Pick(sel.item == it.id); c:SetAlpha(it.no and .45 or 1)
  local pw = c.p:Set(it.up or (it.req and ("Level " .. it.req)) or nil, it.up and GREEN or GOLD) or 0
  c.sub:ClearAllPoints(); c.sub:SetPoint("BOTTOMLEFT", 50, 8); c.sub:SetPoint("BOTTOMRIGHT", pw > 0 and -(pw + 13) or -8, 8); if c.sub.SetWordWrap then c.sub:SetWordWrap(false) end      -- the kind of item ends before the pill
end

-- ---------- a dungeon: quests ----------
local function qState(q)
  if q.qid and X.doneQuest(q.qid) then return "Done", GREEN, "Interface\\Buttons\\UI-CheckBox-Check" end
  if X.inQuestLog(q[1]) then return "Taken", BLUE, "Interface\\GossipFrame\\ActiveQuestIcon" end
  if (tonumber(q[2]) or 1) > X.level() then return "Level " .. tostring(q[2]), GREY, "Interface\\GossipFrame\\AvailableQuestIcon" end
  return "Open", GOLD, "Interface\\GossipFrame\\AvailableQuestIcon"
end
local function makeQuest(c)
  row(c); c.ic = c:CreateTexture(nil, "ARTWORK"); c.ic:SetSize(18, 18); c.ic:SetPoint("LEFT", 11, 0)
  c.name = txt(c, 12); c.name:SetPoint("TOPLEFT", 40, -9); c.name:SetPoint("TOPRIGHT", -8, -9)
  c.sub = txt(c, 11, "dim"); c.sub:SetPoint("BOTTOMLEFT", 40, 9)
  c:SetScript("OnClick", function(s) sel.quest = s.it.q; J.Paint() end)
end
local function paintQuest(c, it)
  local q = it.q; local st, col, ic = qState(q)
  c.ic:SetTexture(ic); c.ic:SetDesaturated(col == GREY); c.name:SetText(tostring(q[1])); c.sub:SetText(hex(col) .. st .. "|r" .. (st:find("^Level") and "" or ("   Level " .. tostring(q[2])))); c:Pick(sel.quest == q)
  c.Tip = function(s) tip(s, tostring(q[1]), { q.objective }) end
end
local function makeReward(c)
  makeLoot(c); c.Tip = function(s) if s.it.link then tip(s, nil, nil, s.it.link) else tip(s, s.it.name, { s.it.what }) end end
  c:SetScript("OnClick", function(s) if s.it.link and _G.HandleModifiedItemClick then pcall(_G.HandleModifiedItemClick, s.it.link) end end)
end
local function questItems(d) local fac, out = X.side(), {}; for i, q in ipairs(X.questsOf(d)) do if q[3] == "Both" or q[3] == fac then local st = qState(q); out[#out + 1] = { q = q, o = st == "Done" and 3 or st:find("^Level") and 2 or 1, k = i } end end
  table.sort(out, function(a, b) if a.o ~= b.o then return a.o < b.o end local x, y = tonumber(a.q[2]) or 1, tonumber(b.q[2]) or 1; if x ~= y then return x < y end return a.k < b.k end); return out end

-- ---------- a dungeon: the map ----------
-- the game's floor maps of a dungeon: { { name, id } }. Found by name, so it also works for dungeons that are new in Forever, as soon as the game has a map of them.
local mapIdx
local ALIAS = { ["Sunken Temple"] = { "The Temple of Atal'Hakkar", "Temple of Atal'Hakkar" } }
-- where the game keeps the floor pictures, for a client that has the pictures but does not list the dungeon as a map (5.0.706)
local DIRS = { ["blackfathom-deeps"] = "BlackfathomDeeps", ["blackrock-depths"] = "BlackrockDepths", ["dire-maul-east"] = "DireMaul", ["dire-maul-north"] = "DireMaul", ["dire-maul-west"] = "DireMaul", ["gnomeregan"] = "Gnomeregan", ["lower-blackrock-spire"] = "BlackrockSpire",
  ["upper-blackrock-spire"] = "BlackrockSpire", ["maraudon"] = "Maraudon", ["ragefire-chasm"] = "Ragefire", ["razorfen-downs"] = "RazorfenDowns", ["razorfen-kraul"] = "RazorfenKraul", ["scarlet-monastery-graveyard"] = "ScarletMonastery", ["scarlet-monastery-library"] = "ScarletMonastery",
  ["scarlet-monastery-armory"] = "ScarletMonastery", ["scarlet-monastery-cathedral"] = "ScarletMonastery", ["scholomance"] = "Scholomance", ["shadowfang-keep"] = "ShadowfangKeep", ["stratholme-main-gate"] = "Stratholme", ["stratholme-service-gate"] = "Stratholme",
  ["sunken-temple"] = "TheTempleOfAtalHakkar", ["the-deadmines"] = "TheDeadmines", ["the-stockade"] = "TheStockade", ["uldaman"] = "Uldaman", ["wailing-caverns"] = "WailingCaverns", ["zulfarrak"] = "ZulFarrak" }
local function realFile(path) local id = _G.GetFileIDFromPath and A.Num(A.Safe(_G.GetFileIDFromPath, path)); return id ~= nil and id > 0 end
local function filed(d)      -- { { name, nil, path } }
  local slug; for s, x in pairs(J.Data()) do if x == d then slug = s end end
  local out, dir = {}, slug and DIRS[slug]; if not dir then return out, slug end
  local b = "Interface\\WorldMap\\" .. dir .. "\\" .. dir
  for i = 1, 8 do if realFile(b .. i .. "_1") then out[#out + 1] = { "Floor " .. i, nil, b .. i .. "_" } end end
  if #out == 0 and realFile(b .. "1") then out[1] = { tostring(d.name), nil, b } end
  if #out == 1 then out[1][1] = tostring(d.name) end
  return out, slug
end
local function wing(n) return X.norm(tostring(n):match("%((.-)%)") or n) end      -- "Scarlet Monastery (Armory)" is the floor "Armory"
local function floors(d)
  local out, M = {}, _G.C_Map
  if M and M.GetMapChildrenInfo and M.GetMapInfo then
    if not mapIdx then
      mapIdx = {}
      local T = _G.Enum and _G.Enum.UIMapType; local kinds = { T and T.Dungeon or 4, T and T.Micro or 5, T and T.Orphan or 6 }
      for _, root in ipairs({ 946, 947 }) do for _, k in ipairs(kinds) do for _, x in ipairs(A.Safe(M.GetMapChildrenInfo, root, k, true) or {}) do if type(x) == "table" and x.name then local n = X.norm(x.name); mapIdx[n] = mapIdx[n] or {}; mapIdx[n][#mapIdx[n] + 1] = x.mapID end end end end
      for id = 1, 3200 do local x = A.Safe(M.GetMapInfo, id); if type(x) == "table" and x.name and x.name ~= "" then local n = X.norm(x.name); mapIdx[n] = mapIdx[n] or {}; local dup; for _, v in ipairs(mapIdx[n]) do if v == id then dup = true end end if not dup then mapIdx[n][#mapIdx[n] + 1] = id end end end
    end
    local base = tostring(d.name):gsub("%s*%(.-%)", ""); base = base:gsub("^Lower ", ""):gsub("^Upper ", "")
    local seen = {}
    local function add(nm, id) if id and not seen[id] and M.GetMapArtLayers and (A.Safe(M.GetMapArtLayers, id) or {})[1] then seen[id] = true; out[#out + 1] = { nm, id } end end
    local group = {}
    for _, id in ipairs(mapIdx[X.norm(d.name)] or mapIdx[X.norm(base)] or ALIAS[d.name] and (mapIdx[X.norm(ALIAS[d.name][1])] or mapIdx[X.norm(ALIAS[d.name][2])]) or {}) do
      local gid = M.GetMapGroupID and A.Safe(M.GetMapGroupID, id)
      local mem = gid and M.GetMapGroupMembersInfo and A.Safe(M.GetMapGroupMembersInfo, gid)
      if type(mem) == "table" and #mem > 0 then for _, x in ipairs(mem) do group[#group + 1] = { x.name, x.mapID } end else group[#group + 1] = { nil, id } end
    end
    -- only the floors our bosses are on, in boss order; a wing's data names its floors
    for _, b in ipairs(d.boss) do if b[4] then
      for _, g in ipairs(group) do if g[1] and (X.norm(g[1]) == X.norm(b[4]) or X.norm(g[1]) == wing(b[4])) then add(tostring(b[4]), g[2]) end end
      for _, id in ipairs(mapIdx[X.norm(b[4])] or {}) do add(tostring(b[4]), id) end
    end end
    if #out == 0 then for _, g in ipairs(group) do add(g[1] or tostring(d.name), g[2]) end end
  end
  if #out == 0 then out = filed(d) end
  if #out == 0 then local have = {}; for _, b in ipairs(d.boss) do if b[4] and not have[b[4]] then have[b[4]] = true; out[#out + 1] = { tostring(b[4]) } end end end
  return out
end
J.Floors = floors
local function onFloor(b, fl, all) return b[4] and (#all == 1 or X.norm(b[4]) == X.norm(fl[1])) end
local function paintMap(p, d)
  local all = floors(d); local pick = 1
  if win.floor and win.floor <= #all then pick = win.floor end
  if sel.boss and sel.boss[4] and win.floorFor ~= sel.boss then for i, fl in ipairs(all) do if onFloor(sel.boss, fl, all) then pick = i break end end; win.floorFor = sel.boss end
  win.floor = pick
  local fl = all[pick]; local w, h = p.pw, p.ph
  local x = 0
  for i = 1, math.max(#all, #p.fb) do
    local b = p.fb[i]
    if all[i] and not b then b = W.Button(p, "", function(s) win.floor = s.i; J.Paint() end, 60, 20); b.noIcon = true; p.fb[i] = b end
    if b then b.i = i; b:SetShown(#all > 1 and all[i] ~= nil); if all[i] and #all > 1 then b:SetLabel(all[i][1]); local bw = W.FitButton(b, 50, 16) or 80; b:ClearAllPoints(); b:SetPoint("TOPLEFT", x, 0); x = x + bw + 4; b:SetSelected(i == pick) end end
  end
  local top = #all > 1 and 26 or 0
  local layer = fl and fl[2] and (A.Safe(_G.C_Map.GetMapArtLayers, fl[2]) or {})[1]
  local tiles = layer and A.Safe(_G.C_Map.GetMapArtLayerTextures, fl[2], 1)
  if not tiles and fl and fl[3] then layer = { layerWidth = 1002, layerHeight = 668, tileWidth = 256, tileHeight = 256 }; tiles = {}; for i = 1, 12 do tiles[i] = fl[3] .. i end end
  local lw, lh = layer and layer.layerWidth or 1002, layer and layer.layerHeight or 668
  local k = math.min(w / lw, (h - top) / lh); local mw, mh = lw * k, lh * k
  p.map:ClearAllPoints(); p.map:SetPoint("TOPLEFT", math.floor((w - mw) / 2), -top - math.floor((h - top - mh) / 2)); p.map:SetSize(mw, mh)
  local n = 0
  if type(tiles) == "table" and #tiles > 0 then
    local cols = math.ceil(lw / layer.tileWidth)
    for i, f in ipairs(tiles) do
      n = i; local t = p.tx[i]; if not t then t = p.map:CreateTexture(nil, "BACKGROUND", nil, 1); p.tx[i] = t end
      t:SetTexture(f); t:SetSize(layer.tileWidth * k, layer.tileHeight * k); t:ClearAllPoints(); t:SetPoint("TOPLEFT", ((i - 1) % cols) * layer.tileWidth * k, -math.floor((i - 1) / cols) * layer.tileHeight * k); t:Show()
    end
  end
  for i = n + 1, #p.tx do p.tx[i]:Hide() end
  -- no floor map in the game (the new dungeons): the dungeon's own picture behind the bosses, never a bare grid (5.0.706)
  local back = n == 0 and artOf(sel.dungeon or "", true) or nil
  if not p.art then p.art = p.map:CreateTexture(nil, "BACKGROUND", nil, 2); p.art:SetAllPoints() end
  p.art:SetShown(back ~= nil); if back then p.art:SetTexture(back[1]); cover(p.art, back, mw, mh, .45); p.art:SetAlpha(.55) end
  p.plain:SetShown(n == 0); for _, t in ipairs(p.lines) do t:SetShown(n == 0 and not back) end
  if n == 0 then for i, t in ipairs(p.lines) do t:ClearAllPoints(); if i <= 9 then t:SetSize(1, mh); t:SetPoint("TOPLEFT", mw * i / 10, 0) else t:SetSize(mw, 1); t:SetPoint("TOPLEFT", 0, -mh * (i - 9) / 7) end end end
  local cnt = 0
  local placed = false; for _, b in ipairs(d.boss) do if tonumber(b[5]) and tonumber(b[6]) then placed = true end end
  local row = not placed and n == 0      -- nobody knows where they stand: a row in the order you meet them
  for i, b in ipairs(d.boss) do
    if row or (fl and tonumber(b[5]) and tonumber(b[6]) and onFloor(b, fl, all)) then
      cnt = cnt + 1; local pn = p.pins[cnt]
      if not pn then
        pn = CreateFrame("Button", nil, p.map); pn:SetSize(32, 32); pn:SetFrameLevel((p.map:GetFrameLevel() or 1) + 3); pn.face = newFace(pn, 30); pn.face:SetPoint("CENTER"); pn.face:EnableMouse(false)
        pn.nb = pill(pn); pn.nb:SetPoint("BOTTOM", 0, -9)
        pn:SetScript("OnEnter", function(s) tip(s, s.i .. ". " .. tostring(s.b[1]), { "Click for its drops." }) end); pn:SetScript("OnLeave", untip)
        pn:SetScript("OnClick", function(s) sel.boss = s.b; win.tab = "bosses"; J.Paint() end)
        p.pins[cnt] = pn
      end
      pn.b, pn.i = b, i; pn:ClearAllPoints(); pn:SetPoint("CENTER", p.map, "TOPLEFT", row and mw * i / (#d.boss + 1) or mw * tonumber(b[5]) / 100, row and -mh / 2 or -mh * tonumber(b[6]) / 100)
      pn.face:Boss(d, b); pn.face:Ring(sel.boss == b); pn.nb:Set(tostring(i), sel.boss == b and GREEN or GOLD); pn:Show()
    end
  end
  for i = cnt + 1, #p.pins do p.pins[i]:Hide() end
  p.none:ClearAllPoints(); p.none:SetPoint("BOTTOM", p.map, "BOTTOM", 0, 10)
  p.none:SetText(n > 0 and "" or row and cnt > 0 and "The game has no floor map of this dungeon. These are the bosses in order, not where they stand." or cnt == 0 and "No floor map or bosses known for this dungeon yet." or "The game has no floor map of this dungeon. The picture is not a map; the boss spots are from the guide."); p.none:SetShown(n == 0)
end

-- ---------- the entrance ----------
local doors = {}
local function door(d)
  if doors[d] ~= nil then return doors[d] or nil end
  doors[d] = false
  local M, E = _G.C_Map, _G.C_EncounterJournal
  if M and M.GetMapChildrenInfo and E and E.GetDungeonEntrancesForMap then
    local z, nd = X.norm(d.zone), X.norm((tostring(d.name):gsub("%s*%(.-%)", "")))
    for _, x in ipairs(A.Safe(M.GetMapChildrenInfo, 946, _G.Enum and _G.Enum.UIMapType and _G.Enum.UIMapType.Zone or 3, true) or {}) do
      if type(x) == "table" and x.name and X.norm(x.name) == z then
        for _, e in ipairs(A.Safe(E.GetDungeonEntrancesForMap, x.mapID) or {}) do
          if type(e) == "table" and e.position and X.norm(e.name) == nd then doors[d] = { x.mapID, e.position.x * 100, e.position.y * 100 } end
        end
      end
    end
  end
  return doors[d] or nil
end

-- ---------- the lists: Pickup, Look-ahead, Runs ----------
local function makeLine(c)
  row(c); c.acc = c:CreateTexture(nil, "ARTWORK", nil, 1); c.acc:SetPoint("TOPLEFT"); c.acc:SetPoint("BOTTOMLEFT"); c.acc:SetWidth(3)
  c.ic = c:CreateTexture(nil, "ARTWORK"); c.ic:SetSize(38, 22); c.ic:SetPoint("LEFT", 9, 0)
  c.a = txt(c, 12); c.b = txt(c, 11, "dim"); c.p = pill(c); c.p:SetPoint("RIGHT", -8, 0); c.ics = {}
  c:SetScript("OnClick", function(s) if s.it.click then s.it.click() end end)
end
local function paintLine(c, e)
  local head = e.head; c.bg:SetAlpha(head and 0 or 1)
  local x = head and 4 or 12
  c.acc:SetShown(e.accent and not head or false); if e.accent then c.acc:SetColorTexture(e.accent[1], e.accent[2], e.accent[3], 1) end
  local art = e.slug and artOf(e.slug)
  c.ic:SetShown((art or e.icon) and true or false)
  if art then c.ic:SetSize(44, 22); c.ic:SetTexture(art[1]); cover(c.ic, art, 44, 22, .45); x = 60 elseif e.icon then c.ic:SetSize(20, 20); c.ic:SetTexture(e.icon); c.ic:SetTexCoord(.07, .93, .07, .93); x = 36 end
  c.a:SetText(e.a or ""); c.a:ClearAllPoints(); c.a:SetPoint("LEFT", x, 0); if head then c.a:SetTextColor(C("accent")) else c.a:SetTextColor(C("text")) end
  local pw = e.chip and c.p:Set(e.chip[1], e.chip[2]) or (c.p:Set(nil) or 0)
  c.b:SetText(e.b or ""); local full = not e.b and not e.icons; local col = math.floor(c.w * .50)
  c.a:SetWidth(full and (c.w - x - pw - 16) or (col - x - 8)); c.b:ClearAllPoints(); c.b:SetPoint("LEFT", col, 0)
  local bw = e.b and math.min(math.ceil(tonumber(c.b:GetStringWidth()) or 0) + 4, c.w - col - pw - 16) or 0; c.b:SetWidth(math.max(1, bw))
  local ix = col + bw + 6; local n = e.icons and math.max(0, math.min(#e.icons, math.floor((c.w - pw - 14 - ix) / 22))) or 0
  for i = 1, math.max(n, #c.ics) do
    local ib = c.ics[i]
    if i <= n and not ib then ib = CreateFrame("Button", nil, c); ib:SetSize(20, 20); ib.t = ib:CreateTexture(nil, "ARTWORK"); ib.t:SetAllPoints(); ib.t:SetTexCoord(.07, .93, .07, .93); ib:SetScript("OnEnter", function(s) tip(s, nil, nil, s.link) end); ib:SetScript("OnLeave", untip); c.ics[i] = ib end
    if ib then ib:SetShown(i <= n); if i <= n then ib.t:SetTexture(e.icons[i][1] or I .. "INV_Misc_QuestionMark"); ib.link = e.icons[i][2]; ib:ClearAllPoints(); ib:SetPoint("LEFT", ix + (i - 1) * 22, 0) end end
  end
  c.Tip = (e.tip or e.link) and function(s) tip(s, e.tip and e.tip[1], e.tip and { unpack(e.tip, 2) }, e.link and not e.tip and e.link or nil) end or nil
end

-- ---------- the window ----------
local TOP = { { "dungeons", "Dungeons", I .. "INV_Misc_Book_09" }, { "pickup", "Pickup", I .. "INV_Misc_Note_02" }, { "ahead", "Ahead", I .. "INV_Misc_Spyglass_02" }, { "runs", "Runs", I .. "INV_Misc_PocketWatch_01" } }
local SUB = { { "bosses", "Route", I .. "Ability_Tracking" }, { "quests", "Quests", I .. "INV_Misc_Note_01" }, { "map", "Map", I .. "INV_Misc_Map_01" } }
local TIPS = { dungeons = "Every dungeon with its levels on a ruler. The white mark is you. Green: it fits your level.", pickup = "Every dungeon quest you can pick up now, in the order to do them.", ahead = "Dungeon armor that beats yours and unlocks in the next levels.", runs = "Your past runs: time, group and drops.",
  bosses = "The bosses in order, and what each can drop.", quests = "The quests for this dungeon, who gives them and what you get.", map = "The floor map with the bosses on it.",
  all = "Every dungeon.", fits = "Dungeons for your level, and the ones within 3 levels.", stars = "The dungeons you starred.", usable = "Only show drops your class can use: armor and weapons.", entrance = "An arrow leads you to the entrance." }
local function iconButton(p, e, fn, w)
  local b = W.Button(p, e[2], fn, w or 92, 24); b.key = e[1]; b.noIcon = true; b.alignLeft = 27
  b.ic = b:CreateTexture(nil, "OVERLAY"); b.ic:SetSize(16, 16); b.ic:SetPoint("LEFT", 6, 0); b.ic:SetTexture(e[3]); b.ic:SetTexCoord(.08, .92, .08, .92); if b.place then pcall(b.place, b) end
  W.Tip(b, e[2], TIPS[e[1]], "ANCHOR_BOTTOM"); return b
end
local function build()
  win = W.New({ key = "journal", title = "Dungeons", w = 900, h = 610, resize = "both", minW = 660, minH = 430 }); J.win = win
  win.tab, win.show = "dungeons", get("show") or "all"
  local p = win.body
  win.top = {}; for i, e in ipairs(TOP) do local b = iconButton(p, e, function() if e[1] == "dungeons" then sel.dungeon = nil end win.tab = e[1]; J.Paint() end, 98); b:SetPoint("TOPLEFT", (i - 1) * 102, 0); win.top[i] = b end
  win.box = CreateFrame("EditBox", nil, p); win.box:SetSize(180, 24); win.box:SetPoint("TOPRIGHT", 0, 0); win.box:SetAutoFocus(false); win.box:SetFontObject("ChatFontNormal"); win.box:SetTextInsets(24, 6, 0, 0); win.box:SetMaxLetters(40)
  win.box.bg = W.fill(win.box, "BACKGROUND", "field", 1, "small"); win.box.bg:SetAllPoints()
  win.box.ic = win.box:CreateTexture(nil, "OVERLAY"); win.box.ic:SetSize(14, 14); win.box.ic:SetPoint("LEFT", 6, -1); win.box.ic:SetTexture("Interface\\Common\\UI-Searchbox-Icon")
  win.box.ph = txt(win.box, 11, "dim"); win.box.ph:SetPoint("LEFT", 25, 0); win.box.ph:SetText("Search")
  local function changed(s)
    local v = tostring(s:GetText() or ""):lower():gsub("^%s+", ""):gsub("%s+$", ""); win.box.ph:SetShown(v == "" and not s:HasFocus()); v = #v >= 2 and v or nil
    if v ~= win.word then win.word = v; if v then sel.dungeon = nil; win.tab = "dungeons" end win.home.off = 0; ns.Ev.Coalesce("journalfind", .15, J.Paint) end
  end
  win.box:SetScript("OnTextChanged", changed); win.box:SetScript("OnEditFocusGained", function() win.box.ph:Hide() end); win.box:SetScript("OnEditFocusLost", changed)
  win.box:SetScript("OnEscapePressed", function(s) s:SetText(""); s:ClearFocus() end); win.box:SetScript("OnEnterPressed", function(s) s:ClearFocus() end)
  W.Tip(win.box, "Search", "A dungeon, boss, drop or quest.", "ANCHOR_BOTTOM")
  win.f = {}; local prev
  for i, e in ipairs({ { "stars", "Starred" }, { "fits", "Fits" }, { "all", "All" } }) do
    local b = W.Button(p, e[2], function() win.show = e[1]; S.Set("journal", "show", e[1]); win.home.off = 0; J.Paint() end, i == 1 and 62 or 44, 24); b.key = e[1]; b.noIcon = true; W.Tip(b, e[2], TIPS[e[1]], "ANCHOR_BOTTOM")
    if prev then b:SetPoint("RIGHT", prev, "LEFT", -4, 0) else b:SetPoint("RIGHT", win.box, "LEFT", -8, 0) end; prev = b; win.f[i] = b
  end
  win.home = grid(p, { cw = 330, h = 60, gap = 6, max = 4, make = makeTile, paint = paintTile })
  win.lines = grid(p, { cw = 5000, h = 28, gap = 3, step = 3, make = makeLine, paint = paintLine })
  -- a dungeon's page
  local g = CreateFrame("Frame", nil, p); win.page = g
  local h = CreateFrame("Frame", nil, g); win.hero = h; h:SetPoint("TOPLEFT"); h:SetPoint("TOPRIGHT"); h:SetHeight(84)
  h.back = h:CreateTexture(nil, "BACKGROUND"); h.back:SetAllPoints(); h.art = h:CreateTexture(nil, "BORDER"); h.art:SetAllPoints()
  h.s1 = h:CreateTexture(nil, "ARTWORK"); h.s1:SetAllPoints(); shade(h.s1, "HORIZONTAL", .92, .05); h.s2 = h:CreateTexture(nil, "ARTWORK", nil, 1); h.s2:SetPoint("BOTTOMLEFT"); h.s2:SetPoint("BOTTOMRIGHT"); h.s2:SetHeight(56); shade(h.s2, "VERTICAL", .80, 0)
  h.ln = h:CreateTexture(nil, "OVERLAY"); h.ln:SetPoint("BOTTOMLEFT"); h.ln:SetPoint("BOTTOMRIGHT"); h.ln:SetHeight(2); ns.Theme.Fill(h.ln, "accent", .8)
  h.name = txt(h, 18, "text", true); h.name:SetPoint("TOPLEFT", 16, -8); h.name:SetTextColor(1, 1, 1); h.name.am5big = true
  h.sub = txt(h, 12); h.sub:SetPoint("TOPLEFT", 16, -32); h.sub:SetTextColor(.84, .86, .92)
  h.p = { pill(h), pill(h), pill(h) }
  h.star = CreateFrame("Button", nil, h); h.star:SetSize(20, 20); h.star:SetPoint("TOPRIGHT", -12, -12); h.star.t = h.star:CreateTexture(nil, "OVERLAY"); h.star.t:SetAllPoints(); h.star.t:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_1")
  h.star:SetScript("OnClick", function() local s = stars(); s[sel.dungeon] = (not s[sel.dungeon]) or nil; J.Paint() end); W.Tip(h.star, "Star", "Starred dungeons come first on the Dungeons page.", "ANCHOR_LEFT")
  win.sub = {}; for i, e in ipairs(SUB) do local b = W.Button(g, e[2], function() win.tab = e[1]; J.Paint() end, 70, 22); b.key = e[1]; b.noIcon = true; b.flat = true; b:SetLabel(e[2]); W.Tip(b, e[2], TIPS[e[1]], "ANCHOR_BOTTOM"); b:SetPoint("TOPLEFT", h, "BOTTOMLEFT", (i - 1) * 74, -5); win.sub[i] = b end
  h.go = iconButton(h, { "entrance", "Entrance", I .. "Ability_Tracking" }, function() local d = J.Data()[sel.dungeon]; local e = d and door(d); if e then X.lead(tostring(d.name), e[1], e[2], e[3]) end end, 96); h.go:SetPoint("BOTTOMRIGHT", -10, 11)
  win.left = CreateFrame("Frame", nil, g)
  win.bosses = grid(g, { cw = 104, h = 100, gap = 6, max = 20, make = makeBoss, paint = paintBoss })
  win.quests = grid(win.left, { cw = 5000, h = 46, gap = 5, make = makeQuest, paint = paintQuest })
  win.side = {}; for i, f in ipairs({ "Alliance", "Horde" }) do
    local b = W.Button(win.left, f, function() m().journalSide = f; sel.quest = nil; J.Forget(); J.Paint() end, 90, 22); b.key = f; b.noIcon = true; b.alignLeft = 27; b:SetPoint("TOPLEFT", (i - 1) * 94, 0)
    b.ic = b:CreateTexture(nil, "OVERLAY"); b.ic:SetSize(16, 16); b.ic:SetPoint("LEFT", 6, 0); b.ic:SetTexture(f == "Alliance" and I .. "INV_BannerPVP_02" or I .. "INV_BannerPVP_01"); b.ic:SetTexCoord(.08, .92, .08, .92); if b.place then pcall(b.place, b) end; W.Tip(b, f, "Show the quests for this side.", "ANCHOR_BOTTOM"); win.side[i] = b
  end
  local r = CreateFrame("Frame", nil, g); win.right = r; r.bg = W.fill(r, "BACKGROUND", "panel", .55, "card"); r.bg:SetAllPoints()
  r.face = newFace(r, 62, true); r.face:SetPoint("TOPLEFT", 14, -12)
  r.name = txt(r, 16, "text", true); r.sub = txt(r, 12, "dim")
  r.use = W.Button(r, "Usable", function() win.usable = not win.usable; S.Set("journal", "usable", win.usable); J.Paint() end, 66, 22); r.use.noIcon = true; r.use:SetPoint("TOPRIGHT", -12, -14); W.Tip(r.use, "Usable", TIPS.usable, "ANCHOR_BOTTOM"); win.usable = get("usable") == true
  r.map = W.Button(r, "Map", function() win.floorFor = nil; win.tab = "map"; J.Paint() end, 54, 22); r.map.noIcon = true; r.map:SetPoint("RIGHT", r.use, "LEFT", -4, 0); W.Tip(r.map, "Map", "Show where this boss stands.", "ANCHOR_BOTTOM")
  r.lead = W.Button(r, "Lead", function() local q = sel.quest; local a, x, y, n = X.giverSpot(q and q.qid); if a then X.lead(tostring(q[1]) .. (n and (" (" .. n .. ")") or ""), a, x, y) end end, 60, 22); r.lead.noIcon = true; r.lead.primary = true; r.lead:SetPoint("TOPRIGHT", -12, -14); W.Tip(r.lead, "Lead", "An arrow leads you to the person who gives this quest.", "ANCHOR_BOTTOM")
  win.loot = grid(r, { cw = 250, h = 50, gap = 6, max = 3, make = makeLoot, paint = paintLoot })
  r.secs = {}; for i = 1, 5 do local s = { h = txt(r, 11, "accent"), t = txt(r, 12) }; s.t:SetWordWrap(true); s.t:SetJustifyV("TOP"); r.secs[i] = s end
  win.rew = grid(r, { cw = 220, h = 48, gap = 6, max = 3, make = makeReward, paint = paintLoot })
  r.none = txt(r, 12, "dim"); r.none:SetPoint("CENTER"); r.none:SetJustifyH("CENTER")
  local mp = CreateFrame("Frame", nil, r); win.mapf = mp; mp.fb, mp.tx, mp.pins, mp.lines = {}, {}, {}, {}
  mp.map = CreateFrame("Frame", nil, mp); mp.plain = mp.map:CreateTexture(nil, "BACKGROUND"); mp.plain:SetAllPoints(); ns.Theme.Fill(mp.plain, "bg", .9)
  for i = 1, 15 do local t = mp.map:CreateTexture(nil, "BORDER"); ns.Theme.Fill(t, "line", .55); mp.lines[i] = t end
  mp.none = txt(mp.map, 12, "text"); mp.none:SetPoint("CENTER"); mp.none:SetJustifyH("CENTER")
  win.OnApply = function() if win:IsShown() and not win.painting then J.Paint() end end; win.OnResize = win.OnApply
  win:HookScript("OnShow", function() J.Forget(); J.Paint() end)
end
local function place(f, x, y, w, h, to) f:ClearAllPoints(); f:SetPoint("TOPLEFT", to or f:GetParent(), "TOPLEFT", x, -y); f:SetSize(math.max(10, w), math.max(10, h)); f.pw, f.ph = math.max(10, w), math.max(10, h) end
local function detailQuest(r, d, w, h)
  local q = sel.quest; local y = 12
  r.name:ClearAllPoints(); r.name:SetPoint("TOPLEFT", 16, -y); r.name:SetWidth(w - 100); r.name:SetText(q and tostring(q[1]) or ""); r.sub:ClearAllPoints(); r.sub:SetPoint("TOPLEFT", 16, -y - 23)
  local rew = {}
  if q then
    local st, col = qState(q); r.sub:SetText(hex(col) .. st .. "|r   Level " .. tostring(q[2]) .. "   " .. (q[3] == "Both" and "Both sides" or tostring(q[3])))
    y = 62
    local gm, _, _, npc = X.giverSpot(q.qid); r.lead:SetShown(gm and st ~= "Done" and st ~= "Taken" or false)
    local start = q.start or npc
    local extra = {}; if q.xp then extra[#extra + 1] = hex(BLUE) .. q.xp .. " XP|r" end if q.money then extra[#extra + 1] = tostring(q.money) end if q.rep then extra[#extra + 1] = q.rep .. " reputation" end
    local list = { { "Objective", q.objective }, { "Start", start }, { "Turn in", q.turnin }, { "Reward", #extra > 0 and table.concat(extra, "   ") or nil }, { "Note", q.unsure and "Which side can take it is not clear in the data." or nil } }
    if not q.objective and not start and not q.turnin then list[1][2] = "Details are not known yet." end
    local n = 0
    for _, e in ipairs(list) do if e[2] and e[2] ~= "" then n = n + 1; local s = r.secs[n]
      s.h:SetText(e[1]); s.h:ClearAllPoints(); s.h:SetPoint("TOPLEFT", 16, -y); s.h:Show(); s.t:SetWidth(w - 32); s.t:SetText(tostring(e[2])); s.t:ClearAllPoints(); s.t:SetPoint("TOPLEFT", 16, -y - 16); s.t:Show()
      y = y + 16 + math.max(14, math.ceil(tonumber(s.t:GetStringHeight()) or 14)) + 12 end end
    for i = n + 1, 5 do r.secs[i].h:Hide(); r.secs[i].t:Hide() end
    for i, it in ipairs(q.choose or {}) do
      local nm = type(it) == "table" and it[1] or it; local n2, link, ql, _, _, _, _, _, _, tex = A.Safe(ns.Api.Old.GetItemInfo, nm)
      rew[i] = { id = -i, name = tostring(n2 or nm), what = type(it) == "table" and it[2] or "Choose one", icon = tex or I .. "INV_Misc_QuestionMark", q = tonumber(ql) or 2, link = type(link) == "string" and link or nil }
    end
  end
  win.rew:SetShown(#rew > 0); if #rew > 0 then place(win.rew, 14, y, w - 28, h - y - 12, r); win.rew:Set(rew, 0) end
end
function J.Paint()
  if not win or win.painting then return end
  win.painting = true
  local ok, err = pcall(function()
    local bw = (tonumber(win:GetWidth()) or 900) - 16; local bh = (tonumber(win:GetHeight()) or 610) - W.HeadH() - 14
    local tab = win.tab; local d = sel.dungeon and J.Data()[sel.dungeon] or nil
    if (tab == "bosses" or tab == "quests" or tab == "map" or tab == "loot" or tab == "quest" or tab == "guide") and not d then tab = "dungeons" end
    tab = (tab == "loot" or tab == "guide") and "bosses" or tab == "quest" and "quests" or tab; win.tab = tab
    local inD = tab == "bosses" or tab == "quests" or tab == "map"; local list = tab == "pickup" or tab == "ahead" or tab == "runs"
    for _, b in ipairs(win.top) do b:SetSelected(b.key == tab or (inD and b.key == "dungeons")) end
    for _, b in ipairs(win.f) do b:SetShown(tab == "dungeons"); b:SetSelected(b.key == win.show and not win.word) end
    win.home:SetShown(tab == "dungeons"); win.lines:SetShown(list); win.page:SetShown(inD)
    local y = 32
    if tab == "dungeons" then
      place(win.home, 0, y, bw, bh - y); local its = homeItems()
      local first
      if not win.went and win.show == "all" and not win.word then      -- the first look starts at the first dungeon that fits your level
        win.went = true; local lv = X.level(); for i, it in ipairs(its) do if fitOf(it.d, lv) == "fits" then first = i break end end
      end
      win.home:Set(its, nil, win.word and "Nothing found." or win.show == "stars" and "No starred dungeons yet. Right-click a tile to star it." or "No dungeon fits your level.")
      if first then win.home:Go(math.floor((first - 1) / win.home.cols)) end
    elseif list then
      place(win.lines, 0, y, bw, bh - y); if win.lastList ~= tab then win.lines.off = 0; win.lastList = tab end; win.lines:Set(J.Rows(), nil, "Nothing here yet.")
    else
      place(win.page, 0, y, bw, bh - y); local ph = bh - y
      local h, f, lv = win.hero, factOf(sel.dungeon, d), X.level(); local fit, gap = fitOf(d, lv)
      local hh = 84; h:SetHeight(hh); paintArt(h, sel.dungeon, bw, hh, true)
      h.name:SetText(tostring(d.name)); h.sub:SetText(tostring(d.zone or "") .. (d.place and d.place ~= "" and (", " .. d.place) or ""))
      local x = 16
      for i, e in ipairs({ { d.raid and ("Raid, level " .. tostring(d.lo or 60)) or ("Level %s-%s"):format(tostring(d.lo or "?"), tostring(d.hi or "?")), fit == "fits" and GREEN or fit == "soon" and GOLD or GREY }, { f.up.now > 0 and (f.up.now .. (f.up.now == 1 and " upgrade" or " upgrades")) or nil, GREEN, I .. "INV_Chest_Chain_05" }, { f.q > 0 and (f.q .. (f.q == 1 and " quest" or " quests")) or nil, GOLD, "Interface\\GossipFrame\\AvailableQuestIcon" } }) do
        local pw = h.p[i]:Set(e[1], e[2], e[3]); h.p[i]:ClearAllPoints(); h.p[i]:SetPoint("BOTTOMLEFT", x, 9); if pw > 0 then x = x + pw + 5 end
      end
      h.star.t:SetAlpha(stars()[sel.dungeon] and 1 or .35); h.go:SetShown(door(d) and true or false)
      for _, b in ipairs(win.sub) do b:SetSelected(b.key == tab) end
      local lw = math.max(220, math.min(300, math.floor(bw * .32))); local top = hh + 34; local rh = ph - top; local rw = bw - lw - 8
      local isB, isQ, isM = tab == "bosses", tab == "quests", tab == "map"
      if not isQ then lw, rw = -8, bw end      -- only Quests has a list at the left; the route sits on top, the map has the whole width
      local per = math.max(1, math.floor((bw + 6) / 110)); local bh2 = isB and math.min(2, math.ceil(#d.boss / per)) * 106 or 0; top = top + bh2; rh = rh - bh2
      place(win.left, 0, top, math.max(10, lw), rh, win.page); local r = win.right; place(r, lw + 8, top, rw, rh, win.page)
      if not isQ then if not sel.boss then sel.boss = d.boss[1] end
      elseif not sel.quest then local q1 = questItems(d)[1]; sel.quest = q1 and q1.q or nil end
      win.bosses:SetShown(isB); win.left:SetShown(isQ); win.quests:SetShown(isQ); for _, b in ipairs(win.side) do b:SetShown(isQ); b:SetSelected(b.key == X.side()) end
      win.loot:SetShown(isB); win.rew:Hide(); win.mapf:SetShown(isM); r.face:Hide(); r.use:SetShown(isB); r.lead:Hide(); r.name:SetShown(not isM); r.sub:SetShown(not isM); r.none:SetText("")
      for i = 1, 5 do if not isQ then r.secs[i].h:Hide(); r.secs[i].t:Hide() end end
      if win.lastD ~= sel.dungeon then win.lastD = sel.dungeon; win.bosses.off, win.quests.off, win.floor, win.floorFor = 0, 0, nil, nil end
      if isQ then
        place(win.quests, 0, 28, lw, rh - 28, win.left); local its = questItems(d); win.quests:Set(its, nil, #X.questsOf(d) == 0 and "No quests known yet." or "No quests for this side."); r.map:Hide()
        detailQuest(r, d, rw, rh)
        if not sel.quest then for i = 1, 5 do r.secs[i].h:Hide(); r.secs[i].t:Hide() end r.sub:SetText(""); r.none:SetText("Pick a quest.") end
      else
        if isB then place(win.bosses, 0, hh + 34, bw, bh2 - 6, win.page) end; local its = {}; for k, b in ipairs(d.boss) do its[#its + 1] = { d = d, b = b, first = k == 1, last = k == #d.boss } end; win.bosses:Set(its, nil, "No bosses known yet.")
        local b = sel.boss
        r.map:SetShown(isB and b and b[4] and true or false); r.use:SetSelected(win.usable)
        if isB and b then
          local blv = bossLevel(d, b); 
          r.name:ClearAllPoints(); r.name:SetPoint("TOPLEFT", 14, -12); r.name:SetWidth(rw - 160); r.name:SetText(tostring(b[1])); r.sub:ClearAllPoints(); r.sub:SetPoint("TOPLEFT", 14, -34)
          r.sub:SetText((blv and ("Level " .. blv) or "") .. (b[4] and ((blv and "   " or "") .. tostring(b[4])) or ""))
          local l = lootItems(d, b); if win.lootFor ~= b then win.loot.off = 0; win.lootFor = b end
          place(win.loot, 12, 56, rw - 24, rh - 66, r); win.loot:Set(l, nil, #X.lootOf(d, b) == 0 and "Its drops are not known yet." or "Nothing here your class can wear.")
          if sel.item then for i, it in ipairs(l) do if it.id == sel.item and win.itemFor ~= sel.item then win.itemFor = sel.item; win.loot:Go(math.floor((i - 1) / win.loot.cols)) end end end
        elseif isM then place(win.mapf, 10, 10, rw - 20, rh - 20, r); paintMap(win.mapf, d) end
      end
    end
  end)
  win.painting = nil
  if not ok then error(err, 0) end
end
local function pending()      -- item names, drop chances and gear answers arrive a moment after the first look
  if win and win:IsShown() and win.tab ~= "runs" then J.Forget(); J.Paint() end
end
function J.Open(slug)
  if not ns.Modules.IsOn("journal") then return end
  if not win then build() end
  local here = slug or J.Here()
  if here and J.Data()[here] then sel.dungeon, sel.boss, sel.quest = here, nil, nil; win.tab = "bosses"; X.fetch(J.Data()[here]) end
  if win:IsShown() then J.Paint() else win:Show() end
  win:Raise()
  if ns.FDB and ns.FDB.Need then ns.FDB.Need({ "item", "drop", "qg", "npc", "spm" }, pending) end
  ns.Sched.After(1.6, pending)
end
function J.Tab(k) J.Open(); if win then win.tab = k; J.Paint() end end      -- open straight on a tab (the Runs link, tests)
function J.Pictures()      -- for the check report: which of the game's pictures this client has
  local n, b, s, miss, fc, fm = 0, 0, 0, {}, 0, 0
  for slug, a in pairs(pics().art) do n = n + 1
    if a[1] then if hasFile("Interface\\EncounterJournal\\UI-EJ-DUNGEONBUTTON-" .. a[2]) then b = b + 1 else miss[#miss + 1] = a[2] end end
    if a[4] and hasFile("Interface\\Glues\\LoadingScreens\\LoadScreen" .. a[4]) then s = s + 1 end end
  for _, p in pairs(pics().face) do if hasFile("Interface\\EncounterJournal\\UI-EJ-BOSS-" .. p[2]) then fc = fc + 1 else fm = fm + 1 end end
  local mp, no = 0, {}; for _, e in ipairs(J.Dungeons()) do local fl = floors(e.d); if fl[1] and (fl[1][2] or fl[1][3]) then mp = mp + 1 else no[#no + 1] = e.d.name end end
  local t = CreateFrame("Frame"):CreateTexture(); local new = {}
  for slug, a in pairs(pics().art) do if not a[1] then local okT, r = pcall(t.SetTexture, t, a[3]); new[#new + 1] = slug .. "=" .. tostring(okT and r) end end
  table.sort(miss); table.sort(new)
  return ("Pictures: %d dungeons, %d journal tiles, %d loading screens, boss portraits %d (missing %d)\nMissing tiles: %s\nNew dungeons: %s\nFloor maps: %d dungeons; none for: %s"):format(n, b, s, fc, fm, #miss > 0 and table.concat(miss, ", ") or "none", table.concat(new, ", "), mp, table.concat(no, ", "))
end
ns.Mark("Extras/JournalWin")

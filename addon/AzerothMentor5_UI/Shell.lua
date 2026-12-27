-- Core/Shell: the main window, built from the picked design (Home 3A Prism, window/cards/Minimal 1C Obsidian, Settings 1B, Professions 3D).
-- Left menu (each area keeps one colour everywhere), a page on the right. Home = a hero tile plus a grid of area tiles. Pages are blank until their feature is ready
-- except Home, Settings and Professions; the rest say what will move in. "Icons / titles only" (Minimal) is in the window's ... options and shrinks
-- the menu to an icon rail and the tiles to icon + title.
local ns = AzerothMentor5NS   -- shared with the core add-on (a companion gets its own private table otherwise)
local S = {}
ns.Shell = S

-- area colours (Prism) : chip colour; the dark chip background is that colour mixed into the panel
local AREAS = {
  { key = "home", label = "Home", c = nil, ic = "Interface\\Icons\\INV_Misc_Note_01", hint = "Everything you need now, on one page." },
  { key = "pinned", label = "Pinned", c = { .914, .725, .286 }, ic = "Interface\\Icons\\INV_Misc_Gem_01", sh = "Guides and tools", hint = "Your pinned guides and tools." },
  { key = "features", label = "Features", c = { .42, .8, .93 }, ic = "Interface\\Icons\\INV_Misc_Spyglass_02", sh = "Everything it does", hint = "Everything Mentor can do. Click a tile to go to it." },
  { key = "combat", label = "Combat", c = { .937, .545, .482 }, ic = "Interface\\Icons\\INV_Sword_04", sh = "Press, recap", hint = "What to press, recap, coach, alerts.", test = "nextpress" },
  { key = "world", label = "World", c = { .31, .765, .69 }, ic = "Interface\\Icons\\INV_Misc_Map_01", sh = "Quests, vendors", hint = "Quests, zones, vendors, fishing, loot.", test = "vendor" },
  { key = "gear", label = "Gear", c = { .941, .627, .353 }, ic = "Interface\\Icons\\INV_Misc_Bag_08", sh = "Upgrades, bags", hint = "Upgrade arrows, bags, sell and buy plans.", test = "gear" },
  { key = "profs", label = "Professions", c = { .725, .635, .949 }, ic = "Interface\\Icons\\Trade_Engraving", sh = "Guides, crafts", hint = "Guides, crafts and recipes." },
  { key = "me", label = "Me", c = { .498, .698, .969 }, ic = "Interface\\Icons\\Spell_Holy_PowerWordShield", sh = "Talents, trainer", hint = "Talents, trainer, class pages, keybinds.", test = "talents" },
  { key = "learn", label = "Learn", c = { .576, .824, .494 }, ic = "Interface\\Icons\\INV_Misc_Book_09", sh = "Guides, tour", hint = "Guides and the tour.", test = "classguide" },
  { key = "tools", label = "Tools", c = { .651, .729, .839 }, ic = "Interface\\Icons\\Trade_Engineering", sh = "Checks, reminders", hint = "Mail, addons, party, macros, reports and utilities.", test = "checks" },
  { key = "settings", label = "Settings", c = { .749, .765, .812 }, ic = "Interface\\Icons\\INV_Misc_Gear_01", hint = "Look, windows, features." },
  { key = "dev", label = "Dev tools", c = { .9, .4, .78 }, ic = "Interface\\Icons\\INV_Misc_Gear_02", hint = "Testing and debug tools." },
}
S.areas = AREAS
local DBGC, DEVC = { .42, .14, .34 }, { .30, .12, .44 }      -- the colours of the tester (Debug) and author (Dev) tools: magenta and violet. No normal area uses either, so they never pass for normal features
local PROFS = { "Alchemy", "Blacksmithing", "Enchanting", "Engineering", "Herbalism", "Leatherworking", "Mining", "Skinning", "Tailoring", "Cooking", "First Aid", "Fishing" }

local function cfg() return ns.Window.cfg("shell") end
-- a menu button that opens a window also closes it: the first click opens, the next click (while what it opened is still up) hides it again.
-- What a click opened is what is shown after it and was not before (Mentor windows and cards, ns.Window.all), looked at once more 0.3 s later for a window that opens a moment after.
-- Shift-click is left alone (pins), and a button that opens nothing (a switch, a page) never has anything to close.
local OPENED = {}
local function upNow() local s = {}; for _, w in ipairs(ns.Window.all or {}) do if w ~= S.win and w.IsShown and w:IsShown() == true then s[w] = true end end return s end
-- a feature's settings in a window of their own (the Settings button on a feature page): movable, scrolls when long, same controls as the page
local setWins = {}
-- 5.0.692: a tooltip stands beside the window, never on the page it explains: menu entries on the outside of the menu, everything else at the window's other side, or under the thing itself when that is too far away.
-- It hangs from its top edge, so a long one grows downward and stays on the screen.
function S.TipAt(o)
  local tt = GameTooltip; tt:SetOwner(o, "ANCHOR_NONE"); tt:ClearAllPoints()
  local w = o; while w.GetParent and w:GetParent() and w:GetParent() ~= UIParent do w = w:GetParent() end
  local es, us = tonumber(o:GetEffectiveScale()) or 1, tonumber(UIParent:GetEffectiveScale()) or 1
  local wl, wr, ol, ob, ot, orr = tonumber(w:GetLeft()), tonumber(w:GetRight()), tonumber(o:GetLeft()), tonumber(o:GetBottom()), tonumber(o:GetTop()), tonumber(o:GetRight())
  if not (wl and wr and ol and ob and ot and orr) then tt:SetPoint("TOPLEFT", o, "BOTTOMLEFT", 0, -4); return end
  local room, sw = 330, (tonumber(UIParent:GetWidth()) or 1024) * us
  local left, right = wl * es > room * us, sw - wr * es > room * us
  local menu = S.win and S.win.nav and ol < (tonumber(S.win.nav:GetRight()) or 0) and w == S.win
  if menu and left then tt:SetPoint("TOPRIGHT", o, "TOPLEFT", (wl - ol) - 6, 0)
  elseif right and (wr - orr) < 340 then tt:SetPoint("TOPLEFT", o, "TOPRIGHT", (wr - orr) + 6, 0)
  elseif left and (ol - wl) < 340 then tt:SetPoint("TOPRIGHT", o, "TOPLEFT", (wl - ol) - 6, 0)
  elseif ob * es > 220 * us then tt:SetPoint("TOPLEFT", o, "BOTTOMLEFT", 0, -4)
  else tt:SetPoint("BOTTOMLEFT", o, "TOPLEFT", 0, 4) end
end
local swBtn      -- the on/off switch button (defined with the feature page below)
-- light up the row of a setting the search opened, and bring it into view
local function showHit(w)
  local h = ns.SettingsUI and ns.SettingsUI.hit; if not h then return end; ns.SettingsUI.hit = nil
  local t = w.hitT; if not t then t = w.setf:CreateTexture(nil, "ARTWORK", nil, -7); w.hitT = t end
  t:ClearAllPoints(); t:SetPoint("TOPLEFT", h, "TOPLEFT", -3, 1); t:SetPoint("BOTTOMRIGHT", h, "BOTTOMRIGHT", 3, -1); local r, g, b = ns.Theme.C("accent"); t:SetColorTexture(r, g, b, .38); t:Show()
  w.hitN = (w.hitN or 0) + 1; local n = w.hitN; ns.Sched.After(3, function() if w.hitN == n then t:Hide() end end)
  local top, ht, view = tonumber(w.setf:GetTop()), tonumber(h:GetTop()), tonumber(w.sc:GetHeight()) or 0
  if top and ht then local y = top - ht; local max = math.max(0, (tonumber(w.setf:GetHeight()) or 0) - view); w.sc:SetVerticalScroll(y > view - 40 and math.min(max, y - 60) or 0) end
end
local function settingsWindow(key, title)
  local M = ns.Modules
  local d = M.Get(key) or {}
  local w = setWins[key]
  if not w then
    w = ns.Window.New({ key = "mset_" .. key, title = title .. " settings", w = 430, h = 360 })
    w.sc = CreateFrame("ScrollFrame", nil, w.body); w.sc:EnableMouseWheel(true)
    w.setf = CreateFrame("Frame", nil, w.sc); w.sc:SetScrollChild(w.setf); w.setf:SetWidth(396); w.setf:SetHeight(200)
    w.sc:SetScript("OnMouseWheel", function(sc, dl) local max = math.max(0, (w.setf:GetHeight() or 0) - (sc:GetHeight() or 0)); sc:SetVerticalScroll(math.max(0, math.min(max, (sc:GetVerticalScroll() or 0) - dl * 40))) end)
    setWins[key] = w
  end
  -- the switches sit on top: Enabled, and Detect when another addon can do the same (a small feature has no page of its own, so they live here)
  local en = swBtn(w.body, "en", "Enabled", M.Enabled(key), "Switches this feature on or off. While off nothing of it runs.", function() M.SetEnabled(key, not M.Enabled(key)); settingsWindow(key, title) end)
  en:ClearAllPoints(); en:SetPoint("TOPLEFT", 0, 0)
  local hdr = 26
  if w.body.sw_det then w.body.sw_det:Hide() end
  if d.detect then
    local dt = swBtn(w.body, "det", "Detect " .. d.detect[1] .. (#d.detect > 1 and (" +" .. (#d.detect - 1)) or ""), M.DetectOn(key), "When another addon already does this and is loaded, Mentor stays out of the way so nothing is shown twice. Looks for: " .. table.concat(d.detect, ", "), function() M.SetDetect(key, not M.DetectOn(key)); settingsWindow(key, title) end)
    dt:ClearAllPoints(); dt:SetPoint("TOPLEFT", en, "TOPRIGHT", 6, 0)
  end
  -- Preview (the live look of it) and, in Debug mode, Open test marks: the buttons a feature page had
  local row2 = {}
  if d.preview and d.status == "on" and M.Enabled(key) then
    local pv = w.pv or ns.Window.Button(w.body, "Preview", nil, 70, 20); w.pv = pv; pv:SetLabel("Preview"); pv:Show()
    pv:SetScript("OnClick", function() M.Load(key, true); local ok, e = pcall(d.preview); if not ok then ns.Err("preview " .. key, e) end end)
    row2[#row2 + 1] = pv
  elseif w.pv then w.pv:Hide() end
  if ns.DebugUI() then
    local tm = w.tm or ns.Window.Button(w.body, "Open test marks", nil, 110, 20); w.tm = tm; tm:SetLabel("Open test marks"); tm:SetColor(DBGC); tm:Show()
    tm:SetScript("OnClick", function() ns.TestWin.Show(key) end)
    row2[#row2 + 1] = tm
  elseif w.tm then w.tm:Hide() end
  -- 5.0.740: in Dev mode, the default for new installs is saved from here too (only the full feature pages had the button)
  local D = ns.DevUI() and ns.Settings.List(key)[1] and ns.Load("tools") and ns.Defaults; local dit = D and D.ForModule(key)
  if dit then
    local ds = w.ds or ns.Window.Button(w.body, "Default: changed", nil, 112, 20); w.ds = ds; local dr = w.dr or ns.Window.Button(w.body, "Resets", nil, 128, 20); w.dr = dr
    local function paintD()
      local i = D.ForModule(key); if not i then return end
      local st = D.Status(i); ds:SetLabel(st == "set, same as now" and "Default: saved" or st == "set, differs now" and "Default: changed" or "Set default"); ds:SetColor(DEVC); ds:SetSelected(st == "set, same as now")
      local t, c = D.ForceText(i.key); dr:SetLabel((t:gsub(" %(.*$", ""))); dr:SetColor(c or DEVC)
    end
    w.paintD = paintD
    if not w.dsOn then
      w.dsOn = true; ds:RegisterForClicks("LeftButtonUp", "RightButtonUp")
      ns.Window.Tip(ds, "Default", "Click: these settings as they are now become the default for new installs. Right-click: clear it. Saved on this PC until you copy all defaults (Dev tools > Defaults).", "ANCHOR_TOP")
      ns.Window.Tip(dr, "Resets", "On: players who update get this feature put back to the default, once.", "ANCHOR_TOP")
      ns.Settings.OnChange(key, "msetdefault", function() if w:IsShown() and w.ds:IsShown() and w.paintD then w.paintD() end end)
    end
    ds:SetScript("OnClick", function(_, b) local i = D.ForModule(key); if not i then return end if b == "RightButton" then D.ClearDefault(i) else D.SetDefault(i) end paintD() end)
    dr:SetScript("OnClick", function() local i = D.ForModule(key); if i then D.ToggleForce(i); paintD() end end)
    ds:Show(); dr:Show(); paintD(); row2[#row2 + 1] = ds; row2[#row2 + 1] = dr
  else if w.ds then w.ds:Hide(); w.dr:Hide() end end
  -- 5.0.406: the feature's own buttons (Show a sample, Open ..., Reset ...) live here too, so a feature with no page of its own is still reachable
  local function diagL(label) local l = tostring(label):lower(); return l:find("check$") or l:find("checks$") or l:find("report$") or l:find("status$") or l:find("^probe") or l:find("^test ") or l:find("check list$") or l:find("^glow status") or false end
  w.acts = w.acts or {}
  local n = 0
  if d.status == "on" and M.Enabled(key) then
    for _, act in ipairs(d.actions or {}) do
      local dg = diagL(act[1])
      if not dg or ns.DebugUI() then
        n = n + 1
        local b = w.acts[n]; if not b then b = ns.Window.Button(w.body, "", nil, 110, 20); w.acts[n] = b end
        b:SetWidth(260); b:SetLabel(act[1]); local tw = tonumber(b.text and b.text.GetStringWidth and b.text:GetStringWidth()) or (#act[1] * 6.5)
        b:SetWidth(math.max(60, math.ceil(tw) + 22)); b:SetColor(dg and DBGC or nil); b.need = not dg; b:Show()
        b:SetScript("OnClick", function() M.Load(key, true); local ok, e = pcall(act[2]); if not ok then ns.Err("button " .. act[1], e) end end)
        row2[#row2 + 1] = b
      end
    end
  end
  for i = n + 1, #w.acts do w.acts[i]:Hide() end
  if #row2 > 0 then local bt = ns.Window.Flow(row2, 0, -hdr, 396, 6, 22); hdr = math.max(hdr + 28, -(tonumber(bt) or 0) + 6) end
  -- another addon does this job and is running: say so here, on the page, and dim the buttons that would do nothing
  local by; if M.Status(key) == "other" then local lo = (_G.C_AddOns and _G.C_AddOns.IsAddOnLoaded) or _G.IsAddOnLoaded; for _, nm in ipairs(d.detect or {}) do if not by and lo and ns.Api.Safe(lo, nm) == true then by = nm end end end
  if not w.aside then w.aside = w.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); w.aside:SetJustifyH("LEFT"); w.aside:SetWidth(396) end
  for _, b in ipairs(w.acts) do b:SetAlpha((by and b.need) and .45 or 1) end
  if by then
    w.aside:ClearAllPoints(); w.aside:SetPoint("TOPLEFT", 2, -hdr - 2); w.aside:SetTextColor(1, .78, .3); w.aside:SetText(by .. " is on, so Mentor leaves this to it. Switch Detect off to use Mentor's."); w.aside:Show()
    hdr = hdr + math.max(14, tonumber(w.aside:GetStringHeight()) or 14) + 8
  else w.aside:Hide() end
  w.sc:ClearAllPoints(); w.sc:SetPoint("TOPLEFT", 0, -hdr); w.sc:SetPoint("BOTTOMRIGHT", -6, 0)
  local used = tonumber(ns.SettingsUI.Draw(w.setf, key, 396, nil, true)) or 200
  w.setf:SetHeight(used + 8)
  w.fullH = math.min(used + 56 + hdr, 560); w:Apply(); w:Show(); if w.Raise then w:Raise() end
  if ns.SettingsUI.hit then showHit(w) end
end
function S.OpenSetting(key, setting)      -- a feature's settings window, on the tab with this setting, with its row lit up
  local d = ns.Modules.Get(key); if not d then return end
  ns.Modules.Load(key, true); if ns.Load then pcall(ns.Load, "ui") end
  for _, sp in ipairs(ns.Settings.List(key) or {}) do if sp.key == setting and ns.SettingsUI then ns.SettingsUI.want = { key, sp.tab or "General", setting } end end
  settingsWindow(key, d.label or key)
end
local function popT(token, fn)
  return function(...)
    if _G.IsShiftKeyDown and _G.IsShiftKeyDown() == true then return fn(...) end
    local prev = OPENED[token]
    if prev then
      OPENED[token] = nil
      local any = false
      for w in pairs(prev) do if w:IsShown() == true then w:Hide(); any = true end end
      if any then return end
    end
    local before, rec = upNow(), {}
    OPENED[token] = rec
    local r = fn(...)
    for w in pairs(upNow()) do if not before[w] then rec[w] = true end end
    ns.Sched.After(.3, function() if OPENED[token] == rec then for w in pairs(upNow()) do if not before[w] then rec[w] = true end end end end)
    return r
  end
end
-- Dev mode "Look defaults": a page (area key), a tile ("t:" .. its title) or the greeting ("hello") can have its own colour: look.col[id] = an accent key (class, theme, pink ...)
local function colOv(id) local d = _G.AzerothMentor5DB; local t = d and d.look and d.look.col; return t and id and t[id] or nil end
S.ColOv = colOv
local seenTiles = {}   -- tiles painted so far: id -> title (the Look defaults window lists them)
S.seenTiles = seenTiles
local function overOf(a) return a.ov or colOv(a.key) end
local function chip(a) local o = overOf(a); if o then local c = ns.Theme.AccentRGB(o); return c[1], c[2], c[3] end if a.c then return a.c[1], a.c[2], a.c[3] end local c = ns.Theme.AccentRGB(); return c[1], c[2], c[3] end
-- an area colour mixed into the panel by k. Prism: the mock-up's own colours for that area (Theme.AreaMix snaps k to fill / hairline / chip)
local function tint(a, k)
  local r, g, b = chip(a)
  if ns.Theme.Prism() then return ns.Theme.AreaMix(overOf(a) and "none" or (a.key ~= "home" and a.key or (a.c and "none" or "home")), k, { r, g, b }) end
  local pr, pg, pb = ns.Theme.C("panel"); return pr + (r - pr) * k, pg + (g - pg) * k, pb + (b - pb) * k
end
S.Tint = tint
S.AREAS = AREAS
-- rounded shapes in Prism (square in the other themes): ns.Window.RTex
local function RT(parent, layer, sub, kind, opts) return ns.Window.RTex(parent, layer, sub, kind, opts) end
local function prism() return ns.Theme.Prism() end
-- the line-icon colour on an area chip: the area colour (Prism, exactly as the mock-up) or a little lighter (the other themes)
local function icoRGB(r, g, b) if prism() then return r, g, b end return r + (1 - r) * .25, g + (1 - g) * .25, b + (1 - b) * .25 end

-- Icons come in two styles, the user's choice (Look window): "line" = thin line-art glyphs from glyphs.tga (tinted), "game" = the game's own icons.
-- GLYPH maps a game icon path (or a word in it) to a cell of the 8x8 atlas (left to right, top to bottom).
local ATLAS = "Interface\\AddOns\\AzerothMentor5_UI\\glyphs"
local GLYPH = { home = 1, pinned = 2, combat = 3, world = 4, bag = 5, hammer = 6, person = 7, book = 8, grid = 9, sun = 10, code = 11, target = 12, talents = 13, shield = 14, mappin = 15, door = 16, keyboard = 17, coin = 18, bulb = 19, list = 20, check = 21, star = 22, bell = 23, scroll = 24 }
local BYPATH = { { "Note_01", "home" }, { "Gem_01", "pinned" }, { "Sword", "combat" }, { "MeleeDamage", "combat" }, { "Map_01", "mappin" }, { "Bag", "bag" }, { "Trade_", "hammer" }, { "Book", "book" }, { "Gear_01", "sun" }, { "Gear_02", "code" }, { "Marksmanship", "target" }, { "PowerWordShield", "talents" }, { "Shield", "shield" }, { "Key_03", "door" }, { "Coin", "coin" }, { "Spyglass", "target" }, { "Note_0", "list" }, { "Gizmo", "grid" }, { "BattleShout", "bell" }, { "Wrench", "code" } }
local TITLEKEY = { Keybinds = "keyboard", Talents = "talents", Bags = "bag", Gear = "shield", ["Where to quest"] = "mappin", Dungeons = "door", Professions = "hammer", ["What to press"] = "combat", ["Gear worth buying"] = "coin", ["Did you know?"] = "bulb" }
local function iconStyle() local d = _G.AzerothMentor5DB; return (d and d.look and d.look.iconStyle) or "line" end
S.IconStyle = iconStyle
local function glyphFor(path, key)
  if key and GLYPH[key] then return GLYPH[key] end
  local p = type(path) == "string" and path or ""
  if not key and p:find("Icons\\Trade_", 1, true) then return nil end   -- 5.0.388: each profession keeps its own game icon (they all became one hammer next to Cooking and First Aid, which had theirs)
  for _, m in ipairs(BYPATH) do if p:find(m[1], 1, true) then return GLYPH[m[2]] end end
  return (type(path) ~= "string" or path == "") and GLYPH.grid or nil   -- nil: no line glyph for it, the game icon is used instead of one generic grid
end
-- paint any icon texture in the chosen style. path = the game icon, key = optional glyph name, (r,g,b) = line colour
-- Dev mode "Icon defaults": look.iconOv[id] = { line = a cell of the line atlas (1-64), game = a game icon (path or file id) } replaces one icon in that style
local seenIcons = {}   -- id -> { path, label }: every icon painted so far (the Icon defaults window lists them)
S.seenIcons = seenIcons
local function iconOv(id) local d = _G.AzerothMentor5DB; local t = d and d.look and d.look.iconOv; return t and id and t[id] or nil end
S.IconOv = iconOv
local function setIconTex(tex, path, key, r, g, b, id)
  id = id or key or (type(path) == "string" and path) or nil
  if id and not seenIcons[id] then seenIcons[id] = { path = path, key = key } end
  local ov = iconOv(id)
  local line = iconStyle() == "line"
  if not line and ov and ov.game then path = ov.game end
  local ovl = ov and tonumber(ov.line)
  local gl = (line and (ovl or glyphFor(path, key))) or ((not line and ovl and not ov.game) and ovl or nil)      -- a line glyph you picked shows in either style unless you also picked a game icon for the game style
  if gl then
    local i = gl - 1; local cx, cy = (i % 8) / 8, math.floor(i / 8) / 8
    tex:SetTexture(ATLAS); tex:SetTexCoord(cx, cx + .125, cy, cy + .125); tex:SetVertexColor(r or 1, g or 1, b or 1)
  else
    tex:SetTexture(path); tex:SetTexCoord(.08, .92, .08, .92); tex:SetVertexColor(1, 1, 1)
  end
end
S.SetIcon = setIconTex
local function unmask(tex) if tex.am5mask and tex.SetMask then tex.am5mask = nil; pcall(tex.SetMask, tex, nil) end end      -- the round class icon leaves a mask on the picture, and the game refuses any other icon until it is off: Settings failed after a visit to Me
-- an area's icon; "Me" shows your class icon in the game style and a person in the line style
-- your class icon, drawn clean: the game's own round class-icon artwork when it has it, otherwise the class sheet cut to the icon with a round mask (no hard square corners)
local function classIcon(tex)
  local cf = _G.UnitClass and select(2, _G.UnitClass("player")); if not cf then return false end
  tex:SetVertexColor(1, 1, 1); if tex.SetMask and tex.am5mask then tex.am5mask = nil; pcall(tex.SetMask, tex, nil) end      -- the game refuses SetTexCoord while a mask is on
  local at = "classicon-" .. cf:lower()
  local have = _G.C_Texture and _G.C_Texture.GetAtlasInfo and _G.C_Texture.GetAtlasInfo(at)
  if have and tex.SetAtlas then pcall(tex.SetAtlas, tex, at, false); tex:SetTexCoord(0, 1, 0, 1); return true end
  local tc = _G.CLASS_ICON_TCOORDS and _G.CLASS_ICON_TCOORDS[cf]; if not tc then return false end
  tex:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CharacterCreate-Classes")
  local ix, iy = (tc[2] - tc[1]) * .06, (tc[4] - tc[3]) * .06      -- trim the sheet's soft edge
  tex:SetTexCoord(tc[1] + ix, tc[2] - ix, tc[3] + iy, tc[4] - iy)
  if tex.SetMask then tex.am5mask = true; pcall(tex.SetMask, tex, "Interface\\CharacterFrame\\TempPortraitAlphaMask") end
  return true
end
S.ClassIcon = classIcon
local function setIco(tex, a)
  tex.isClass = nil; unmask(tex)
  if a.key == "me" and not iconOv("a:me") and classIcon(tex) then tex.isClass = true; return end      -- Me is always your class icon, in both icon styles
  if iconStyle() == "line" then
    local r, g, b = chip(a); local pr, pg, pb = 1, 1, 1
    local ir, ig, ib = icoRGB(r, g, b)
    setIconTex(tex, a.ic, a.key == "me" and "person" or (a.key == "pinned" and "pinned") or (a.key == "settings" and "sun") or (a.key == "dev" and "code") or (a.key == "profs" and "hammer") or (a.key == "learn" and "book") or (a.key == "tools" and "grid") or (a.key == "world" and "world") or (a.key == "gear" and "bag") or (a.key == "combat" and "combat") or (a.key == "home" and "home") or nil, ir, ig, ib, "a:" .. a.key)
    return
  end
  tex:SetVertexColor(1, 1, 1)
  local aov = iconOv("a:" .. a.key)
  if aov and aov.game then tex:SetTexture(aov.game); tex:SetTexCoord(.08, .92, .08, .92); return end
  if aov and tonumber(aov.line) then local i = aov.line - 1; local cx, cy = (i % 8) / 8, math.floor(i / 8) / 8; tex:SetTexture(ATLAS); tex:SetTexCoord(cx, cx + .125, cy, cy + .125); return end
  local cf = a.key == "me" and _G.UnitClass and select(2, _G.UnitClass("player"))
  local tc = cf and _G.CLASS_ICON_TCOORDS and _G.CLASS_ICON_TCOORDS[cf]
  if tc then tex:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CharacterCreate-Classes"); tex:SetTexCoord(tc[1] + .01, tc[2] - .01, tc[3] + .01, tc[4] - .01)
  else tex:SetTexture(a.ic); tex:SetTexCoord(.08, .92, .08, .92) end
end
-- how far down the things drawn in a frame really reach (frames and textures, a few levels deep): a page whose rows were counted short still scrolls to its end
local function reach(fr, depth)
  local top = fr.GetTop and fr:GetTop(); if not top then return 0 end
  local low = top
  local function look(o, d)
    if not (o and o.IsShown and o:IsShown()) then return end
    local b = o.GetBottom and o:GetBottom(); if type(b) == "number" and b < low then low = b end
    if d > 0 and o.GetChildren then for _, c in ipairs({ o:GetChildren() }) do look(c, d - 1) end end
  end
  for _, c in ipairs({ fr:GetChildren() }) do look(c, depth or 2) end
  for _, r in ipairs({ fr:GetRegions() }) do look(r, 0) end
  return top - low
end
-- a thin scroll bar for a scroll area (the mouse wheel still works): a track and a thumb you can drag; hidden when everything fits
-- one wheel for every page: one step per notch whatever number the game or the mouse reports, never past the ends. In Debug mode the last 30 turns are kept for Debug tools > Wheel.
function S.Wheel(sc, body, dl, step)
  dl = tonumber(dl) or 0
  local n = dl > 0 and math.max(1, math.min(4, math.floor(dl + .5))) or (dl < 0 and -math.max(1, math.min(4, math.floor(.5 - dl))) or 0)
  local from = tonumber(sc:GetVerticalScroll()) or 0
  local max = math.max(0, (tonumber(body:GetHeight()) or 0) - (tonumber(sc:GetHeight()) or 0))
  local to = math.max(0, math.min(max, from - n * step))
  if n ~= 0 then if sc.UpdateScrollChildRect then sc:UpdateScrollChildRect() end sc:SetVerticalScroll(to) end      -- the game limits a scroll to the size it last measured: measure first
  do
    local L = S.wlog or {}; S.wlog = L; if #L >= 30 then table.remove(L, 1) end
    local e = { dl = dl, from = from, to = to, max = max, at = tonumber(sc:GetVerticalScroll()) or -1 }; L[#L + 1] = e
    ns.Sched.After(.25, function() e.later = tonumber(sc:GetVerticalScroll()) or -1 end)
  end
end
function S.WheelReport()
  local o = { "Wheel check: + is away from you (up), - is towards you (down). Newest last." }
  for i, e in ipairs(S.wlog or {}) do o[#o + 1] = ("%d  turn %s   from %d to %d of %d   right after %d   a moment later %s"):format(i, tostring(e.dl), e.from, e.to, e.max, e.at, e.later and ("%d"):format(e.later) or "?") end
  if #o == 1 then o[2] = "No turns yet. Turn the wheel over Features, then open this again." end
  return table.concat(o, "\n")
end
local function scrollBar(sc, body)
  local bar = sc.am5bar
  if not bar then
    bar = CreateFrame("Frame", nil, sc:GetParent()); bar:SetWidth(6); bar:SetFrameLevel((tonumber(sc:GetFrameLevel()) or 1) + 5)
    bar.track = bar:CreateTexture(nil, "BACKGROUND"); bar.track:SetAllPoints()
    bar.thumb = CreateFrame("Button", nil, bar); bar.thumb:SetWidth(6)
    bar.thumb.t = bar.thumb:CreateTexture(nil, "OVERLAY"); bar.thumb.t:SetAllPoints()
    ns.Theme.Watch(bar, function(b) local r, g, bl = ns.Theme.C("inset"); b.track:SetColorTexture(r, g, bl, .8); b.thumb.t:SetColorTexture(ns.Theme.C("btnHot")) end)
    local function geom() local view, total = tonumber(sc:GetHeight()) or 0, tonumber(body:GetHeight()) or 0; return view, total, math.max(1, total - view) end
    function bar.update()
      local view, total, range = geom()
      if total <= view + 1 or view < 30 or (sc.IsShown and not sc:IsShown()) then bar:Hide(); return end      -- 5.0.439: a scroll bar of a hidden page came back after the page was left (it sat over the Combat page's switches)
      bar:Show()
      local th = math.max(24, view * view / total)
      bar.thumb:SetHeight(th); bar.thumb:ClearAllPoints()
      bar.thumb:SetPoint("TOP", bar, "TOP", 0, -((tonumber(sc:GetVerticalScroll()) or 0) / range) * (view - th))
    end
    bar.thumb:SetScript("OnMouseDown", function(t)
      local view, total, range = geom(); local th = t:GetHeight()
      local _, cy = GetCursorPosition(); local start, from = cy / (tonumber(t:GetEffectiveScale()) or 1), tonumber(sc:GetVerticalScroll()) or 0
      t:SetScript("OnUpdate", function()      -- the OnUpdate exists only while the thumb is held
        local _, y = GetCursorPosition(); y = y / (tonumber(t:GetEffectiveScale()) or 1)
        local px = (start - y) * range / math.max(1, view - th)
        sc:SetVerticalScroll(math.max(0, math.min(range, from + px))); bar.update()
      end)
    end)
    bar.thumb:SetScript("OnMouseUp", function(t) t:SetScript("OnUpdate", nil) end)
    if sc.HookScript then sc:HookScript("OnVerticalScroll", function() bar.update() end); sc:HookScript("OnScrollRangeChanged", function() bar.update() end) end
    sc.am5bar = bar
  end
  bar:ClearAllPoints(); bar:SetPoint("TOPRIGHT", sc, "TOPRIGHT", 0, 0); bar:SetPoint("BOTTOMRIGHT", sc, "BOTTOMRIGHT", 0, 0)
  bar.update(); ns.Sched.After(.1, bar.update)
end
S.ScrollBar = scrollBar

-- slightly rounded corners: a small notch in each corner, in the colour behind the card (the window background)
local CORNER_OUT = "Interface\\AddOns\\AzerothMentor5\\Core\\corner_out.tga"
local FLIP = { TOPLEFT = { 0, 1, 0, 1 }, TOPRIGHT = { 1, 0, 0, 1 }, BOTTOMLEFT = { 0, 1, 1, 0 }, BOTTOMRIGHT = { 1, 0, 1, 0 } }
function S.Round(fr)      -- four small anti-aliased corner pieces in the colour behind the card; they also cover the 1 px outline at the corner
  if fr.am5round then return end
  fr.am5round = {}
  for _, c in ipairs({ { "TOPLEFT", -1, 1 }, { "TOPRIGHT", 1, 1 }, { "BOTTOMLEFT", -1, -1 }, { "BOTTOMRIGHT", 1, -1 } }) do
    local t = fr:CreateTexture(nil, "OVERLAY", nil, 7); t:SetTexture(CORNER_OUT); t:SetSize(8, 8)
    local f4 = FLIP[c[1]]; t:SetTexCoord(f4[1], f4[2], f4[3], f4[4]); t:SetPoint(c[1], fr, c[1], c[2], c[3])
    fr.am5round[#fr.am5round + 1] = t
  end
  ns.Theme.Watch(fr, function(o) local r, g, b = ns.Theme.C("bg"); local on = not prism(); for _, t in ipairs(o.am5round) do t:SetVertexColor(r, g, b, 1); t:SetShown(on) end end)   -- Prism draws real rounded shapes instead
end

local function newTile(parent)
  local t = CreateFrame("Button", nil, parent)
  t.bg = RT(t, "BACKGROUND", 0, "tile"); t.bg:SetAllPoints(); t.bg:SetDrawLayer("BACKGROUND", 0)
  t.edge = RT(t, "BACKGROUND", -8, "tile", { plus = 1 })
  t.stripe = t:CreateTexture(nil, "ARTWORK"); t.stripe:SetWidth(3); t.stripe:SetPoint("TOPLEFT", 0, 0); t.stripe:SetPoint("BOTTOMLEFT", 0, 0)   -- an area-colour edge down the left side
  t.chip = RT(t, "ARTWORK", nil, "chip"); t.chip:SetSize(22, 22)
  t.glyph = t:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  t.title = t:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); t.title.am5role = "tileName"
  t.sub = t:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  t.badge = t:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  t.ico = t:CreateTexture(nil, "OVERLAY"); t.ico:SetSize(16, 16); t.ico:SetTexCoord(.08, .92, .08, .92)
  S.Round(t)
  t:SetScript("OnEnter", function(s) if s.tip and GameTooltip then S.TipAt(s); GameTooltip:SetText(s.tipTitle or ""); GameTooltip:AddLine(s.tip, 1, 1, 1, true); GameTooltip:Show() end end)
  t:SetScript("OnLeave", function(s) if GameTooltip then GameTooltip:Hide() end if s.area and s.edgeK then s.edge:SetColorTexture(tint(s.area, s.edgeK)) end end)
  t:HookScript("OnEnter", function(s) if s.area and s.edgeK then s.edge:SetColorTexture(tint(s.area, .85)) end end)   -- the outline lights up under the mouse
  return t
end
local function paintTile(t, a, titleText, subText, hero, icons, badge, showSub, ico, side)
  if t.tog then t.tog:Hide() end
  if t.findBtn then t.findBtn:Hide() end      -- a tile reused from the Professions page must not keep its Find trainer button
  t:SetAlpha(1)   -- tiles are reused between pages: a dimmed profession tile must not stay dimmed on a module page
  t.sub:SetHeight(0); t.sub:SetJustifyV("MIDDLE"); t.title:SetJustifyV("MIDDLE")      -- a feature tile's text box shape must not leak onto the Home tiles
  if titleText then
    seenTiles["t:" .. titleText] = titleText
    local to = colOv("t:" .. titleText)
    if to then local a2 = {}; for k, v in pairs(a) do a2[k] = v end a2.ov = to; a = a2 end   -- this tile has its own colour (Dev mode > Look defaults)
  end
  if t.pill then t.pill:Hide() end
  local r, g, b = chip(a); t.badge:SetFontObject("GameFontNormalSmall"); if t.hbarBg then t.hbarBg:Hide(); t.hbarFg:Hide() end
  if hero then t.bg:SetColorTexture(tint(a, prism() and .08 or .16)) else t.bg:SetColorTexture(tint(a, .10)) end
  t.edgeK = hero and .5 or .3; t.area = a
  t.edge:SetColorTexture(tint(a, hero and .5 or .3))   -- a 1 px outline in the area colour (3A), not a bar on top
  t.edge:ClearAllPoints(); t.edge:SetPoint("TOPLEFT", -1, 1); t.edge:SetPoint("BOTTOMRIGHT", 1, -1); if t.edge.SetDrawLayer then t.edge:SetDrawLayer("BACKGROUND", -8) end
  t.stripe:SetColorTexture(r, g, b, prism() and 0 or (hero and .9 or .65))     -- Prism cards have no coloured edge bar
  t.chip:SetColorTexture(tint(a, .45)); t.chip:ClearAllPoints(); t.glyph:ClearAllPoints(); t.title:ClearAllPoints(); t.sub:ClearAllPoints(); t.badge:ClearAllPoints()
  t.chip:SetSize(hero and 24 or 24, hero and 24 or 24)
  local useIco = ico or (a.ic and (titleText == a.label or hero))
  t.glyph:SetTextColor(r, g, b); t.glyph:SetText(useIco and "" or (titleText or "?"):sub(1, 1))
  if useIco then if ico then local ir, ig, ib = icoRGB(r, g, b); setIconTex(t.ico, ico, TITLEKEY[titleText], ir, ig, ib, titleText and ("i:" .. titleText) or nil) else setIco(t.ico, a) end; t.ico:ClearAllPoints(); t.ico:SetPoint("CENTER", t.chip, "CENTER"); t.ico:Show() else t.ico:Hide() end
  local tr, tg, tb = ns.Theme.C("text"); t.title:SetTextColor(tr, tg, tb); t.title:SetText(titleText or "")
  local dr, dg, db2 = ns.Theme.C("dim"); t.sub:SetTextColor(dr, dg, db2); t.sub:SetText((icons or not showSub) and "" or (subText or ""))
  t.badge:SetTextColor(r, g, b); t.badge:SetText(badge and tostring(badge) or "")
  t.chip:SetPoint("TOPLEFT", 8, -8); t.glyph:SetPoint("CENTER", t.chip, "CENTER"); t.badge:SetPoint("TOPRIGHT", -8, -12)
  local tw = t:GetWidth(); if type(tw) ~= "number" then tw = 100 end
  t.chip:SetKind("chip")
  if side then   -- feature tile: a bigger icon chip on the left, name and status to its right, vertically centred
    t.chip:ClearAllPoints(); t.chip:SetSize(34, 34); t.chip:SetPoint("LEFT", 8, 0); t.chip:SetKind("chipL")
    t.ico:SetSize(24, 24); t.ico:ClearAllPoints(); t.ico:SetPoint("CENTER", t.chip, "CENTER")
    t.glyph:ClearAllPoints(); t.glyph:SetPoint("CENTER", t.chip, "CENTER")
    t.title:ClearAllPoints(); t.title:SetPoint("LEFT", t.chip, "RIGHT", 10, 7); t.title:SetWidth(tw - 62); if t.title.SetWordWrap then t.title:SetWordWrap(false) end
    t.sub:ClearAllPoints(); t.sub:SetPoint("LEFT", t.chip, "RIGHT", 10, -8); t.sub:SetWidth(tw - 70)
    t.badge:ClearAllPoints(); t.badge:SetPoint("RIGHT", -10, 0)
    t.title:SetJustifyH("LEFT"); t.sub:SetJustifyH("LEFT"); if t.sub.SetWordWrap then t.sub:SetWordWrap(false) end
    t.tipTitle, t.tip = titleText, subText
    return
  end
  if t.ico:GetWidth() ~= 16 then t.ico:SetSize(16, 16) end
  if t.chip:GetWidth() ~= 24 then t.chip:SetSize(24, 24) end
  if hero then
    t.title:SetPoint("LEFT", t.chip, "RIGHT", 7, 0); t.sub:SetPoint("TOPLEFT", 10, -42); t.title:SetWidth(tw - 70)
  else
    t.title:SetPoint("BOTTOMLEFT", 9, showSub and 20 or 9); t.title:SetWidth(tw - 16); t.sub:SetPoint("BOTTOMLEFT", 9, 6)
  end
  t.title:SetJustifyH("LEFT"); t.sub:SetJustifyH("LEFT")
  t.sub:SetWidth(tw - 18); if t.sub.SetWordWrap then t.sub:SetWordWrap(hero and true or false) end; if t.sub.SetMaxLines then t.sub:SetMaxLines(hero and 3 or 1) end
  t.tipTitle, t.tip = titleText, subText
end

-- 5.0.655 Website: the support site and its copy box. The game has no clipboard call, so the link sits selected in a box and Ctrl+C copies it.
S.SITE = "am.byrd90.com"
function S.Site()
  local w = S.siteWin
  if not w then
    w = ns.Window.New({ key = "site", title = "Website", w = 300, h = 96 }); S.siteWin = w
    w.note = w.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); w.note:SetPoint("TOPLEFT", 8, -6); w.note:SetPoint("RIGHT", -8, 0); w.note:SetJustifyH("LEFT")
    w.box = CreateFrame("EditBox", nil, w.body); w.box:SetPoint("TOPLEFT", 8, -26); w.box:SetPoint("RIGHT", -72, 0); w.box:SetHeight(22)
    w.box:SetAutoFocus(false); w.box:SetFontObject("ChatFontNormal"); w.box:SetTextInsets(6, 6, 0, 0)
    w.box.bg = RT(w.box, "BACKGROUND", nil, "field"); w.box.bg:SetAllPoints(); ns.Theme.Watch(w.box.bg, function(t) local r, g, b = ns.Theme.C("btn"); t:SetColorTexture(r, g, b, 1) end)
    local function pick() w.box:SetText("https://" .. S.SITE); w.box:SetFocus(); w.box:HighlightText(); w.note:SetText("Selected. Press Ctrl+C to copy.") end
    w.pick = pick
    w.box:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
    w.box:SetScript("OnTextChanged", function(s, user) if user then s:SetText("https://" .. S.SITE); s:HighlightText() end end)      -- typing cannot change the link
    w.box:SetScript("OnMouseUp", function() pick() end)
    w.box:SetScript("OnKeyDown", function(_, key) if key == "C" and IsControlKeyDown and IsControlKeyDown() then w.note:SetText("|cff66e673Copied.|r Paste it in your browser.") end end)
    w.btn = ns.Window.Button(w.body, "Copy", function() pick() end, 58, 22); w.btn:SetPoint("LEFT", w.box, "RIGHT", 6, 0)
    w.btn:HookScript("OnEnter", function(x) if GameTooltip then S.TipAt(x); GameTooltip:SetText("Copy link"); GameTooltip:AddLine("Selects the link. Then press Ctrl+C: the game cannot copy by itself.", 1, 1, 1, true); GameTooltip:Show() end end)
    w.btn:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  end
  w:Show(); if w.Raise then w:Raise() end; w.pick()
end
-- 5.0.659: room for the Reminders row when it sits above the Developer row (both shown): the last menu item used to lie under it
function S.NavExtra()
  local rl = AzerothMentor5DB and AzerothMentor5DB.remind
  local dev = ns.DebugMode and ns.DebugMode()
  local icons = ns.Window.cfg("shell").icons      -- icon-only rows are a little taller than the 30 the height sum counts
  return ((dev and type(rl) == "table" and #rl > 0) and 28 or 0) + (icons and 24 or 0)
end
function S.Page() return cfg().page or "home" end

function S.Go(key)
  local f = S.win; if not f then return end
  S.backTo = nil; if ns.Tabs then ns.Tabs.Leave() end
  cfg().page = key; cfg().mod = nil; cfg().grp = nil; S.devGrp = nil; S.Layout()
end

-- open one module's page directly: /am5 fishing, /am5 places, /am5 mail ...
local OPENBY = { items = "Bag review", loot = "Last loot", fishing = "Show the log", trainer = "Trainer window", errorlog = "Open Addon problems", gems = "Lessons list", nextpress = "Rotation editor", pvpzone = "Show the card", tour = "Start the tour", style = "Next style" }   -- the action that is a tool's own window, when it is not called "Open ..."
-- A small feature (two settings or fewer, no list of its own) gets no page of its own: a page with nothing on it is clutter. Its tile opens the feature itself
-- (its window or card); with nothing to open, its small settings window. Shift-click on the tile always gives that settings window (Enabled, Detect, settings).
local THIN = {}
for k in ("bankmove account alerts auction bags boosts castwatch checks classguide combattext crafts disenchant dothint dungeonbar errorlog fishing food frames mood sparkle gamemenu gearfind gearstatus gems gfx heal history items journal lab launcher ledger levelup macroranks manaalert manadrink manaitems mobwhy nameplates nextpress old46 pet prices professions profplan pvpzone qol remind reports rolltrack rollwin sellwhere setup showcase sleepbag smallhelp style tames tipcursor tour tracking revive travel unittip vendor world worth"):gmatch("%w+") do THIN[k] = true end
function S.Thin(key)      -- a fixed list (checked page by page in the audit): asking the settings count would load every feature just to draw a tile
  local d = ns.Modules.Get(key); if not d or d.status ~= "on" then return false end
  return (THIN[key] or d.thin) and true or false
end
-- which action opens the feature itself: the tool's own window button, else the first "Open ..." button
function S.OpenAction(key)
  local d = ns.Modules.Get(key); local want = OPENBY[key]
  for _, x in ipairs(d and d.actions or {}) do if type(x[1]) == "string" and ((want and x[1] == want) or (not want and x[1]:find("^Open"))) then return x end end
end
function S.OpenThin(key, options)
  local M = ns.Modules; local d = M.Get(key); if not d then return end
  M.Load(key, true)      -- the feature is about to be used: load it now (its settings and its window exist only after that)
  local ok, l = pcall(ns.Settings.List, key); local n = ok and type(l) == "table" and #l or 0
  if not options and M.Enabled(key) then
    local act = S.OpenAction(key)
    if not act and n == 0 and d.preview then act = { "Preview", d.preview } end
    if act then M.Load(key, true); local ok2, e = pcall(act[2]); if not ok2 then ns.Err("open " .. key, e) end; return end
  end
  settingsWindow(key, d.label or key)
end
function S.OpenModule(key)
  local d = ns.Modules.Get(key); if not d then return false end
  if S.Thin(key) then if not S.win then S.Show() end; if not S.win:IsShown() then S.win:Show() end; S.OpenThin(key); return true end
  if not S.win then S.Show() end
  if not S.win:IsShown() then S.win:Show() end
  local pg = ({ items = "gear", qol = "tools", party = "tools" })[d.area] or d.area      -- small areas have no page of their own: the module shows on the page it belongs to (same as ALIAS below)
  if cfg().page == "settings" and not cfg().mod then S.backTo = { page = "settings", sec = cfg().sec } else S.backTo = nil end   -- Back returns to the Settings page it was opened from (e.g. Tooltips)
  if key == "altview" and ns.AltsView then ns.AltsView.sel = nil end   -- opening Alts overview always starts at the list
  cfg().page = pg; cfg().mod = key; S.Layout(); return true
end

local function areaOf(key) for _, x in ipairs(AREAS) do if x.key == key then return x end end return AREAS[1] end
-- one "Next steps" row (3A): a pill with a dot in the colour of the area it leads to, then the line
local function newPill(parent)
  local b = CreateFrame("Button", nil, parent)
  b.bg = RT(b, "BACKGROUND", nil, "field"); b.bg:SetAllPoints()
  b.dot = b:CreateTexture(nil, "ARTWORK"); b.dot:SetSize(1, 1)      -- kept for older callers; the area colour now sits on the chip
  b.chip = RT(b, "ARTWORK", nil, "chip"); b.chip:SetSize(26, 26); b.chip:SetPoint("LEFT", 7, 0)
  b.ico = b:CreateTexture(nil, "OVERLAY"); b.ico:SetSize(16, 16); b.ico:SetPoint("CENTER", b.chip)
  b.fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.fs:SetPoint("TOPLEFT", b.chip, "TOPRIGHT", 8, -1); b.fs:SetPoint("RIGHT", -6, 0); b.fs:SetJustifyH("LEFT"); b.fs:SetWordWrap(false)
  b.sub = b:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); b.sub:SetPoint("BOTTOMLEFT", b.chip, "BOTTOMRIGHT", 8, 1); b.sub:SetPoint("RIGHT", -6, 0); b.sub:SetJustifyH("LEFT"); b.sub:SetWordWrap(false)
  b:SetScript("OnEnter", function(s) s.bg:SetColorTexture(ns.Theme.C("btnHot")) end)
  b:SetScript("OnLeave", function(s) local r, g, bl = ns.Theme.C("btn"); s.bg:SetColorTexture(r, g, bl, .8) end)
  return b
end

-- Home (prism): flat, quiet cards: a faint tint of the area colour, a hairline outline, no coloured edge bar, a softer icon chip
local function homeStyle(t, a, k, mode)
  t.bg:SetColorTexture(tint(a, k)); t.edge:SetColorTexture(tint(a, k * 3)); t.edgeK = k * 3; t.stripe:SetColorTexture(0, 0, 0, 0); t.chip:SetColorTexture(tint(a, .14))
  if prism() then
    if mode == "prof" then      -- 3D: a quiet profession is the plain card colour with no outline; the picked one is the area chip colour with a brighter hairline
      if k < .1 then local r, g, b = ns.Theme.C("panel"); t.bg:SetColorTexture(r, g, b, 1); t.edge:SetColorTexture(r, g, b, 0); t.edgeK = nil
      else t.bg:SetColorTexture(tint(a, .45)); t.edge:SetColorTexture(tint(a, .74)); t.edgeK = .74 end
    else                        -- 3A: every card is its area's tile colour with the area's hairline and chip
      t.bg:SetColorTexture(tint(a, .1)); t.edge:SetColorTexture(tint(a, .3)); t.edgeK = .3; t.chip:SetColorTexture(tint(a, .18))
    end
  end
end
-- One empty state for every page with nothing to show: a flat tinted card that says what will appear and how
local function emptyCard(f, a, w, title, text, y)
  local e = f.empty
  if not e then
    e = CreateFrame("Frame", nil, f.page); f.empty = e
    e.edge = RT(e, "BACKGROUND", -8, "card", { plus = 1 }); e.edge:SetAllPoints()
    e.bg = RT(e, "BACKGROUND", -7, "card"); e.bg:SetPoint("TOPLEFT", 1, -1); e.bg:SetPoint("BOTTOMRIGHT", -1, 1)
    e.t = e:CreateFontString(nil, "OVERLAY", "GameFontNormal"); e.t:SetPoint("TOPLEFT", 14, -12); e.t:SetJustifyH("LEFT")
    e.x = e:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); e.x:SetPoint("TOPLEFT", 14, -34); e.x:SetJustifyH("LEFT")
  end
  e:ClearAllPoints(); e:SetPoint("TOPLEFT", 0, -(y or 56)); e:SetSize(math.min(w, 520), 78)
  e.bg:SetColorTexture(tint(a, .07)); e.edge:SetColorTexture(tint(a, .21))
  e.t:SetText(title); e.t:SetTextColor(chip(a)); e.x:SetWidth(math.min(w, 520) - 28); e.x:SetText(text); e.x:SetTextColor(ns.Theme.C("dim"))
  e:Show()
end
-- "Why is this hidden?": the features left off a page for this character, with the reason, on a small button at the top right
local function hiddenNote(f, a, keys)
  local n, lines = 0, {}
  for _, key in ipairs(keys) do
    if ns.Modules.Status(key) == "notrelevant" then local d = ns.Modules.Get(key); n = n + 1; lines[#lines + 1] = (d.label or key) .. ": not for your class, level or game" end
  end
  local b = f.hid
  if not b then b = ns.Window.Button(f.page, "", function() end, 96, 18); b.noIcon = true; f.hid = b end
  if n == 0 then b:Hide(); return end
  b:ClearAllPoints(); b:SetPoint("TOPRIGHT", f.page, "TOPRIGHT", -4, -4); b:SetLabel("Hidden: " .. n); b.flat = true; b:Show()
  b.tipText = table.concat(lines, "\n")
  if not b.tipSet then b.tipSet = true; b:HookScript("OnEnter", function(s) GameTooltip:SetOwner(s, "ANCHOR_BOTTOMLEFT"); GameTooltip:SetText("Hidden for your character", 1, 1, 1); GameTooltip:AddLine(s.tipText, .8, .8, .8, true); ns.Window.Skin(GameTooltip); GameTooltip:Show() end); b:HookScript("OnLeave", function() GameTooltip:Hide() end) end
end
local function pageHome(f, w, h, icons)
  local a1 = AREAS[1]
  local hov = colOv("hello"); if hov then local a2 = {}; for k, v in pairs(a1) do a2[k] = v end a2.ov = hov; a1 = a2 end   -- the greeting card can have its own colour (Dev mode > Look defaults)
  seenTiles.hello = "Hello card"
  local pl = ns.State.Player()
  -- the greeting (prism): one rounded card with the accent chip, "Hello, name", the level and place, and the level progress on the right
  if not f.hcard then
    f.hedge = RT(f.page, "BACKGROUND", -8, "big", { plus = 1 })
    f.hcard = RT(f.page, "BACKGROUND", -7, "big")
    f.hchip = RT(f.page, "ARTWORK", nil, "chipL"); f.hchip:SetSize(34, 34)
    f.hglyph = f.page:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); f.hglyph:SetPoint("CENTER", f.hchip)
    f.xpBg = RT(f.page, "ARTWORK", nil, "bar"); f.xpBg:SetHeight(6)
    f.xpFg = RT(f.page, "OVERLAY", nil, "bar"); f.xpFg:SetHeight(6)
    f.xpTxt = f.page:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    f.xpLbl = f.page:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  end
  local ar, ag, ab = chip(a1)
  local CH = 56
  f.hedge:ClearAllPoints(); f.hedge:SetPoint("TOPLEFT", -1, 1); f.hedge:SetSize(w + 2, CH + 2); f.hedge:SetColorTexture(tint(a1, .3)); f.hedge:Show()
  f.hcard:ClearAllPoints(); f.hcard:SetPoint("TOPLEFT", 0, 0); f.hcard:SetSize(w, CH); f.hcard:SetColorTexture(tint(a1, .09)); f.hcard:Show()
  f.hchip:ClearAllPoints(); f.hchip:SetPoint("TOPLEFT", 10, -11); f.hchip:SetColorTexture(ar, ag, ab, prism() and 1 or .9); f.hchip:Show()
  if not f.hico then f.hico = f.page:CreateTexture(nil, "OVERLAY"); f.hico:SetSize(26, 26); f.hico:SetPoint("CENTER", f.hchip) end
  if S.ClassIcon(f.hico) then   -- your class icon on the chip; the first letter of your name only when the game gives no class icon
    f.hico:Show(); f.hglyph:Hide()
  else f.hico:Hide(); f.hglyph:SetText((pl.name or "?"):sub(1, 1)); f.hglyph:SetTextColor(.08, .06, .1); f.hglyph:Show() end
  f.hello:ClearAllPoints(); f.hello:SetPoint("TOPLEFT", 54, -10); f.hello:SetText("Hello, " .. pl.name); f.hello:Show()
  f.helloSub:ClearAllPoints(); f.helloSub:SetPoint("TOPLEFT", 54, -32); if f.helloSub.SetWordWrap then f.helloSub:SetWordWrap(false) end   -- one line (Prism fonts are wider)
  f.helloSub:SetWidth(0); f.helloSub:SetText(("Level %d %s%s"):format(pl.level, pl.class, pl.zone ~= "" and ("  \194\183  " .. pl.zone) or "")); f.helloSub:Show()
  if ns.Fonts and ns.Fonts.Skin then pcall(ns.Fonts.Skin, f.helloSub) end      -- measure in the Look font the game will show it in
  local subW = math.ceil(tonumber(f.helloSub:GetStringWidth()) or 0) + 2
  local xpW = math.max(90, math.min(170, w - 54 - subW - 24))      -- the level bar gives way to a long "Level 12 Paladin · Ironforge" line (it was cut with dots)
  f.helloSub:SetWidth(math.max(60, w - 54 - xpW - 20))
  local xp, xm = ns.Api.Num(ns.Api.Safe(_G.UnitXP, "player")), ns.Api.Num(ns.Api.Safe(_G.UnitXPMax, "player"))
  if xp and xm and xm > 0 and w >= 380 then   -- no bar at the top level or in a very narrow window
    local bw = math.min(xpW, w - 54 - 150)
    f.xpLbl:ClearAllPoints(); f.xpLbl:SetPoint("TOPLEFT", f.hcard, "TOPRIGHT", -12 - bw, -14); f.xpLbl:SetText(("To level %d"):format((pl.level or 0) + 1)); f.xpLbl:Show()
    f.xpTxt:ClearAllPoints(); f.xpTxt:SetPoint("TOPRIGHT", f.hcard, "TOPRIGHT", -12, -14); f.xpTxt:SetText(("%d%%"):format(math.floor(100 * xp / xm))); f.xpTxt:SetTextColor(ar, ag, ab); f.xpTxt:Show()
    f.xpBg:ClearAllPoints(); f.xpBg:SetPoint("TOPLEFT", f.hcard, "TOPRIGHT", -12 - bw, -32); f.xpBg:SetWidth(bw); f.xpBg:SetColorTexture(ns.Theme.C("btn")); f.xpBg:Show()
    f.xpFg:ClearAllPoints(); f.xpFg:SetPoint("TOPLEFT", f.xpBg, "TOPLEFT"); f.xpFg:SetWidth(math.max(1, bw * math.min(1, xp / xm))); f.xpFg:SetColorTexture(ar, ag, ab, 1); f.xpFg:Show()
  else f.xpBg:Hide(); f.xpFg:Hide(); f.xpTxt:Hide(); f.xpLbl:Hide() end
  local n = 0
  local function tile(a, title, sub, span)
    n = n + 1
    local t = f.tiles[n]; if not t then t = newTile(f.page); f.tiles[n] = t end
    t:Show(); t.area = a; return t
  end
  local top = CH + 10
  local dgName      -- a dungeon you can run at your level (the Next steps data), shown live on the Dungeons tile
  if f.todayP then for _, b in ipairs(f.todayP) do b:Hide() end end
  local cols = math.max(2, math.floor((w + 8) / (icons and 86 or 116)))
  local tw = math.floor((w - (cols - 1) * 8) / cols)
  local th = icons and 54 or 74
  local heroRows = 1
  if not icons then
    local hero = tile(AREAS[1])
    local L = {}
    local function add(text, area, fn) L[#L + 1] = { text, fn, area } end
    if ns.Api.Safe(_G.HasNewMail) == true then add("You have unread mail. Open Mail.", "tools", function() if ns.Modules.Load("mail") and ns.MailInbox then ns.MailInbox.Open() end end) end
    local rec = ns.DevMode() and ns.Lab and ns.Lab.Recording and ns.Lab.Recording(); if rec then add("A Rotation Lab test is running. Open the Lab.", "combat", function() if ns.Modules.Load("lab") and ns.Lab then ns.Lab.Open() end end) end
    local bu, bt = ns.State.Bags(); if bt and bt > 0 and bt - bu <= 4 then add(("Bags nearly full (%d of %d). Open Gear."):format(bu, bt), "gear", function() S.Go("gear") end) end
    -- ported from the 4.6 Today steps: talent points, a class quest, a zone and a dungeon for your level (the data loads only here, and each line has its own switch in Did you know? > Home steps)
    if ns.Load and ns.Load("zd") and ns.NextData then
      local G = function(k) return ns.Settings.Get("gems", k) ~= false end
      local ok, st = pcall(ns.NextData.Steps, pl.level, (_G.UnitClass and select(2, _G.UnitClass("player"))), ns.Api.Safe(_G.UnitFactionGroup, "player"), pl.zone,
        { talents = G("h_talents"), quest = G("h_quest"), zone = G("h_zone"), dungeon = G("h_dungeon") })
      if ok and type(st) == "table" then
        for _, x in ipairs(st) do if x.kind == "dungeon" and not dgName then dgName = tostring(x.text):match("^Dungeon you can run: (.-) %(") end add(x.text, x.kind == "talents" and "me" or "world", function()
          if x.kind == "talents" then S.Go("me")
          elseif x.kind == "dungeon" then      -- the Dungeon journal, on that dungeon
            local nm = tostring(x.text):match("^Dungeon you can run: (.-) %(")
            if ns.Modules.Load("journal") and ns.Journal then
              local slug; for _, e in ipairs(ns.Journal.Dungeons()) do if nm and tostring(e.d.name) == nm then slug = e.slug end end
              ns.Journal.Open(slug)
            else S.Go("world") end
          elseif x.kind == "zone" then      -- the zone's quest advice: Learn guides, Leveling, Where to quest
            if ns.Modules.Load("guides") and ns.Guides and ns.Guides.Open then ns.Guides.Open("level", "zones") else S.Go("world") end
          else S.Go("world") end end) end
      end
    end
    local total = #L
    if total > 4 and not S.stepsAll then local more = total - 3; for i = #L, 4, -1 do L[i] = nil end; L[4] = { ("+%d more"):format(more), function() S.stepsAll = true; S.Layout() end, "home" }      -- the last row opens the rest of the list
    elseif total > 4 then for i = #L, 9, -1 do L[i] = nil end; L[#L + 1] = { "Show less", function() S.stepsAll = false; S.Layout() end, "home" } end
    -- the card is as tall as its rows need (whole tile rows), so the area tiles start right below it
    local need = 44 + math.max(1, #L) * 46 + 6
    heroRows = math.max(1, math.ceil((need + 8) / (th + 8)))
    hero:SetSize(tw * 2 + 8, th * heroRows + (heroRows - 1) * 8); hero:ClearAllPoints(); hero:SetPoint("TOPLEFT", 0, -top)
    paintTile(hero, AREAS[1], "Next steps", #L == 0 and "All clear. Nothing needs you right now." or "", true, false, total > 0 and total or nil, true); homeStyle(hero, a1, .03)
    f.stepBtns = f.stepBtns or {}
    for i, it in ipairs(L) do
      local b = f.stepBtns[i]; if not b then b = newPill(f.page); f.stepBtns[i] = b end
      local ar2 = areaOf(it[3])
      b:ClearAllPoints(); b:SetPoint("TOPLEFT", hero, "TOPLEFT", 8, -40 - (i - 1) * 46); b:SetSize(tw * 2 + 8 - 16, 40)
      if hero.GetFrameLevel and b.SetFrameLevel then b:SetFrameLevel((tonumber(hero:GetFrameLevel()) or 1) + 2) end   -- beta457: above the card it sits on (same level = the card could draw over its corners)
      local ir, ig, ib = ns.Theme.C("btn"); b.bg:SetColorTexture(ir, ig, ib, .8)      -- a little lighter than the card, like the mock-up
      b.chip:SetColorTexture(tint(ar2, .45)); if ar2.ic then setIco(b.ico, ar2); b.ico:Show() else b.ico:Hide() end
      local title, sub = it[1]:match("^(.-)%.%s+(.+)$")      -- "Bags nearly full (30 of 32). Open Gear." -> the line, then what to do
      if not title then title, sub = it[1], ar2.label end
      b.fs:SetText((title:gsub("^Dungeon you can run: ", "Dungeon: "):gsub("^Questing: ", "Zone: "):gsub(", levels (%d+)%-(%d+)", " (%1-%2)"))); b.fs:SetTextColor(ns.Theme.C("text"))
      do      -- 5.0.383: a long line (Questing: Redridge Mountains, levels 15-20) shrinks its font a little before it is cut
        if ns.Fonts and ns.Fonts.Skin then pcall(ns.Fonts.Skin, b.fs) end
        local f0, s0, fl0 = b.fs:GetFont()
        local room = (tonumber(b:GetWidth()) or 0) - 26 - 7 - 8 - 6
        if f0 and s0 and room > 40 then
          local sz = s0
          while sz > 9 and (tonumber(b.fs:GetStringWidth()) or 0) > room do sz = sz - 1; pcall(b.fs.SetFont, b.fs, f0, sz, fl0 or "") end
        end
      end
      b.sub:SetText((sub or ""):gsub("%.$", "")); b:SetScript("OnClick", popT("step:" .. title, it[2])); b:Show()
    end
    hero:SetScript("OnClick", nil)
  end
  local idx = 0
  local function nextIdx()
    while not icons and ((idx % cols) < 2 and math.floor(idx / cols) < heroRows) do idx = idx + 1 end
    local r = idx; idx = idx + 1; return r
  end
  -- the shortcut tiles (3A): what you reach for most, each with its own icon and a number where there is one; the areas themselves are in the menu on the left
  local I = "Interface\\Icons\\"
  local unspent = tonumber(ns.Api.Safe(_G.GetUnspentTalentPoints)) or 0
  local bu, bt = ns.State.Bags()
  local bestProf, bestRank                -- your best skill among the twelve (State already has the skill list; nothing new is read)
  for _, nm in ipairs(PROFS) do local pr = ns.State.Professions()[nm]; if pr and pr.rank > (bestRank or 0) then bestProf, bestRank = nm, pr.rank end end
  local SHORT = {
    { "combat", "What to press", "Rotation helper", I .. "Ability_MeleeDamage", mod = "nextpress" },
    { "me", "Talents", unspent > 0 and (unspent .. (unspent == 1 and " point to spend" or " points to spend")) or "Build and marks", I .. "Ability_Marksmanship", mod = "talents", live = unspent > 0 },
    { "gear", "Bags", (bt and bt > 0) and "" or "Space and junk", I .. "INV_Misc_Bag_08", mod = "items", badge = (bt and bt > 0) and ("%d/%d"):format(bu, bt) or nil, bar = (bt and bt > 0) and (bu / bt) or nil },
    { "gear", "Gear", "Upgrades in bags", I .. "INV_Shield_05", mod = "gear" },
    { "world", "Where to quest", (pl.zone and pl.zone ~= "") and pl.zone or "Places and routes", I .. "INV_Misc_Map_01", mod = "places", live = pl.zone and pl.zone ~= "" },
    { "world", "Dungeons", dgName or "Bosses and drops", I .. "INV_Misc_Key_03", mod = "journal", live = dgName ~= nil },
    { "profs", "Professions", bestProf and (bestProf .. " " .. bestRank) or "Guides, crafts", I .. "Trade_Engraving", go = "profs", live = bestProf ~= nil },
    { "tools", "Keybinds", "Spells on keys", I .. "INV_Misc_Gear_01", mod = "keys" },
    { "gear", "Gear worth buying", "At a vendor", I .. "INV_Misc_Coin_01", mod = "vendor" },
  }
  for _, sc in ipairs(SHORT) do
    local d = sc.mod and ns.Modules.Get(sc.mod)
    if sc.go or d then
      local a = areaOf(sc[1]); local t = tile(a); local at = nextIdx()
      t:SetSize(tw, th); t:ClearAllPoints(); t:SetPoint("TOPLEFT", (at % cols) * (tw + 8), -top - math.floor(at / cols) * (th + 8))
      paintTile(t, a, sc[2], sc[3], false, icons, sc.badge, true, sc[4], false); t.tip = d and (d.label or sc[2]) or a.hint
      homeStyle(t, a, .045)
      if sc.badge and not icons then t.badge:SetFontObject("GameFontNormalLarge"); t.badge:ClearAllPoints(); t.badge:SetPoint("TOPRIGHT", -9, -8) end   -- a big number, top right (prism)
      if sc.live and not icons then t.sub:SetTextColor(chip(a)) end                                                                                  -- live information is in the area colour
      if not t.hbarBg then t.hbarBg = t:CreateTexture(nil, "ARTWORK"); t.hbarFg = t:CreateTexture(nil, "OVERLAY"); t.hbarBg:SetHeight(4); t.hbarFg:SetHeight(4) end
      if sc.bar and not icons then   -- a thin bar along the bottom: how full the bags are
        local r2, g2, b2 = chip(a); local bwid = tw - 18
        t.title:ClearAllPoints(); t.title:SetPoint("BOTTOMLEFT", 9, 16)
        t.hbarBg:ClearAllPoints(); t.hbarBg:SetPoint("BOTTOMLEFT", 9, 7); t.hbarBg:SetWidth(bwid); t.hbarBg:SetColorTexture(ns.Theme.C("btn")); t.hbarBg:Show()
        t.hbarFg:ClearAllPoints(); t.hbarFg:SetPoint("BOTTOMLEFT", 9, 7); t.hbarFg:SetWidth(math.max(1, bwid * math.min(1, sc.bar))); t.hbarFg:SetColorTexture(r2, g2, b2, 1); t.hbarFg:Show()
      else t.hbarBg:Hide(); t.hbarFg:Hide() end
      t:SetScript("OnClick", function() if _G.IsShiftKeyDown and IsShiftKeyDown() then S.TogglePin(sc.go and ("go:" .. sc.go) or ("mod:" .. sc.mod)) elseif sc.go then S.Go(sc.go) else S.OpenModule(sc.mod) end end)
    end
  end
  if not icons then   -- Did you know?: one tip, two tiles wide, with dots and < > to flick through them
    local TIPS = { "Right-click a card or dock icon to snooze it.", "The cogwheel on a window sets its size and look.", "Move, in the title bar, places every window.", "Hover any tile for what it holds.", "A feature you turn off uses no power at all." }
    local at = nextIdx(); if (at % cols) + 2 > cols then at = at + (cols - at % cols) end
    idx = at + 2
    local a = areaOf("learn"); local t = tile(a)
    t:SetSize(tw * 2 + 8, th); t:ClearAllPoints(); t:SetPoint("TOPLEFT", (at % cols) * (tw + 8), -top - math.floor(at / cols) * (th + 8))
    local day = tonumber(date and date("%j")) or 1
    f.tipN = f.tipN or (day % #TIPS + 1)
    paintTile(t, a, "Did you know?", TIPS[f.tipN], true, false, nil, true, I .. "INV_Misc_Book_09"); t.tip = "A tip. Use the arrows for the next one."
    homeStyle(t, a, .07); t.title:SetTextColor(chip(a)); t.sub:SetTextColor(ns.Theme.C("text")); t.sub:ClearAllPoints(); t.sub:SetPoint("TOPLEFT", 10, -34); t.sub:SetWidth(tw * 2 - 70); if t.sub.SetMaxLines then t.sub:SetMaxLines(2) end
    t:SetScript("OnClick", nil)
    if not f.tipUI then
      f.tipUI = {}
      for i = 1, 3 do local d = f.page:CreateTexture(nil, "OVERLAY"); d:SetHeight(4); f.tipUI[#f.tipUI + 1] = d end
      local function mk(label, dir) local bt = ns.Window.Button(f.page, label, function() f.tipN = ((f.tipN - 1 + dir) % #TIPS) + 1; S.Layout() end, 22, 18); f.tipUI[#f.tipUI + 1] = bt; return bt end
      f.tipPrev, f.tipNext = mk("<", -1), mk(">", 1)
    end
    local r3, g3, b3 = chip(a)
    for i = 1, 3 do local d = f.tipUI[i]; local sel = ((f.tipN - 1) % 3) + 1 == i; d:ClearAllPoints(); d:SetPoint("TOPRIGHT", t, "TOPRIGHT", -10 - (3 - i) * 12 - (i == 3 and 0 or (sel and 0 or 0)), -12); d:SetSize(sel and 12 or 6, 4); d:SetColorTexture(r3, g3, b3, sel and 1 or .4); d:Show() end
    f.tipNext:ClearAllPoints(); f.tipNext:SetPoint("BOTTOMRIGHT", t, "BOTTOMRIGHT", -8, 7); f.tipNext:SetFrameLevel(t:GetFrameLevel() + 2); f.tipNext:Show()
    f.tipPrev:ClearAllPoints(); f.tipPrev:SetPoint("RIGHT", f.tipNext, "LEFT", -4, 0); f.tipPrev:SetFrameLevel(t:GetFrameLevel() + 2); f.tipPrev:Show()
  elseif f.tipUI then for _, x in ipairs(f.tipUI) do x:Hide() end end
  for i = n + 1, #f.tiles do f.tiles[i]:Hide() end
end

-- the page head every area page shares: the area's colour chip and icon, then the title and its one line
local function head(f, a, w, title, sub)
  if not f.achip then
    f.achip = RT(f.page, "ARTWORK", nil, "chipL"); f.achip:SetSize(30, 30); f.achip:SetPoint("TOPLEFT", 0, 0)
    f.aico = f.page:CreateTexture(nil, "OVERLAY"); f.aico:SetSize(20, 20); f.aico:SetPoint("CENTER", f.achip)
  end
  f.achip:SetColorTexture(tint(a, .45)); f.achip:Show(); setIco(f.aico, a); f.aico:Show()
  f.hello:SetText(title or a.label); f.hello:Show(); f.helloSub:SetText(sub or a.hint); f.helloSub:Show()
  f.hello:ClearAllPoints(); f.hello:SetPoint("TOPLEFT", 38, -1); f.helloSub:ClearAllPoints(); f.helloSub:SetPoint("TOPLEFT", 38, -22); f.helloSub:SetWidth(w - 38)
end

local function pageText(f, a, w)
  head(f, a, w)
  f.note:ClearAllPoints(); f.note:SetPoint("TOPLEFT", 0, -48); f.note:SetWidth(w); f.note:Show()
  local msg = "Coming soon."
  f.note:SetText(msg)
  if a.test and ns.DebugUI() then
    f.go:Show(); f.go:SetLabel("Open test marks"); f.go:SetScript("OnClick", popT("tm:" .. a.test, function() ns.TestWin.Show(a.test) end))
  end
end

local function pageProfs(f, a, w, icons)
  -- 3D: a tile for every profession this character has (icon, rank, a bar towards the maximum, what to do now); a click opens that profession's tab in the Professions window
  local have, P = {}, nil
  if ns.Modules.IsOn("professions") and ns.Modules.Load("professions") then P = ns.Professions; have = (P and P.Have and P.Have()) or {} end
  local names = {}; for _, h in ipairs(have) do names[#names + 1] = h.name end
  head(f, a, w, "Professions", #have > 0 and (#have .. (#have == 1 and " profession: " or " professions") .. (#have <= 3 and (#have == 1 and "" or ": ") .. table.concat(names, ", ") or "")) or "No profession yet. Learn one from a trainer and it appears here.")
  local list = {}
  local PH = P and ns.ProfHome; local function pick(k) if f.profPick == k then f.profPick = nil else f.profPick = k end S.Layout() end
  local y0 = -48 - (PH and PH.Top(f, w, -48, have, f.profPick, pick) or 0)
  if #have > 0 and y0 == -48 then list[1] = { key = "ALL", name = "All professions", icon = "Interface\\Icons\\INV_Misc_Book_09", sub = "One line per profession", ov = true, slots = true } end
  for _, h in ipairs(have) do
    local what = P and P.WhatNow and P.WhatNow(h) or ""
    list[#list + 1] = { key = h.key, name = h.name, icon = P.Icon(h.key), rank = h.rank, max = h.max, sub = what }
  end
  local cols = (w >= 620) and 2 or 1      -- 5.0.603: two columns only when each tile is wide enough for its line of text; a narrow window gets one column
  local tw = math.floor((w - (cols - 1) * 8) / cols)
  local th, tg = 46, 4      -- a profession tile and the gap between tiles (was 60 and 8: the page ran very tall)
  f.pbar = f.pbar or {}
  if list[1] and list[1].slots and P and P.Learnable then local ok, _, used = pcall(P.Learnable); if ok and tonumber(used) then list[1].sub = ("%d of 2 primary slots used"):format(used) end end      -- the mock-up line on the overview tile
  for i, e in ipairs(list) do
    local t = f.tiles[i]; if not t then t = newTile(f.page); f.tiles[i] = t end
    t:Show(); t:SetSize(tw, th); t:ClearAllPoints(); t:SetPoint("TOPLEFT", ((i - 1) % cols) * (tw + 8), y0 - math.floor((i - 1) / cols) * (th + tg))
    paintTile(t, a, e.name, e.sub, false, false, e.rank and (e.rank .. "/" .. e.max) or nil, true, e.icon, true)
  homeStyle(t, a, (f.profPick == e.key) and .16 or .045, "prof")      -- flat quiet card like the mock-up: faint area tint, hairline outline, no coloured edge bar (the picked profession is tinted stronger)
    t.title:ClearAllPoints(); t.title:SetPoint("TOPLEFT", t.chip, "TOPRIGHT", 10, e.rank and 3 or -2); t.title:SetWidth(tw - 70 - (e.rank and 54 or 0))
    t.chip:SetSize(30, 30); t.ico:SetSize(22, 22)
    t.badge:ClearAllPoints(); t.badge:SetPoint("TOPRIGHT", -10, -7)          -- the rank sits on the title line, never over the line below it
    t.sub:ClearAllPoints(); t.sub:SetPoint("TOPLEFT", t.chip, "TOPRIGHT", 10, e.rank and -13 or -16)
    t.sub:SetWidth(tw - (e.ov and 54 or 126)); t.sub:SetHeight(12); if t.sub.SetWordWrap then t.sub:SetWordWrap(false) end      -- 5.0.440: one line (the button sits below it); 5.0.436 narrowed it and the line became two dots
    if not e.ov then      -- 5.0.387: a long craft line drops its leading "Craft " rather than run under the Find trainer button
      if ns.Fonts and ns.Fonts.Skin then pcall(ns.Fonts.Skin, t.sub) end
      local tx = t.sub:GetText()
      if type(tx) == "string" and tx:sub(1, 6) == "Craft " and (tonumber(t.sub:GetStringWidth()) or 0) > tw - 126 then t.sub:SetText(tx:sub(7)) end
      if ns.FitText then ns.FitText(t.sub, tw - 126) end      -- 5.0.603: the line has the tile's whole width; the button sits on its own row below, beside the bar      -- 5.0.460: whatever is left is cut with dots before the Find trainer button, never under it (the tooltip has the whole line)
    end
    local bar = f.pbar[i]
    if not bar then bar = {}; bar.bg = RT(t, "ARTWORK", nil, "bar"); bar.fg = RT(t, "OVERLAY", nil, "bar"); f.pbar[i] = bar end
    if bar.bg.parent ~= t then bar.bg:Hide(); bar.fg:Hide(); bar.bg = RT(t, "ARTWORK", nil, "bar"); bar.fg = RT(t, "OVERLAY", nil, "bar") end   -- a shape stays on its own tile
    if e.rank then
      local bwid = tw - 126
      bar.bg:ClearAllPoints(); bar.bg:SetPoint("BOTTOMLEFT", t, "BOTTOMLEFT", 48, 5); bar.bg:SetSize(bwid, 4); bar.bg:SetColorTexture(ns.Theme.C("btn")); bar.bg:Show()
      local r, g, bl = chip(a)
      bar.fg:ClearAllPoints(); bar.fg:SetPoint("BOTTOMLEFT", t, "BOTTOMLEFT", 48, 5); bar.fg:SetSize(math.max(1, bwid * math.min(1, e.rank / math.max(e.max, 1))), 4); bar.fg:SetColorTexture(r, g, bl, 1); bar.fg:Show()
    else bar.bg:Hide(); bar.fg:Hide() end
    t.tipTitle = e.name
    t.tip = e.ov and "The overview: one line per profession." or ((e.sub and e.sub ~= "" and (e.sub .. "\n") or "") .. "Click to open this profession: what to craft now, the colours, the materials and the next trainer step.")
    -- Find trainer: a button on the tile; leads to the nearest trainer of this profession (the tooltip lists the others in the zone)
    local fb = t.findBtn
    if not fb then
      fb = ns.Window.Button(t, "", nil, 60, 18); fb.noIcon = true; fb:SetLabel("Trainer"); fb:SetSize(60, 18); fb:SetPoint("BOTTOMRIGHT", -8, 5); t.findBtn = fb      -- 5.0.387: 112 wide so the icon and the whole label fit
      fb:SetScript("OnEnter", function(b)
        if not (GameTooltip and b.pkey) then return end
        S.TipAt(b); GameTooltip:SetText("Find " .. tostring(b.pname) .. " trainer")
        ns.Load("world")
        local list, m = {}, nil; if ns.Places and ns.Places.ProfTrainers then list, m = ns.Places.ProfTrainers(b.pkey) end
        -- the next rank to learn and who teaches it (a trainer, or on Forever a book or a quest), so the tooltip says who and where, not only "none in this zone"
        local PR = ns.Professions; local T
        if PR and PR.NextTrain and b.pk then local st = PR.NextTrain(b.pk, b.pmax); T = st and PR.Teacher(b.pk, st) end
        if T then
          GameTooltip:AddLine(("Next: %s%s"):format(T.train, ((tonumber(T.need) or 0) > 0 or (tonumber(T.lvl) or 0) > 0) and (" (needs " .. (T.need and ("skill " .. T.need) or "") .. ((T.need and T.lvl) and ", " or "") .. ((tonumber(T.lvl) or 0) > 0 and ("level " .. T.lvl) or "") .. ")") or ""), 1, .82, .3, true)
          if T.how ~= "trainer" then GameTooltip:AddLine(("Not a trainer on Forever: %s %s."):format(T.how == "book" and "buy the book" or "do the quest", tostring(T.item)), .8, .8, .85, true) end
          for i, x in ipairs(T.list) do if i > 3 then break end GameTooltip:AddLine(("%s%s, %s%s%s"):format(i == 1 and "See " or "Or ", tostring(x.name), tostring(x.zone), x.place and (", " .. x.place) or "", x.where and (" (" .. x.where .. ")") or ""), .4, 1, .4, true) end
          if T.list[1] and T.list[1].listedAs then GameTooltip:AddLine("Listed for " .. T.list[1].listedAs .. ": the same trainers teach this rank.", .6, .6, .65, true) end
          GameTooltip:AddLine(" ")
        end
        if T and T.how ~= "trainer" then      -- the next rank is a book or a quest: the nearby trainers cannot teach it, so they are not listed (they teach recipes, not this rank)
          GameTooltip:AddLine("Click: an arrow leads you to " .. tostring(T.list[1] and T.list[1].name or "them") .. ".", .6, .8, 1, true)
        elseif #list == 0 then GameTooltip:AddLine(T and "Click: an arrow leads you to the first one." or "None on the list for this zone. Try a capital city.", .8, .8, .85, true)
        else
          for i = 1, math.min(3, #list) do local e2 = list[i]; GameTooltip:AddLine((i == 1 and "Nearest: " or "Also: ") .. tostring(e2.s[4]) .. (e2.d and ("  " .. math.floor(e2.d + .5) .. " yd") or ""), i == 1 and .4 or .8, i == 1 and 1 or .8, i == 1 and .4 or .85) end
          GameTooltip:AddLine("Click: lead me to the nearest one (the arrow).", .6, .8, 1, true)
        end
        GameTooltip:Show()
      end)
      fb:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    end
    if e.ov then fb:Hide() else
      fb.pkey = tostring(e.name or ""):lower():gsub("%s", ""); fb.pname = e.name; fb.pk = e.key; fb.pmax = e.max
      fb:SetScript("OnClick", function()
        ns.Load("world")
        local PR = ns.Professions
        if PR and PR.NextTrain and fb.pk then      -- the next rank's teacher (a book or quest giver, or a trainer): the arrow goes there
          local st = PR.NextTrain(fb.pk, fb.pmax); local T = st and PR.Teacher(fb.pk, st)
          if T and T.how ~= "trainer" and T.list[1] and PR.LeadTrainer(T.list[1]) then return end
        end
        if ns.Places and ns.Places.LeadProf and ns.Places.LeadProf(fb.pkey) then return end
        local st2 = PR and PR.NextTrain and fb.pk and PR.NextTrain(fb.pk, fb.pmax); local T2 = st2 and PR.Teacher(fb.pk, st2)
        if T2 and T2.list[1] and PR.LeadTrainer(T2.list[1]) then return end
        if ns.Say then ns.Say("No " .. tostring(e.name) .. " trainer on the list for this zone. Try a capital city (Places > Professions).") end
      end)
      fb:Show()
    end
    t:SetScript("OnClick", function()
      if e.key == "FISHING" and ns.Modules.Get("fishing") then cfg().mod = "fishing"; S.Layout()   -- Fishing has its own page: log, button, settings
      elseif P and P.Inline then if f.profPick == e.key then f.profPick = nil else f.profPick = e.key end S.Layout()   -- the guide opens right here, under the tiles (click the tile again to fold it away)
      end
    end)
  end
  for i = 1, #list do f.tiles[i]:SetAlpha(1) end
  -- what you can still learn: the secondary skills and the primaries you do not have, each with its nearest Apprentice trainer (click: pin it on the map)
  local learn, prim = {}, 0
  if P and P.Learnable then learn, prim = P.Learnable() end
  local ly = y0 - math.ceil(math.max(1, #list) / cols) * (th + tg) - 2
  if PH then ly = ly - PH.Next(f, w, ly, have, f.profPick, pick) end
  -- the guide of the picked profession, drawn on the page under the tiles (one guide, the same lines and switches as the old window)
  local pickOk = f.profPick == "ALL" and #have > 0; for _, e in ipairs(list) do if e.key == f.profPick and e.key ~= "FISHING" then pickOk = true end end
  if not pickOk then f.profPick = nil end
  local gh = 0
  if f.pguide == nil then f.pguide = { body = CreateFrame("Frame", nil, f.page), lines = {}, tb = {}, tiles = {}, have = {} } end
  local gd = f.pguide
  if f.profPick and P and P.Inline then
    gd.body:ClearAllPoints(); gd.body:SetPoint("TOPLEFT", f.page, "TOPLEFT", 0, ly - 2); gd.body:SetSize(w, 10); gd.lw = w - 8; gd.body:Show()
    local okG, hgt = pcall(P.Inline, gd, f.profPick)
    gh = okG and tonumber(hgt) or 0
    gd.body:SetHeight(math.max(10, gh)); ly = ly - gh - 12
  else gd.body:Hide() end
  -- what you can learn: skills with room (tiles) apart from the ones blocked by full primary slots, which are one short line instead of a stack of dimmed tiles
  local openL, fullN = {}, {}
  for _, e in ipairs(learn) do if e.full then fullN[#fullN + 1] = e.name else openL[#openL + 1] = e end end
  f.plearn = f.plearn or ns.Window.text(f.page, "GameFontNormal", "accent")
  local pl = ""
  if #openL > 0 then pl = "Can learn   (primary slots used: " .. prim .. " of 2)"
  elseif #fullN > 0 then pl = ("Both slots in use. %d more to learn."):format(#fullN) end      -- 5.0.388: one short line (the names are on the Planner)
  f.plearn:ClearAllPoints(); f.plearn:SetPoint("TOPLEFT", 0, ly); f.plearn:SetWidth(w - 6); f.plearn:SetJustifyH("LEFT"); if f.plearn.SetWordWrap then f.plearn:SetWordWrap(true) end
  f.plearn:SetText(pl); f.plearn:SetShown(pl ~= "")
  local lth, lg = 40, 4
  for j, e in ipairs(openL) do
    local i = #list + j
    local t = f.tiles[i]; if not t then t = newTile(f.page); f.tiles[i] = t end
    t:Show(); t:SetSize(tw, lth); t:ClearAllPoints(); t:SetPoint("TOPLEFT", ((j - 1) % cols) * (tw + 8), ly - 20 - math.floor((j - 1) / cols) * (lth + lg))
    local tr = e.trainer
    local sub = e.full and "Both primary slots are in use" or (tr and ("Apprentice: " .. tr.name .. ", " .. tr.zone) or "No trainer known on your side")
    paintTile(t, a, e.name, sub, false, false, e.second and "Any time" or "Primary", true, P.Icon(e.key), true)
  homeStyle(t, a, .045)      -- flat quiet card like the mock-up: faint area tint, hairline outline, no coloured edge bar
    t.title:ClearAllPoints(); t.title:SetPoint("TOPLEFT", t, "TOPLEFT", 50, -6); t.title:SetWidth(tw - 124)
    t.badge:ClearAllPoints(); t.badge:SetPoint("TOPRIGHT", -10, -9)
    t.sub:ClearAllPoints(); t.sub:SetPoint("TOPLEFT", t, "TOPLEFT", 50, -21); t.sub:SetWidth(tw - 62)
    t:SetAlpha(e.full and .55 or 1)
    local bar = f.pbar[i]; if bar then bar.bg:Hide(); bar.fg:Hide() end
    t.tipTitle = e.name
    t.tip = e.full and "You already use both primary profession slots. Unlearn one at a trainer to make room." or (tr and "Click to pin this trainer on your map. First Aid, Fishing and Cooking can be learned any time, next to any two primaries." or "")
    t:SetScript("OnClick", function() if tr and not e.full and P.LeadTrainer then P.LeadTrainer(tr) end end)
  end
  local total = #list + #openL
  for i = total + 1, #f.tiles do f.tiles[i]:Hide() end
  for i = #list + 1, #f.pbar do if i > total or f.pbar[i] then f.pbar[i].bg:Hide(); f.pbar[i].fg:Hide() end end
  -- extras under the tiles: the helpers that belong to professions
  local ey
  if #openL > 0 then ey = ly - 20 - math.ceil(#openL / cols) * (lth + lg) - 2
  elseif #fullN > 0 then local ph = tonumber(f.plearn:GetStringHeight()) or 14; ey = ly - math.max(14, ph) - 8
  else ey = ly - 2 end
  f.pbtn = f.pbtn or {}
  local acts = { { "Planner", "profplan", function() ns.ProfPlan.Open() end }, { "Gear to craft", "gearfind", function() ns.GearFind.Open("pattern") end, "Gear" }, { "Craftable now", "crafts" }, { "Disenchant advice", "disenchant", nil, "Disenchant" } }
  local bl = {}
  for i, ac in ipairs(acts) do
    local b = f.pbtn[i]; if not b then b = ns.Window.Button(f.page, "", nil, 100, 22); f.pbtn[i] = b end
    local d = ns.Modules.Get(ac[2])
    if d then b:SetLabel(ac[4] or d.label or ac[1]); b:SetScript("OnClick", function() if ac[3] and ns.Modules.IsOn(ac[2]) then ac[3]() else S.OpenModule(ac[2]) end end); b:Show(); bl[#bl + 1] = b else b:Hide() end
  end
  if #bl > 0 then ns.Window.Flow(bl, 0, ey, w, 6, 22, 80) end
  f.pextra = bl
end

-- Settings (1B): a list of sections on the left of the page, rows on the right. Real controls: Look, window options, Dev mode.
-- areas that hold modules: a list (module, status, Open), and one page per module (on/off, detect, actions, its declared settings, preview, test marks)
local function statusRGB(st) if st == "on" then return .5, .9, .5 elseif st == "other" then return 1, .7, .3 end return .6, .62, .66 end
-- some features were filed under their own small areas (items, qol, party) that have no menu page of their own: they show on the page they belong to, under a "More ..." line
local ALIAS, MORE = { items = "gear", qol = "tools", party = "tools" }, { gear = "More item tools", tools = "More small tools" }
local function areaKey(d) return ALIAS[d.area] or d.area end
local function modulesOf(area) local l = {}; for _, key in ipairs(ns.Modules.list) do local d = ns.Modules.Get(key); if areaKey(d) == area and not d.hidden and not (d.status ~= "on" and not ns.DebugMode()) and not (d.devOnly and not (d.devOnly == "dev" and ns.DevMode() or d.devOnly ~= "dev" and ns.DebugMode())) then l[#l + 1] = key end end return l end
-- a labelled switch for the top of a feature page (Enabled, Detect ...): the label on the left, a small track with a knob on the right (accent and knob right when on), like the Settings toggles
function swBtn(parent, field, label, on, tip, fn)
  field = "sw_" .. field; local b = parent[field]
  if type(b) ~= "table" or not b.fs then
    b = CreateFrame("Button", nil, parent); b:SetHeight(20)
    b.bg = RT(b, "BACKGROUND", nil, "field"); b.bg:SetAllPoints()
    b.fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.fs:SetPoint("LEFT", 8, 0); b.fs:SetJustifyH("LEFT")
    b.box = RT(b, "ARTWORK", nil, "track"); b.box:SetSize(28, 13); b.box:SetPoint("RIGHT", -6, 0)
    b.knob = RT(b, "OVERLAY", nil, "knob"); b.knob:SetSize(9, 9)
    b.text = { GetStringWidth = function() return math.max(80, (tonumber(b.fs:GetStringWidth()) or 60) + 42) end }   -- the row layout (Flow) sizes a button from its label: label plus the track, so the track never sits on the words
    b:SetScript("OnLeave", function(x) x.bg:SetColorTexture(ns.Theme.C("btn")); if GameTooltip then GameTooltip:Hide() end end)
    parent[field] = b
  end
  b:Show(); b.fs:SetText(label); b:SetWidth(math.max(90, (tonumber(b.fs:GetStringWidth()) or 80) + 54))
  b.bg:SetColorTexture(ns.Theme.C("btn"))
  if on then b.box:SetColorTexture(ns.Theme.C("accent")); b.knob:SetColorTexture(1, 1, 1, 1); b.fs:SetTextColor(ns.Theme.C("text")) else b.box:SetColorTexture(.27, .29, .34, 1); b.knob:SetColorTexture(.70, .72, .78, 1); b.fs:SetTextColor(ns.Theme.C("dim")) end
  b.knob:ClearAllPoints(); b.knob:SetPoint("CENTER", b.box, "CENTER", on and 7 or -7, 0)
  b:SetScript("OnClick", fn)
  b:SetScript("OnEnter", function(x) x.bg:SetColorTexture(ns.Theme.C("btnHot")); if tip and GameTooltip then S.TipAt(x); GameTooltip:SetText(label); GameTooltip:AddLine(tip, 1, 1, 1, true); GameTooltip:Show() end end)
  return b
end
-- features whose picture does not change with any of their settings (checked by the smoke preview audit): no side card, the Preview button still opens the window
local NOPREV = {}
for k in ("vendor alerts trainer fishing pet professions talents party keys prices auction mobwhy disenchant crafts bestfor track dropup dothint frames mood sparkle gamemenu macroranks gems smallhelp account addons classguide tames manadrink heal manaitems food improve coach custom collector world gear items"):gmatch("%S+") do NOPREV[k] = true end
-- a live preview card for a feature page (the mock-up's third panel): drawn with the feature's real preview code. Returns the width it takes (0 when none)
local function modPreview(mp, key, w, y)
  local d = ns.Modules.Get(key); local pp = mp.prevp
  local ok = d and d.preview and not NOPREV[key] and d.status == "on" and ns.Modules.Enabled(key) and ns.Preview and ns.Preview.Capture and ns.Preview.DrawInto and w >= 560
  local cap
  if ok then ns.Modules.Load(key); cap = ns.Preview.Capture(d.preview) end
  if not cap then
    if pp then pp:Hide(); if ns.Preview and ns.Preview.embed == pp.host then ns.Preview.embed = nil end end
    return 0
  end
  if not pp then
    pp = CreateFrame("Frame", nil, mp); pp.bg = RT(pp, "BACKGROUND", nil, "card"); pp.bg:SetAllPoints()
    pp.t = pp:CreateFontString(nil, "OVERLAY", "GameFontNormal"); pp.t:SetPoint("TOPLEFT", 10, -7)
    pp.ln = pp:CreateTexture(nil, "ARTWORK"); pp.ln:SetHeight(2); pp.ln:SetPoint("TOPLEFT", 8, -27); pp.ln:SetPoint("TOPRIGHT", -8, -27)
    pp.clip = CreateFrame("Frame", nil, pp); if pp.clip.SetClipsChildren then pp.clip:SetClipsChildren(true) end
    pp.clip:SetPoint("TOPLEFT", 8, -32)
    pp.host = { body = CreateFrame("Frame", nil, pp.clip) }; pp.host.body:SetPoint("TOPLEFT", 0, 0)
    mp.prevp = pp; S.Round(pp)
  end
  local pr, pg, pb = ns.Theme.C("panel"); pp.bg:SetColorTexture(pr, pg, pb, 1)
  local ar, ag, ab = chip(AREAS[1]); pp.t:SetTextColor(ar, ag, ab); pp.t:SetText("Live preview"); pp.ln:SetColorTexture(tint(AREAS[1], .3))
  pp.host.key = cap.key; ns.Preview.embed = pp.host
  local mw, mh = ns.Preview.DrawInto(pp.host, cap.draw)
  mw, mh = tonumber(mw) or 100, tonumber(mh) or 60
  local side = math.max(244, math.min(360, (tonumber(mw) or 0) + 28, w - 330))      -- as wide as its content wants, while the settings keep their room
  local k = math.min(1, (side - 20) / math.max(10, mw + 4))      -- a preview wider than the card is scaled down to fit, not cut off
  local vh = math.min((mh + 4) * k, 330)
  pp.host.body:SetSize(math.max(10, mw + 4), math.max(10, mh + 4)); pp.host.body:SetScale(k); pp.clip:SetSize(side - 16, math.max(10, vh))
  pp:ClearAllPoints(); pp:SetPoint("TOPRIGHT", mp, "TOPRIGHT", 0, y); pp:SetSize(side - 8, 32 + vh + 8); pp:Show()
  return side
end
local function pageMod(f, a, w, h, key)
  local M, d = ns.Modules, ns.Modules.Get(key)
  if ns.News and ns.News.Module(key) then ns.News.Seen(key); if S.win and ns.Sched and ns.Sched.After then ns.Sched.After(0, function() if S.Nav then pcall(S.Nav) end end) end end      -- opening the feature clears its New mark (its settings keep theirs until you log out)
  head(f, a, w, d.label, M.StatusText(key))
  local mp = f.mpage
  if not mp then mp = CreateFrame("Frame", nil, f.page); mp:SetPoint("TOPLEFT", 0, 0); f.mpage = mp end
  mp:SetSize(w, h); mp:SetPoint("BOTTOMRIGHT", f.page, "BOTTOMRIGHT", 0, 0); mp:Show()      -- the page area follows the window's bottom, so a window made shorter never leaves it hanging below
  local function btn(field) local b = mp[field]; if not b then b = ns.Window.Button(mp, "", nil, 80, 20); mp[field] = b end; b:Show(); return b end
  -- a header button is as wide as its words (never a squeezed, shrunken label): measured at full size, then set
  local function fit(b, label) b:SetWidth(260); b:SetLabel(label); local tw = tonumber(b.text and b.text.GetStringWidth and b.text:GetStringWidth()) or (#label * 6.5); b:SetWidth(math.max(60, math.ceil(tw) + 22)); b:SetLabel(label) end
  local back = btn("back"); back:SetLabel("< Back"); back:SetScript("OnClick", function() if cfg().mod == "altview" and ns.AltsView and ns.AltsView.sel then ns.AltsView.sel = nil; S.Layout(); return end local b = S.backTo; S.backTo = nil; cfg().mod = nil; if b then cfg().page = b.page; cfg().sec = b.sec end S.Layout() end)
  local on = M.Enabled(key)
  local en = swBtn(mp, "en", "Enabled", on, "Switches this feature on or off. While off nothing of it runs.", function() M.SetEnabled(key, not M.Enabled(key)); S.Layout() end)
  local det = btn("det")
  if d.detect then
    local dOn = M.DetectOn(key)
    det = swBtn(mp, "det", "Detect " .. d.detect[1] .. (#d.detect > 1 and (" +" .. (#d.detect - 1)) or ""), dOn, "When another addon already does this and is loaded, Mentor stays out of the way so nothing is shown twice. Looks for: " .. table.concat(d.detect, ", "), function() M.SetDetect(key, not M.DetectOn(key)); S.Layout() end)
  else det:Hide(); if mp.sw_det then mp.sw_det:Hide() end end      -- the Detect switch is its own frame (sw_det): a page without Detect must hide it too, or the last page's switch stays on top of the buttons
  local sd = btn("sd")
  if ns.DevUI() and ns.Settings.List(key)[1] then
    sd:SetColor(DEVC); fit(sd, "Set default"); sd:SetScript("OnClick", function() local it = ns.Defaults.ForModule(key); if it then ns.Defaults.SetDefault(it) end end)
    sd:SetScript("OnEnter", function(s) if GameTooltip then S.TipAt(s); GameTooltip:SetText("Set default"); GameTooltip:AddLine("Saves this module's settings as they are now as the default new installs get (Dev tools > Defaults).", 1, 1, 1, true); GameTooltip:Show() end end)
    sd:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  else sd:Hide() end
  local tm = btn("tm")   -- Open test marks sits in the top row (at the bottom of a long page it ran over the last settings)
  if ns.DebugUI() and (a.test or d.status ~= "on") then fit(tm, "Open test marks"); tm:SetColor(DBGC); tm:SetScript("OnClick", popT("tm:" .. key, function() ns.TestWin.Show(key) end)) else tm:Hide() end
  local stb = btn("setw")
  if d.status == "on" and ns.Settings.List(key)[1] then
    fit(stb, "Settings"); stb:SetScript("OnClick", function() settingsWindow(key, d.label or key) end)
    stb:SetScript("OnEnter", function(s2) if GameTooltip then S.TipAt(s2); GameTooltip:SetText("Settings"); GameTooltip:AddLine("Opens this feature's settings in a window of their own. Move it beside the game while you try things out.", 1, 1, 1, true); GameTooltip:Show() end end)
    stb:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  else stb:Hide() end
  local pin = btn("pin"); local pins = cfg().pins or {}; cfg().pins = pins
  pin:SetLabel(pins[key] and "Unpin" or "Pin"); pin:SetColor(pins[key] and { .5, .38, .1 } or nil); pin:SetScript("OnClick", function() pins[key] = (not pins[key]) or nil; S.Layout() end)
  pin:SetScript("OnEnter", function(s) if GameTooltip then S.TipAt(s); GameTooltip:SetText(pins[key] and "Unpin" or "Pin"); GameTooltip:AddLine("A pinned feature gets a tile on the Pinned page.", 1, 1, 1, true); GameTooltip:Show() end end)
  pin:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  -- one flowing header: every button, the Detect switch included, goes through the same Flow, so each row starts under the one above and nothing is placed by hand
  local row1 = { back, en, pin, sd, tm }
  if stb:IsShown() then table.insert(row1, 3, stb) end
  if d.detect and det:IsShown() then row1[#row1 + 1] = det end
  local bottom = ns.Window.Flow(row1, 0, -48, w, 6, 22)
  mp.act = mp.act or {}
  local row2 = {}
  -- checks, reports and probes are tester tools: they show on a feature's page only in Dev / Debug mode (in the tester colour); everyone else sees the feature's own buttons
  local function diag(label)
    local l = tostring(label):lower()
    return l:find("check$") or l:find("checks$") or l:find("report$") or l:find("status$") or l:find("^probe") or l:find("^test ") or l:find("check list$") or l:find("^glow status") or false
  end
  local shown = {}
  for _, act in ipairs(d.actions or {}) do
    local dg = diag(act[1])
    if not dg or ns.DebugUI() then shown[#shown + 1] = { act = act, dg = dg } end
  end
  for i = 1, math.max(6, #mp.act) do
    local e = shown[i]; local act = e and e.act
    local b = mp.act[i]; if not b then b = ns.Window.Button(mp, "", nil, 110, 20); mp.act[i] = b end
    if act and d.status == "on" then
      fit(b, act[1]); b:SetColor(e.dg and DBGC or nil)
      b:SetScript("OnClick", popT(key .. ":" .. act[1], function() M.Load(key, true); local ok, e2 = pcall(act[2]); if not ok then ns.Err("button " .. act[1], e2) end end)); b:Show(); row2[#row2 + 1] = b
    else b:Hide() end
  end
  if d.preview and d.status == "on" then local pb = btn("prev"); fit(pb, "Preview"); pb:SetScript("OnClick", popT(key .. ":preview", function() M.Load(key, true); d.preview() end)); row2[#row2 + 1] = pb elseif mp.prev then mp.prev:Hide() end
  if #row2 > 0 then bottom = ns.Window.Flow(row2, 0, bottom - 6, w, 6, 22) end
  mp.note = mp.note or ns.Window.text(mp, "GameFontHighlightSmall", "text")
  local sy = bottom - 10; local sy0 = sy; mp.needH = nil
  if d.status ~= "on" then
    if mp.lt then mp.lt:Hide() end; if ns.PageList then ns.PageList.Hide(mp) end
    mp.note:ClearAllPoints(); mp.note:SetPoint("TOPLEFT", 0, bottom - 10); mp.note:SetWidth(w); mp.note:SetJustifyH("LEFT")
    mp.note:SetText("Coming soon. This module moves in from 4.6 when its test marks are in. Mark what you use in the test window."); mp.note:Show()
    if mp.sc then mp.sc:Hide() end; if mp.card then mp.card:Hide(); mp.cardE:Hide() end
  else
    mp.note:Hide(); M.Load(key)
    -- a feature's main content (for Gear upgrades: the upgrades in your bags) shows on the page itself, above the settings
    mp.lt = mp.lt or ns.Window.text(mp, "GameFontHighlightSmall", "text")
    local pf = d.listText or (ns.PageText and ns.PageText[key])
    local ok, txt = false, nil
    if pf then ok, txt = pcall(pf) end
    local rows
    local rp = ns.PageRows and ns.PageRows[key]
    if rp and ns.PageList then local okR, rr = pcall(rp); if okR and type(rr) == "table" and #rr > 0 then rows = rr end end
    if not rows and ok and type(txt) == "string" and txt ~= "" and ns.PageList then rows = ns.PageList.Rows(txt) end
    mp.lt:Hide(); if ns.PageList then ns.PageList.Hide(mp) end
    if rows and #rows > 0 then
      -- 5.0.406 rule: a page with real content of its own shows ONLY that content. Its settings (and the live preview) open in a window of their own from the Settings button.
      if mp.prevp then mp.prevp:Hide() end
      if mp.sc then mp.sc:Hide() end; if mp.card then mp.card:Hide(); mp.cardE:Hide() end
      ns.PageList.Show(mp, rows, sy - 2, w, math.max(120, (tonumber(h) or 420) + sy - 8))
      mp.needH = nil
      return
    end
    local pv = modPreview(mp, key, w, sy)      -- a live preview card at the right when the window is wide (the mock-up's third panel)
    local ri = pv > 0 and (pv + 8) or 0; local ww = w - ri
    -- the settings sit in a scroll area that fills the rest of the window: a page longer than the screen scrolls (mouse wheel) instead of running past the frame
    if not mp.sc then
      mp.sc = CreateFrame("ScrollFrame", nil, mp); mp.sc:EnableMouseWheel(true)
      mp.setf = CreateFrame("Frame", nil, mp.sc); mp.sc:SetScrollChild(mp.setf)
      mp.sc:SetScript("OnMouseWheel", function(sc, dl)
        S.Wheel(sc, mp.setf, dl, 40)
      end)
    end
    if not mp.cardE then mp.cardE = RT(mp, "BACKGROUND", -2, "card", { plus = 1 }); mp.card = RT(mp, "BACKGROUND", -1, "card") end
    mp.card:SetColorTexture(tint(a, .03)); mp.cardE:SetColorTexture(tint(a, .1))   -- the settings sit on one flat card with a hairline outline, like the mock-up
    mp.cardE:ClearAllPoints(); mp.cardE:SetPoint("TOPLEFT", mp, "TOPLEFT", -1, sy + 1); mp.cardE:SetPoint("BOTTOMRIGHT", f.page, "BOTTOMRIGHT", 1 - ri, -1)
    mp.card:ClearAllPoints(); mp.card:SetPoint("TOPLEFT", mp, "TOPLEFT", 0, sy); mp.card:SetPoint("BOTTOMRIGHT", f.page, "BOTTOMRIGHT", -ri, 0); mp.card:Show(); mp.cardE:Show()
    mp.sc:ClearAllPoints(); mp.sc:SetPoint("TOPLEFT", mp, "TOPLEFT", 0, sy); mp.sc:SetPoint("BOTTOMRIGHT", f.page, "BOTTOMRIGHT", -ri, 0)
    local aw = tonumber(mp.sc:GetWidth()); if aw and aw > 100 and aw < ww then ww = aw end      -- the cards are laid out for the width the scroll area really has, so the right-hand column is never cut off
    ww = ww - 8                                                                                  -- and leave the scroll bar its own strip
    mp.setf:SetWidth(ww); mp.setf:SetHeight(200); mp.setf:Show()
    local used = ns.SettingsUI.Draw(mp.setf, key, ww, nil, true)
    if rows and #rows > 0 then   -- the main content is a list that fills the page; with settings under it, it takes the top part
      local avail = math.max(120, (tonumber(h) or 420) + sy - 8); local bare = (tonumber(used) or 0) <= 40
      local lh = bare and avail or math.max(48, math.min(avail - math.min((tonumber(used) or 0) + 40, avail * .4), #rows * 20 + 14))
      ns.PageList.Show(mp, rows, sy - 2, ww, lh); sy = sy - lh - 4
      mp.cardE:ClearAllPoints(); mp.cardE:SetPoint("TOPLEFT", mp, "TOPLEFT", -1, sy + 1); mp.cardE:SetPoint("BOTTOMRIGHT", f.page, "BOTTOMRIGHT", 1 - ri, -1)
      mp.card:ClearAllPoints(); mp.card:SetPoint("TOPLEFT", mp, "TOPLEFT", 0, sy); mp.card:SetPoint("BOTTOMRIGHT", f.page, "BOTTOMRIGHT", -ri, 0)
      if bare then mp.card:Hide(); mp.cardE:Hide() end
    end
    mp.sc:ClearAllPoints(); mp.sc:SetPoint("TOPLEFT", mp, "TOPLEFT", 0, sy); mp.sc:SetPoint("BOTTOMRIGHT", f.page, "BOTTOMRIGHT", -ri, 0); mp.sc:Show()
    mp.setf:SetHeight(math.max(20, (tonumber(used) or 200) + 8))
    do local rr = reach(mp.setf, 3); if rr > (tonumber(used) or 0) + 8 then mp.setf:SetHeight(rr + 8) end end
    mp.sc:SetVerticalScroll(0); scrollBar(mp.sc, mp.setf)
    local need = -sy + (tonumber(used) or 0) + 16      -- how tall the page must be to show everything (the window follows it, see Layout)
    if mp.prevp and mp.prevp:IsShown() then need = math.max(need, -sy0 + (tonumber(mp.prevp:GetHeight()) or 0) + 8) end
    mp.needH = (not (rows and #rows > 0)) and need or nil
  end
end
-- the tile names and their one-word labels (feature tiles): read the tile once and know what it is. The full description is in the tooltip.
-- 5.0.676: "New" is a small tag of its own on the tile's icon (it was part of the name and got cut off: "Nameplates N...")
local function newTag(t, on)
  if not t.nw then
    if not on then return end
    t.nw = CreateFrame("Frame", nil, t); t.nw:SetFrameLevel((tonumber(t:GetFrameLevel()) or 1) + 6); t.nw:EnableMouse(false)
    t.nw.bg = t.nw:CreateTexture(nil, "BACKGROUND"); t.nw.bg:SetAllPoints(); t.nw.bg:SetColorTexture(.16, .42, .22, 1)
    t.nw.t = t.nw:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); t.nw.t:SetPoint("CENTER"); t.nw.t:SetText("New"); t.nw.t:SetTextColor(.75, 1, .8)
    local f, _, o = t.nw.t:GetFont(); if f then t.nw.t:SetFont(f, 9, o or "") end
  end
  t.nw:SetShown(on and true or false)
  if on then t.nw:SetSize(math.max(24, (tonumber(t.nw.t:GetStringWidth()) or 18) + 8), 12); t.nw:ClearAllPoints(); t.nw:SetPoint("CENTER", t.chip, "BOTTOM", 0, 1) end
end
local TAGS = {
  items = { "Bags and items", "Tooltips" }, bags = { "Compact bags", "Bags" }, gear = { "Arrows", "Bags & Tooltips" }, rollwin = { "Loot rolls", "Loot" }, vendor = { "Vendor plans", "Shopping" }, loot = { "Last loot", "Loot" },
  world = { "World tips", "Tooltips" }, places = { "Places", "Find" }, alerts = { "Enemy alerts", "Alerts" }, mail = { "Mail", "Card" }, trainer = { "Trainer", "Spells" }, fishing = { "Fishing", "Log" },
  checks = { "Ready checks", "Reminders" }, pet = { "Pet care", "Card" }, dungeonbar = { "Boss bar", "Dungeons" }, pvpzone = { "PvP zones", "Card" }, travel = { "Travel", "Ships" }, addons = { "Addon manager", "Addons" }, errorlog = { "Error log", "Problems" },
  professions = { "Professions", "Guide" }, qol = { "Quality of life", "Helpers" }, talents = { "Talents", "Build" }, nameplates = { "Nameplates", "Icons" }, nextpress = { "NextPress", "Rotation" }, lab = { "Rotation Lab", "Testing" },
  combat = { "Combat recap", "Recap" }, party = { "Party", "Group" }, keys = { "Keys", "Keys" }, combattext = { "Combat text", "Numbers" }, classguide = { "My class", "Guide" }, tames = { "Beast notebook", "Pets" },
  tipcursor = { "Cursor tooltip", "Tooltips" }, unittip = { "Unit tips", "Tooltips" }, manaalert = { "Mana alert", "Alert" }, manadrink = { "Mana drink", "Macro" }, heal = { "Health items", "Button" }, manaitems = { "Mana items", "Button" }, food = { "Food", "Button" }, boosts = { "Boosts", "Buffs" }, prices = { "Auction scan", "Prices" },
  stats = { "Statistics", "Numbers" }, ledger = { "Gold ledger", "Gold" }, improve = { "Improve", "Review" }, coach = { "Coach", "Advice" }, mobwhy = { "Creature tips", "Tooltips" }, journal = { "Dungeon journal", "Dungeons" }, disenchant = { "Disenchant", "Advice" },
  crafts = { "Craftable now", "Crafting" }, bestfor = { "Supplies", "Food, Potions, Ammo" }, auction = { "Auction list", "Buy" }, track = { "Track materials", "Drops" }, rolltrack = { "Roll tracker", "Rolls" }, dropup = { "Upgrade drops", "Drops" }, dothint = { "Dot next", "Panel" }, castwatch = { "Cast tracker", "Party" }, sleepbag = { "Sleeping bag", "Timer" },
  history = { "History", "Log" }, adventure = { "Adventure", "Guide" }, frames = { "Frames", "Move" }, mood = { "Mood", "Colours" }, sparkle = { "Beacon", "Gather" }, itemtip = { "Item tips", "Tooltips" }, gamemenu = { "Esc menu", "Menu" }, macroranks = { "Macro ranks", "Macros" }, setup = { "Setup guide", "Setup" }, tour = { "Tour", "Intro" }, gems = { "Did you know?", "Tips" },
  showcase = { "Showcase", "Tour" }, guides = { "Learn guides", "Guides" }, glossary = { "Glossary", "Words" }, autoask = { "Automatic", "Actions" }, old46 = { "Old 4.6 notice", "Notice" }, remind = { "Reminders", "Reminders" },
  smallhelp = { "Small helpers", "Helpers" }, custom = { "My reminders", "Reminders" }, collector = { "Data and stats", "Data" }, reports = { "Bug reports", "Reports" }, gfx = { "Graphics", "FPS" },
  gearfind = { "Finder", "Best swaps" }, bankmove = { "Bank", "Move" }, style = { "Style", "Looks" }, gearstatus = { "Gear status", "Card" }, worth = { "Worth", "Tooltips" }, tracking = { "Tracking", "Minimap" }, learn = { "Learn", "Guides" },
  launcher = { "Launcher ring", "Button" }, thanks = { "Thanks", "Players" }, profiles = { "Profiles", "Saves" }, legacy = { "Camping", "Legacy" }, account = { "Account items", "Alts" }, altview = { "Alts overview", "Table" }, ahadvisor = { "Auction advisor", "Profit" }, rarecard = { "Rare card", "Drops" }, profit = { "Craft profit", "Gold" }, sellwhere = { "Sell where", "Verdict" }, levelup = { "Level", "Card" }, profplan = { "Planner", "Route" },
  upgrades = { "Upgrade log", "Session" }, groupwins = { "Group wins", "Card" }, chat = { "Chat", "Window" }, gatherturn = { "Gather turn", "Turns" }, mapicons = { "Map icons", "Map" }, wanted = { "Wanted", "Alts" }, manacoach = { "Mana coach", "Advice" }, reagents = { "Reagents", "Card" }, eatbar = { "Eat bar", "Bar" }, mailmove = { "Mail usual", "Senders" },
  smartalerts = { "Smart alerts", "Alerts" }, partybuffs = { "Party buffs", "Buffs" }, revive = { "Revive", "Party" }, druid = { "Druid", "Class" }, toasts = { "Messages", "Screen" },
}
-- combined tiles: related features share one tile with several one-word labels; its page shows a card (tile) for each part. name, labels, the features, the area page
local GROUPS = {
  shop = { name = "Shopping", tag = "Shopping & Prices", area = "gear", members = { "vendor", "prices", "auction" } },
  dropsg = { name = "Drops", tag = "Track & Upgrades", area = "gear", members = { "track", "dropup" } },
  reviewg = { name = "Fight review", tag = "Recap, Stats, Coach", area = "combat", members = { "combat", "stats", "improve", "coach" } },
  remg = { name = "Reminders", tag = "Things & Mine", area = "tools", members = { "remind", "custom" } },
  tipsg = { name = "Tooltips", tag = "Unit, Item, Cursor", area = "tools", members = { "tipcursor", "unittip", "itemtip" }, settings = "tips" },      -- one tile: opens the one Tooltips page in Settings
}
local GORDER = { "shop", "dropsg", "reviewg", "remg", "tipsg" }
local function grpOn(G) for _, k in ipairs(G.members) do if not ns.Modules.Enabled(k) then return false end end return true end
-- the Me page: a Character card under the tiles (read from the game when the page is drawn; nothing runs while it is not on screen)
local function charInfo(f, a, w, y)
  local A, P = ns.Api, ns.State.Player()
  local pn = f.cinfo
  if not pn then
    pn = CreateFrame("Frame", nil, f.page); pn.bg = RT(pn, "BACKGROUND", nil, "tile"); pn.bg:SetAllPoints()
    pn.t = pn:CreateFontString(nil, "OVERLAY", "GameFontNormal"); pn.t:SetPoint("TOPLEFT", 12, -8)
    pn.ln = pn:CreateTexture(nil, "ARTWORK"); pn.ln:SetHeight(3); pn.ln:SetPoint("TOPLEFT", 10, -28); pn.ln:SetPoint("TOPRIGHT", -10, -28)
    pn.cells = {}; f.cinfo = pn; S.Round(pn)
  end
  local ar, ag, ab = chip(a); pn.t:SetTextColor(ar, ag, ab); pn.t:SetText("Character"); pn.ln:SetColorTexture(tint(a, .5))
  local pr, pg, pb = ns.Theme.C("panel"); pn.bg:SetColorTexture(pr, pg, pb, .7)
  local function g(fn, ...) local fnc = _G[fn]; if not fnc then return nil end return A.Safe(fnc, ...) end
  local function str(v) return type(v) == "string" and v ~= "" and v or nil end
  local cells = {}
  local race = str(g("UnitRace", "player")); local fac = str(g("UnitFactionGroup", "player"))
  cells[#cells + 1] = { "Name", (P.name or "?") .. "  (level " .. (P.level or 0) .. ")" }
  cells[#cells + 1] = { "Class", (race or "?") .. " " .. (P.class or "") }
  if fac then cells[#cells + 1] = { "Faction", fac } end
  cells[#cells + 1] = { "Guild", str(g("GetGuildInfo", "player")) or "None" }
  cells[#cells + 1] = { "Zone", (P.zone ~= "" and P.zone or "?") .. ((g("IsResting") == true) and "  (resting)" or ""), wide = w < 520 }
  cells[#cells + 1] = { "Hearth", str(g("GetBindLocation")) or "Not set", wide = w < 520 }
  local xp, mx = tonumber(g("UnitXP", "player")), tonumber(g("UnitXPMax", "player"))
  if xp and mx and mx > 0 then local rest = tonumber(g("GetXPExhaustion")); cells[#cells + 1] = { "Experience", ("%d / %d (%d%%)"):format(xp, mx, math.floor(xp / mx * 100 + .5)) .. (rest and rest > 0 and ("  rested " .. rest) or ""), wide = true } end
  local m = tonumber(g("GetMoney")); if m then cells[#cells + 1] = { "Money", ("%dg %ds %dc"):format(math.floor(m / 10000), math.floor(m / 100) % 100, m % 100) } end
  local _, ilEq = g("GetAverageItemLevel"); if tonumber(ilEq) and tonumber(ilEq) > 0 then cells[#cells + 1] = { "Item level", ("%d worn"):format(math.floor(tonumber(ilEq) + .5)) } end
  -- professions and other characters: from the same sources the Alts page uses (the skill-line scan found none on this build)
  do
    local prl = {}
    local okp, pr = pcall(function() return ns.State and ns.State.Professions and ns.State.Professions() or {} end)
    if okp and type(pr) == "table" then
      for name, t in pairs(pr) do if type(name) == "string" and type(t) == "table" then prl[#prl + 1] = { n = name, r = t.rank or 0, m = t.max or 0 } end end
      table.sort(prl, function(x, y2) if x.r ~= y2.r then return x.r > y2.r end return x.n < y2.n end)
    end
    local pt = {}; for _, x in ipairs(prl) do pt[#pt + 1] = x.n .. " " .. x.r .. (x.m > 0 and ("/" .. x.m) or "") end
    cells[#cells + 1] = { "Professions", #pt > 0 and table.concat(pt, ", ") or "None", wide = true }
    local al = {}
    local mine = ns.Api.Safe(_G.UnitGUID, "player")      -- by the character itself: on Forever your characters can share one name, and then none were listed
    for k, r in pairs((AzerothMentor5DB and AzerothMentor5DB.alts) or {}) do if type(r) == "table" and r.name and k ~= mine and not (r.name == P.name and r.class == P.class) then al[#al + 1] = r end end
    table.sort(al, function(x, y2) return (tonumber(x.level) or 0) > (tonumber(y2.level) or 0) end)
    local at = {}; for _, r in ipairs(al) do at[#at + 1] = ns.Api.ClassText(r.name .. " (" .. (r.class or "?") .. " " .. (r.level or "?") .. ")", r.classKey or r.class) end
    cells[#cells + 1] = { "Others", #at > 0 and table.concat(at, ", ") or "None saved yet", wide = true }
  end
  local cols = (w >= 520) and 3 or 2
  local cw = math.floor((w - 24 - (cols - 1) * 8) / cols)
  local LW, RH = 74, 17                                   -- label width, row height: one line per field
  local col, row = 0, 0
  for i, c in ipairs(cells) do
    local ce = pn.cells[i]
    if not ce then ce = { l = pn:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"), v = pn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall") }; ce.l:SetJustifyH("LEFT"); ce.v:SetJustifyH("LEFT"); ce.v:SetWordWrap(false); ce.l:SetWordWrap(false); pn.cells[i] = ce end
    if c.wide then if col > 0 then col = 0; row = row + 1 end end
    local x = 12 + col * (cw + 8); local yy = -34 - row * RH
    local span = c.wide and (w - 24) or cw
    ce.l:ClearAllPoints(); ce.l:SetPoint("TOPLEFT", pn, "TOPLEFT", x, yy); ce.l:SetWidth(LW); ce.l:SetText(c[1]); ce.l:Show()
    ce.v:ClearAllPoints(); ce.v:SetPoint("TOPLEFT", pn, "TOPLEFT", x + LW, yy); ce.v:SetWidth(span - LW); ce.v:SetText(c[2]); ce.v:Show()
    -- 5.0.597: a wide line (Professions, Others) wraps onto more lines at the normal size instead of shrinking to tiny text and ending in "..."
    local lines = 1
    if c.wide then
      ce.v:SetWordWrap(true); ce.v:SetHeight(0)
      local hh, one = tonumber(ce.v:GetStringHeight()) or 0, tonumber(ce.l:GetStringHeight()) or 12
      if one > 0 and hh > one * 1.5 then lines = math.min(4, math.floor(hh / one + .5)) end
      ce.v:SetMaxLines(4)
    else
      ce.v:SetWordWrap(false); if ns.FitText then ns.FitText(ce.v, span - LW - 2) end
    end
    if c.wide then col = 0; row = row + lines else col = col + 1; if col >= cols then col = 0; row = row + 1 end end
  end
  for i = #cells + 1, #pn.cells do pn.cells[i].l:Hide(); pn.cells[i].v:Hide() end
  if col > 0 then row = row + 1 end
  pn:ClearAllPoints(); pn:SetPoint("TOPLEFT", f.page, "TOPLEFT", 0, -y); pn:SetSize(w, 38 + row * RH + 6); pn:Show()
  return y + 38 + row * RH + 6
end
-- the Me page paperdoll: your character with what you wear on both sides, and the main numbers beside it (like the game's Character tab). Read when the page is drawn.
local DOLL_L = { { 1, "Head" }, { 2, "Neck" }, { 3, "Shoulder" }, { 15, "Back" }, { 5, "Chest" }, { 4, "Shirt" }, { 19, "Tabard" }, { 9, "Wrist" } }
local DOLL_R = { { 10, "Hands" }, { 6, "Waist" }, { 7, "Legs" }, { 8, "Feet" }, { 11, "Ring" }, { 12, "Ring" }, { 13, "Trinket" }, { 14, "Trinket" } }
local DOLL_B = { { 16, "Main hand" }, { 17, "Off hand" }, { 18, "Ranged" } }
local QCOL = { [0] = { .62, .62, .62 }, [1] = { 1, 1, 1 }, [2] = { .12, 1, 0 }, [3] = { 0, .44, .87 }, [4] = { .64, .21, .93 }, [5] = { 1, .5, 0 }, [6] = { .9, .8, .5 } }
-- what a worn item is missing: an enchant (on the slots that take one) or a gem in a socket. Read from the item link and its stats; nothing is guessed.
local ENCH = { [5] = 1, [7] = 1, [8] = 1, [9] = 1, [10] = 1, [15] = 1, [16] = 1, [17] = 1 }
local function gaps(id, link)
  if type(link) ~= "string" then return false, 0 end
  local f = {}; for v in (link:match("item:([%-%d:]*)") or ""):gmatch("([^:]*):?") do f[#f + 1] = v end
  local needE, gemsFilled = false, 0
  if ENCH[id] then
    local ok = true
    local gt = (_G.C_Item and _G.C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant; local lc = gt and select(4, ns.Api.Safe(gt, link)); if lc == "INVTYPE_BODY" or lc == "INVTYPE_TABARD" then return false, 0 end      -- a shirt or a tabard never takes one
    if id == 16 or id == 17 then
      local gi = (_G.C_Item and _G.C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant
      local _, _, _, loc, _, cid, sid = ns.Api.Safe(gi, link)
      ok = (cid == 2 and sid ~= 19 and sid ~= 20) or (id == 17 and cid == 4 and sid == 6)      -- a weapon (not a wand or a fishing pole) or a shield
    end
    needE = ok and not (tonumber(f[2]) and tonumber(f[2]) > 0)
  end
  for i = 3, 6 do if tonumber(f[i]) and tonumber(f[i]) > 0 then gemsFilled = gemsFilled + 1 end end
  local sockets = 0
  local st = ((_G.C_Item and _G.C_Item.GetItemStats) or _G.GetItemStats); local t = st and ns.Api.Safe(st, link)
  if type(t) == "table" then for k, v in pairs(t) do if type(k) == "string" and k:find("^EMPTY_SOCKET_") then sockets = sockets + (tonumber(v) or 0) end end end
  return needE, math.max(0, sockets - gemsFilled)
end
-- the enchant and gems on a worn item, as the short text beside its slot ("Stamina +2"); read from the item's own tooltip.
-- A stat your class gets no use from (Gear's stat weights say so) is shown in red with "wrong stat".
local doll_tip
local STATWORD = { { "strength", "STR" }, { "agility", "AGI" }, { "stamina", "STA" }, { "intellect", "INT" }, { "spirit", "SPI" }, { "ranged attack power", "RAP" }, { "attack power", "AP" },
  { "healing", "HEAL" }, { "spell power", "SP" }, { "spell damage", "SP" }, { "spell crit", "SCRIT" }, { "critical", "CRIT" }, { "defense", "DEF" }, { "dodge", "DODGE" }, { "parry", "PARRY" },
  { "mana per", "MP5" }, { "mana regen", "MP5" }, { "armor", "ARMOR" }, { "health", "HP" } }
local function wrongStat(text, w)
  if type(text) ~= "string" or type(w) ~= "table" then return false end
  local l = text:lower()
  for _, e in ipairs(STATWORD) do if l:find(e[1], 1, true) then return (tonumber(w[e[2]]) or 0) <= 0 end end
  return false
end
local function tipLines(setter, ...)
  if not doll_tip then local ok, t = pcall(CreateFrame, "GameTooltip", "AM5DollTip", nil, "GameTooltipTemplate"); if ok then doll_tip = t end end
  if not doll_tip then return {} end
  doll_tip:SetOwner(_G.UIParent, "ANCHOR_NONE"); doll_tip:ClearLines()
  local out = {}
  if pcall(doll_tip[setter], doll_tip, ...) then
    for n = 2, doll_tip:NumLines() do
      local fs = _G["AM5DollTipTextLeft" .. n]; local t = fs and fs.GetText and fs:GetText()
      if type(t) == "string" and not ns.Api.IsSecret(t) then out[#out + 1] = (t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
    end
  end
  return out
end
-- the item's own "Equip:" bonus as a short line beside its slot ("+4 Shadow", "+9 Healing", "+1% Crit"); only wordings it knows, so nothing is guessed.
-- returns the short text and the Gear weight key it counts as (to colour it red when your class gets no use from it)
local EQUIP = {
  { "^Increases damage done by (%a+) spells and effects by up to (%d+)", function(a, n) return "+" .. n .. " " .. a, "SP" end },
  { "^Increases damage and healing done by magical spells and effects by up to (%d+)", function(n) return "+" .. n .. " Spell power", "SP" end },
  { "^Increases healing done by spells and effects by up to (%d+)", function(n) return "+" .. n .. " Healing", "HEAL" end },
  { "^Increases attack power by (%d+)", function(n) return "+" .. n .. " Attack power", "AP" end },
  { "^Increases ranged attack power by (%d+)", function(n) return "+" .. n .. " Ranged AP", "RAP" end },
  { "^Improves your chance to get a critical strike by (%d+)%%", function(n) return "+" .. n .. "% Crit", "CRIT" end },
  { "^Improves your chance to get a critical strike with spells by (%d+)%%", function(n) return "+" .. n .. "% Spell crit", "SCRIT" end },
  { "^Improves your chance to hit by (%d+)%%", function(n) return "+" .. n .. "% Hit", "HIT" end },
  { "^Improves your chance to hit with spells by (%d+)%%", function(n) return "+" .. n .. "% Spell hit", "SHIT" end },
  { "^Increases your chance to dodge an attack by (%d+)%%", function(n) return "+" .. n .. "% Dodge", "DODGE" end },
  { "^Increases your chance to parry an attack by (%d+)%%", function(n) return "+" .. n .. "% Parry", "PARRY" end },
  { "^Increases your defense rating by (%d+)", function(n) return "+" .. n .. " Defense", "DEF" end },
  { "^Increases defense by (%d+)", function(n) return "+" .. n .. " Defense", "DEF" end },
  { "^Restores (%d+) mana per 5 sec", function(n) return "+" .. n .. " MP5", "MP5" end },
}
local function equipBonus(lines)
  for _, t in ipairs(lines) do
    local body = t:match("^Equip:%s*(.+)")
    if body then
      for _, e in ipairs(EQUIP) do
        local a, b = body:match(e[1]); if a then local txt, key = e[2](a, b); return txt, key end
      end
    end
  end
end
local function slotFx(id, link, needE, src)      -- src: another character (its class and links), read from the item link instead of what you wear
  local out = {}
  if type(link) == "string" and _G.CreateFrame then
    local w; if ns.Gear and ns.Gear.Weights then local ok, ww = pcall(ns.Gear.Weights, src and src.classKey or ns.State.Player().classKey); if ok then w = ww end end
    local tl; if src then tl = tipLines("SetHyperlink", link) else tl = tipLines("SetInventoryItem", "player", id) end
    for _, t in ipairs(tl) do
      local m = t:match("^Enchanted:%s*(.+)")
      if m then out[#out + 1] = wrongStat(m, w) and ("|cffff6655" .. m .. " (wrong stat)|r") or ("|cff55ff66" .. m .. "|r"); break end
    end
    local eb, ek = equipBonus(tl)
    if eb then
      local bad = type(w) == "table" and ek and w[ek] ~= nil and (tonumber(w[ek]) or 0) <= 0   -- only when Gear actually weighs that stat
      out[#out + 1] = bad and ("|cffff6655" .. eb .. " (wrong stat)|r") or ("|cffe6d089" .. eb .. "|r")
    end
    local gg = _G.GetItemGem
    if gg then
      for i = 1, 3 do
        local gn, gl = ns.Api.Safe(gg, link, i)
        if type(gn) == "string" and gn ~= "" then
          local eff
          if type(gl) == "string" then for _, t in ipairs(tipLines("SetHyperlink", gl)) do if t:match("^%+%d") then eff = t; break end end end
          local txt = eff or gn
          out[#out + 1] = wrongStat(txt, w) and ("|cffff6655" .. txt .. " (wrong stat)|r") or ("|cff66b3ff" .. txt .. "|r")
        end
      end
    end
  end
  if needE then table.insert(out, 1, "|cffff6655No enchant|r") end
  return table.concat(out, "\n")
end
local function dollSlot(pn, id, label, side, src)
  pn.slots = pn.slots or {}
  local b = pn.slots[id]
  if not b then
    b = CreateFrame("Button", nil, pn); b:SetSize(30, 30)
    b.bd = b:CreateTexture(nil, "BACKGROUND"); b.bd:SetAllPoints()
    b.ic = b:CreateTexture(nil, "ARTWORK"); b.ic:SetPoint("TOPLEFT", 2, -2); b.ic:SetPoint("BOTTOMRIGHT", -2, 2); b.ic:SetTexCoord(.08, .92, .08, .92)
    b.il = b:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall"); b.il:SetPoint("BOTTOMRIGHT", -2, 2)
    b.fxl = {}   -- one fontstring per line: a two-line fontstring got its first line cut with "..." in the game
    b.mE = b:CreateTexture(nil, "OVERLAY"); b.mE:SetSize(8, 8); b.mE:SetPoint("TOPRIGHT", -1, -1); b.mE:SetColorTexture(1, .25, .22, 1); b.mE:Hide()
    b.mG = b:CreateTexture(nil, "OVERLAY"); b.mG:SetSize(8, 8); b.mG:SetPoint("TOPLEFT", 1, -1); b.mG:SetColorTexture(.3, .6, 1, 1); b.mG:Hide()
    b:SetScript("OnEnter", function(x)
      if not GameTooltip then return end
      S.TipAt(x)
      local al = x.src and x.src.links[id]
      local has; if x.src then has = al else has = _G.GetInventoryItemTexture and _G.GetInventoryItemTexture("player", id) end
      if has and GameTooltip.SetInventoryItem then
        if al then pcall(GameTooltip.SetHyperlink, GameTooltip, al) else GameTooltip:SetInventoryItem("player", id) end
        if x.needE then GameTooltip:AddLine("No enchant on this item.", 1, .35, .3) end
        if (x.needG or 0) > 0 then GameTooltip:AddLine(x.needG == 1 and "An empty gem socket." or (x.needG .. " empty gem sockets."), .4, .7, 1) end
      else GameTooltip:SetText(x.label or "Empty slot"); GameTooltip:AddLine("Nothing worn here.", 1, 1, 1) end
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    b:SetScript("OnClick", function()   -- Shift-click puts the item link into chat
      if _G.IsShiftKeyDown and _G.IsShiftKeyDown() and _G.GetInventoryItemLink then
        local l; if b.src then l = b.src.links[id] and select(2, ns.Api.Safe(_G.GetItemInfo, b.src.links[id])) else l = _G.GetInventoryItemLink("player", id) end; if l and _G.ChatEdit_InsertLink then _G.ChatEdit_InsertLink(l) end
      end
    end)
    pn.slots[id] = b
  end
  b.label, b.src = label, src
  b.setFx = function(txt)
    local lines = {}
    for ln in ((txt or "") .. "\n"):gmatch("(.-)\n") do if ln ~= "" and #lines < 3 then lines[#lines + 1] = ln end end
    local LH = 11
    for i = 1, math.max(#lines, #b.fxl) do
      local f = b.fxl[i]
      if not f then f = b:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); f:SetWordWrap(false); b.fxl[i] = f end; f:SetWidth(src and src.nameW or 150)
      f:ClearAllPoints()
      if lines[i] and side then
        local y = #lines * LH / 2 - (i - 1) * LH
        if side == "L" then f:SetPoint("TOPLEFT", b, "LEFT", src and (tonumber(b:GetWidth()) or 30) + 5 or 35, y); f:SetJustifyH("LEFT") else f:SetPoint("TOPRIGHT", b, "LEFT", -5, y); f:SetJustifyH("RIGHT") end
        f:SetText(lines[i]); f:Show()
      else f:SetText(""); f:Hide() end
    end
  end
  b.setFx("")
  local A = ns.Api
  local tex, q, info
  if src then
    local al = src.links[id]
    if al then info = A.ItemInfo(al); tex = info and info.icon or select(5, A.ItemFast(al)); q = info and info.quality; if not info then src.wait = true end end
  else
    tex = _G.GetInventoryItemTexture and A.Safe(_G.GetInventoryItemTexture, "player", id)
    q = _G.GetInventoryItemQuality and tonumber(A.Safe(_G.GetInventoryItemQuality, "player", id))
  end
  if tex then
    b.ic:SetTexture(tex); b.ic:SetDesaturated(false); b.ic:SetAlpha(1)
    local c = QCOL[q or 1] or QCOL[1]; b.bd:SetColorTexture(c[1], c[2], c[3], 1)
    local il = nil
    local lk; if src then lk = src.links[id] else lk = _G.GetInventoryItemLink and A.Safe(_G.GetInventoryItemLink, "player", id) end
    if type(lk) == "string" then
      local gd = (_G.C_Item and _G.C_Item.GetDetailedItemLevelInfo) or _G.GetDetailedItemLevelInfo
      if gd then il = tonumber((A.Safe(gd, lk))) end
      if (not il or il <= 0) and _G.GetItemInfo then local _, _, _, lvl = A.Safe(_G.GetItemInfo, lk); il = tonumber(lvl) end
    end
    b.il:SetText(il and il > 0 and il or ""); b.il:SetTextColor(c[1], c[2], c[3])
    b.needE, b.needG = gaps(id, lk)
    b.mE:SetShown(b.needE and true or false); b.mG:SetShown(b.needG > 0)
    if side then
      local fx = (not src or info) and slotFx(id, lk, b.needE, src) or ""
      if src and src.names then fx = (info and ("|cff%02x%02x%02x%s|r"):format(c[1] * 255, c[2] * 255, c[3] * 255, info.name) or "|cff9a9a9a...|r") .. (fx ~= "" and ("\n" .. fx) or "") end      -- another character: the item's name first
      b.setFx(fx)
    end
  else
    b.needE, b.needG = false, 0; b.mE:Hide(); b.mG:Hide()
    b.ic:SetTexture("Interface\\PaperDoll\\UI-Backpack-EmptySlot"); b.ic:SetDesaturated(true); b.ic:SetAlpha(.35)
    b.bd:SetColorTexture(.22, .23, .27, 1); b.il:SetText("")
  end
  b:Show(); return b
end
local function charDoll(f, a, w, y)
  local A = ns.Api
  local pn = f.cdoll
  if not pn then
    pn = CreateFrame("Frame", nil, f.page); pn.bg = RT(pn, "BACKGROUND", nil, "tile"); pn.bg:SetAllPoints()
    pn.t = pn:CreateFontString(nil, "OVERLAY", "GameFontNormal"); pn.t:SetPoint("TOPLEFT", 12, -8)
    pn.ln = pn:CreateTexture(nil, "ARTWORK"); pn.ln:SetHeight(3); pn.ln:SetPoint("TOPLEFT", 10, -28); pn.ln:SetPoint("TOPRIGHT", -10, -28)
    pn.stat = {}; f.cdoll = pn; S.Round(pn)
  end
  local ar, ag, ab = chip(a); pn.t:SetTextColor(ar, ag, ab); pn.t:SetText("Equipment"); pn.ln:SetColorTexture(tint(a, .5))
  if not pn.leg then pn.leg = pn:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); pn.leg:SetPoint("TOPRIGHT", -12, -11) end
  pn.leg:SetText("|cffff4038Red|r no enchant   |cff4d99ffBlue|r empty socket")
  local pr, pg, pb = ns.Theme.C("panel"); pn.bg:SetColorTexture(pr, pg, pb, .7)
  local SZ, GAP, TOP = 30, 4, 40
  local colH = 8 * SZ + 7 * GAP
  local statsW = (w >= 420) and math.max(140, math.floor(w * .3)) or 0
  local left = 12
  local docW = w - 24 - statsW
  local rightX = left + docW - SZ
  for i, s in ipairs(DOLL_L) do local b = dollSlot(pn, s[1], s[2], "L"); b:ClearAllPoints(); b:SetPoint("TOPLEFT", pn, "TOPLEFT", left, -(TOP + (i - 1) * (SZ + GAP))) end
  for i, s in ipairs(DOLL_R) do local b = dollSlot(pn, s[1], s[2], "R"); b:ClearAllPoints(); b:SetPoint("TOPLEFT", pn, "TOPLEFT", rightX, -(TOP + (i - 1) * (SZ + GAP))) end
  local bw = #DOLL_B * SZ + (#DOLL_B - 1) * GAP
  for i, s in ipairs(DOLL_B) do local b = dollSlot(pn, s[1], s[2]); b:ClearAllPoints(); b:SetPoint("TOPLEFT", pn, "TOPLEFT", left + math.floor((docW - bw) / 2) + (i - 1) * (SZ + GAP), -(TOP + colH + 8)) end
  -- the model between the two columns
  if not pn.model then
    local ok, m = pcall(CreateFrame, "PlayerModel", nil, pn)
    if ok and type(m) == "table" then pn.model = m end
  end
  if pn.model then
    local m = pn.model
    m:ClearAllPoints(); m:SetPoint("TOPLEFT", pn, "TOPLEFT", left + SZ + 6, -TOP); m:SetPoint("BOTTOMRIGHT", pn, "TOPLEFT", rightX - 6, -(TOP + colH))
    if m.SetUnit then pcall(m.SetUnit, m, "player") end
    S.BodyFrame(m); m:Show()
  end
  -- the numbers: beside the paperdoll in a wide window, under it in two columns in a narrow one
  local lines = {}
  do
    local function num(fn, ...) local fnc = _G[fn]; if not fnc then return nil end local v = A.Safe(fnc, ...); return tonumber(v) end
    local hp = num("UnitHealthMax", "player"); if hp then lines[#lines + 1] = { "Health", ("%d"):format(hp) } end
    local pt = num("UnitPowerType", "player") or 0
    local pm = num("UnitPowerMax", "player", pt); if pm and pm > 0 then lines[#lines + 1] = { (pt == 0 and "Mana") or (pt == 1 and "Rage") or (pt == 3 and "Energy") or "Power", ("%d"):format(pm) } end
    for i, n in ipairs({ "Strength", "Agility", "Stamina", "Intellect", "Spirit" }) do
      local _, eff = A.Safe(_G.UnitStat, "player", i); eff = tonumber(eff); if eff then lines[#lines + 1] = { n, ("%d"):format(eff) } end
    end
    local _, ar2 = A.Safe(_G.UnitArmor, "player"); ar2 = tonumber(ar2); if ar2 then lines[#lines + 1] = { "Armor", ("%d"):format(ar2) } end
    local oa, ilEq = A.Safe(_G.GetAverageItemLevel); ilEq = tonumber(ilEq) or tonumber(oa); if ilEq and ilEq > 0 then lines[#lines + 1] = { "Item level", ("%d"):format(math.floor(ilEq + .5)) } end
  end
  local h = TOP + colH + 8 + SZ + 10
  local side = statsW > 0
  local sx = w - statsW
  local rowsBelow = side and 0 or math.ceil(#lines / 2)
  if not side and #lines > 0 then h = h + 6 + rowsBelow * 22 + 6 end
  for i, ln in ipairs(lines) do
    local st = pn.stat[i]
    if not st then st = { l = pn:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"), v = pn:CreateFontString(nil, "OVERLAY", "GameFontHighlight") }; st.l:SetJustifyH("LEFT"); st.v:SetJustifyH("RIGHT"); pn.stat[i] = st end
    st.l:ClearAllPoints(); st.v:ClearAllPoints()
    if side then
      st.l:SetPoint("TOPLEFT", pn, "TOPLEFT", sx, -(TOP + 4 + (i - 1) * 24)); st.v:SetPoint("TOPRIGHT", pn, "TOPLEFT", w - 14, -(TOP + 2 + (i - 1) * 24))
    else
      local col, row = (i - 1) % 2, math.floor((i - 1) / 2); local cw2 = math.floor((w - 24) / 2); local y0 = TOP + colH + 8 + SZ + 16 + row * 22
      st.l:SetPoint("TOPLEFT", pn, "TOPLEFT", 12 + col * cw2, -(y0 + 2)); st.v:SetPoint("TOPRIGHT", pn, "TOPLEFT", 12 + col * cw2 + cw2 - 14, -y0)
    end
    st.l:SetText(ln[1]); st.l:Show(); st.v:SetText(ln[2]); st.v:Show()
    pn.hit = pn.hit or {}   -- 5.0.191: a hover area over each number, with a detailed tooltip (UI/StatTips)
    local hit = pn.hit[i]
    if not hit then
      hit = CreateFrame("Frame", nil, pn); hit:EnableMouse(true)
      hit:SetScript("OnEnter", function(s) if ns.StatTips then ns.StatTips.Show(s, s.stat) end end)
      hit:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
      pn.hit[i] = hit
    end
    hit.stat = ln[1]; hit:ClearAllPoints(); hit:SetPoint("TOPLEFT", st.l, "TOPLEFT", -4, 3); hit:SetPoint("BOTTOMRIGHT", st.v, "BOTTOMRIGHT", 4, -3); hit:Show()
  end
  for i = #lines + 1, #pn.stat do pn.stat[i].l:Hide(); pn.stat[i].v:Hide(); if pn.hit and pn.hit[i] then pn.hit[i]:Hide() end end
  pn:ClearAllPoints(); pn:SetPoint("TOPLEFT", f.page, "TOPLEFT", 0, -y); pn:SetSize(w, h); pn:Show()
  return y + h
end
-- 5.0.702: the same paperdoll for another of your characters (Alts overview), from what Mentor wrote down when you last played it.
-- d = { links = { [slot] = link }, classKey, race, raceID, sex, me, icon, names, stats = { { label, value } } }; returns the frame, its height and whether an item is still on its way
local RACE = { Human = 1, Orc = 2, Dwarf = 3, ["Night Elf"] = 4, Undead = 5, Tauren = 6, Gnome = 7, Troll = 8 }
-- the whole body in its box, on Me and on Alts (5.0.708: Me still cut the head and feet off). The size is one setting for both: Alts overview > Body size
local function frame(x)
  if x.SetPortraitZoom then pcall(x.SetPortraitZoom, x, 0) end; if x.SetFacing then pcall(x.SetFacing, x, 0) end
  local v = tonumber(ns.Settings.Get("altview", "body")) or tonumber(((AzerothMentor5DB.set or {}).altview or {}).body) or 75
  if x.SetCamDistanceScale then pcall(x.SetCamDistanceScale, x, 100 / math.max(40, v)) end
end
function S.BodyFrame(m)
  if not m.framed then m.framed = true; pcall(m.HookScript, m, "OnModelLoaded", function(x) frame(x); ns.Sched.After(.05, function() if x:IsShown() then frame(x) end end) end) end
  frame(m); ns.Sched.After(.2, function() if m:IsShown() then frame(m) end end)      -- and once more when the picture has settled
end
function S.AltDoll(parent, w, d)
  local pn = S.adoll
  if not pn then
    pn = CreateFrame("Frame", nil, parent); S.adoll = pn; pn.bg = RT(pn, "BACKGROUND", nil, "tile"); pn.bg:SetAllPoints(); pn.stat = {}
    pn.leg = pn:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    pn.ci = pn:CreateTexture(nil, "ARTWORK"); pn.ci:SetSize(64, 64); pn.ci:SetAlpha(.35)
    for _, kind in ipairs({ "DressUpModel", "PlayerModel" }) do if not pn.model then local ok, m = pcall(CreateFrame, kind, nil, pn); if ok and type(m) == "table" then pn.model = m end end end
  end
  pn:SetParent(parent); d.wait = nil
  local pr, pg, pb = ns.Theme.C("panel"); pn.bg:SetColorTexture(pr, pg, pb, .7)
  local small = w < 560; local SZ, GAP, TOP = small and 24 or 30, small and 3 or 4, 10; local colH = 8 * SZ + 7 * GAP      -- Compact: smaller slots, so it fits under the name
  local stats = d.stats or {}; local statsW = (w >= 560 and #stats > 0) and math.max(140, math.floor(w * .24)) or 0
  local left = 12; local docW = w - 24 - statsW; local rightX = left + docW - SZ
  d.nameW = math.max(60, math.min(170, math.floor((docW - 2 * SZ - 130) / 2)))
  for i, s in ipairs(DOLL_L) do local b = dollSlot(pn, s[1], s[2], "L", d); b:ClearAllPoints(); b:SetPoint("TOPLEFT", pn, "TOPLEFT", left, -(TOP + (i - 1) * (SZ + GAP))) end
  for i, s in ipairs(DOLL_R) do local b = dollSlot(pn, s[1], s[2], "R", d); b:ClearAllPoints(); b:SetPoint("TOPLEFT", pn, "TOPLEFT", rightX, -(TOP + (i - 1) * (SZ + GAP))) end
  for _, b in pairs(pn.slots) do b:SetSize(SZ, SZ) end
  local bw = #DOLL_B * SZ + (#DOLL_B - 1) * GAP
  for i, s in ipairs(DOLL_B) do local b = dollSlot(pn, s[1], s[2], nil, d); b:SetSize(SZ, SZ); b:ClearAllPoints(); b:SetPoint("TOPLEFT", pn, "TOPLEFT", left + math.floor((docW - bw) / 2) + (i - 1) * (SZ + GAP), -(TOP + colH + 8)) end
  pn.leg:ClearAllPoints(); pn.leg:SetPoint("BOTTOMLEFT", 12, 10); pn.leg:SetText("|cffff4038Red|r no enchant"); pn.leg:SetShown(docW >= 420)
  -- the body: yourself, or a body of that character's race and sex wearing its gear; where the game cannot do that, its class picture (never your own body in someone else's gear)
  local m, shown = pn.model, false
  if m then
    m:ClearAllPoints(); m:SetPoint("TOPLEFT", pn, "TOPLEFT", left + SZ + 6, -TOP); m:SetPoint("BOTTOMRIGHT", pn, "TOPLEFT", rightX - 6, -(TOP + colH)); if m.EnableMouse then m:EnableMouse(false) end
    m:SetFrameLevel(math.max(1, (tonumber(pn:GetFrameLevel()) or 1)))
    if d.me then shown = pcall(m.SetUnit, m, "player")
    else
      local id = tonumber(d.raceID) or RACE[d.race or ""]
      if id and m.SetCustomRace and m.TryOn and m.Undress then
        m:Show(); pcall(m.SetUnit, m, "player"); shown = pcall(m.SetCustomRace, m, id, d.sex == 3 and 1 or 0)
        if shown then pcall(m.Undress, m); for slot, l in pairs(d.links) do if slot ~= 2 and slot ~= 11 and slot ~= 12 and slot ~= 13 and slot ~= 14 then pcall(m.TryOn, m, l) end end end
      end
    end
    -- stand back far enough for the whole body: this kind of model fills its box up to the shoulders and cut the head and feet off. Again when the body has loaded: loading puts the camera back
    if shown then S.BodyFrame(m) end
    m:SetShown(shown and true or false)
  end
  pn.ci:ClearAllPoints(); pn.ci:SetPoint("CENTER", pn, "TOPLEFT", left + docW / 2, -(TOP + colH / 2)); if d.icon then pn.ci:SetTexture(d.icon) end; pn.ci:SetShown(not shown and d.icon ~= nil)
  for i, ln in ipairs(stats) do
    local st = pn.stat[i]; if not st then st = { l = pn:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"), v = pn:CreateFontString(nil, "OVERLAY", "GameFontHighlight") }; st.l:SetJustifyH("LEFT"); st.v:SetJustifyH("RIGHT"); pn.stat[i] = st end
    st.l:ClearAllPoints(); st.v:ClearAllPoints(); st.l:SetPoint("TOPLEFT", pn, "TOPLEFT", w - statsW + 6, -(TOP + 4 + (i - 1) * 24)); st.v:SetPoint("TOPRIGHT", pn, "TOPLEFT", w - 14, -(TOP + 2 + (i - 1) * 24))
    st.l:SetText(ln[1]); st.v:SetText(ln[2]); st.l:SetShown(statsW > 0); st.v:SetShown(statsW > 0)
  end
  for i = #stats + 1, #pn.stat do pn.stat[i].l:Hide(); pn.stat[i].v:Hide() end
  local h = TOP + colH + 8 + SZ + 10; pn:SetSize(w, h); pn:Show()
  return pn, h, d.wait, statsW > 0
end
function S.AltDollH(w) return w < 560 and 10 + 8 * 24 + 7 * 3 + 8 + 24 + 10 or 10 + 8 * 30 + 7 * 4 + 8 + 30 + 10 end
-- Features: one page with a tile for everything Mentor can do (for the features your character can use), grouped by the page each belongs to. A tile goes straight to its feature.
local FEATAREAS = { "combat", "world", "gear", "profs", "me", "learn", "tools" }
local function pageFeatures(f, a, w, h)
  head(f, a, w, "Features", "Every feature. Click one to open it.")
  if not f.fsc then
    f.fsc = CreateFrame("ScrollFrame", nil, f.page); f.fsc:EnableMouseWheel(true)
    f.fch = CreateFrame("Frame", nil, f.fsc); f.fsc:SetScrollChild(f.fch)
    f.fsc:SetScript("OnMouseWheel", function(sc, dl) S.Wheel(sc, f.fch, dl, 50) end)
    f.fwheel = function(x) x:EnableMouseWheel(true); x:SetScript("OnMouseWheel", function(_, dl) S.Wheel(f.fsc, f.fch, dl, 50) end) end      -- 5.0.699: the tiles take the wheel themselves and turn the page
    f.ftiles, f.fhdr = {}, {}
  end
  f.fsc:ClearAllPoints(); f.fsc:SetPoint("TOPLEFT", f.page, "TOPLEFT", 0, -46); f.fsc:SetPoint("BOTTOMRIGHT", f.page, "BOTTOMRIGHT", -8, 0); f.fsc:Show()
  local cw = w - 32; f.fch:SetWidth(cw)
  local cols = cw >= 540 and 3 or 2; local gap = 6; local tw = math.floor((cw - (cols - 1) * gap) / cols); local th = 44
  local y, ti, hi = 0, 0, 0
  for _, ak in ipairs(FEATAREAS) do
    local ar = areaOf(ak)
    local keys = {}
    for _, key in ipairs(modulesOf(ak)) do if ns.Modules.Status(key) ~= "notrelevant" then keys[#keys + 1] = key end end
    if #keys > 0 then
      hi = hi + 1
      local hd = f.fhdr[hi]; if not hd then hd = { t = f.fch:CreateFontString(nil, "OVERLAY", "GameFontNormal"), ln = f.fch:CreateTexture(nil, "ARTWORK") }; hd.ln:SetHeight(2); f.fhdr[hi] = hd end
      local fc = cfg().fcol or {}; cfg().fcol = fc
      local folded = fc["f" .. ak] == true
      hd.t:ClearAllPoints(); hd.t:SetPoint("TOPLEFT", f.fch, "TOPLEFT", 2, -y); hd.t:SetText((folded and "+  " or "-  ") .. ar.label .. "   " .. #keys); hd.t:SetTextColor(chip(ar)); hd.t:Show()
      hd.ln:ClearAllPoints(); hd.ln:SetPoint("TOPLEFT", f.fch, "TOPLEFT", 0, -(y + 19)); hd.ln:SetWidth(cw); hd.ln:SetColorTexture(tint(ar, .45)); hd.ln:Show()
      if not hd.btn then
        hd.btn = CreateFrame("Button", nil, f.fch); hd.btn:SetHeight(22); f.fwheel(hd.btn)
        hd.btn:SetScript("OnEnter", function(s2) if GameTooltip then S.TipAt(s2); GameTooltip:SetText("Collapse"); GameTooltip:AddLine("Click to fold or unfold this group.", .8, .8, .8, true); GameTooltip:Show() end end)
        hd.btn:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
      end
      hd.btn:ClearAllPoints(); hd.btn:SetPoint("TOPLEFT", f.fch, "TOPLEFT", 0, -y); hd.btn:SetWidth(cw); hd.btn:Show()
      hd.btn:SetScript("OnClick", function() fc["f" .. ak] = (not fc["f" .. ak]) or nil; S.Layout() end)
      y = y + 26
      for i, key in ipairs(keys) do if folded then break end
        ti = ti + 1
        local t = f.ftiles[ti]; if not t then t = newTile(f.fch); f.ftiles[ti] = t; f.fwheel(t) end
        local d = ns.Modules.Get(key); local st = ns.Modules.Status(key); local en = ns.Modules.Enabled(key)
        local TG = TAGS[key] or {}
        local desc = d.features and #d.features > 0 and table.concat(d.features, ". ", 1, math.min(8, #d.features)) or ns.Modules.StatusText(key)
        t:Show(); t:SetSize(tw, th); t:ClearAllPoints(); t:SetPoint("TOPLEFT", f.fch, "TOPLEFT", ((i - 1) % cols) * (tw + gap), -(y + math.floor((i - 1) / cols) * (th + gap)))
        local badge = (st == "soon" and "Soon") or (st == "other" and "Other") or (not en and "Off") or ""
        paintTile(t, ar, TG[1] or d.label, TG[2] or ns.Modules.StatusText(key), false, false, badge, true, d.icon, true)
        newTag(t, ns.News and ns.News.Module(key))
        homeStyle(t, ar, .045)
        t.chip:ClearAllPoints(); t.chip:SetPoint("LEFT", 8, 0)
        t.title:ClearAllPoints(); t.title:SetPoint("TOPLEFT", t, "TOPLEFT", 50, -9); t.title:SetWidth(tw - 50 - 36)
        t.sub:ClearAllPoints(); t.sub:SetPoint("TOPLEFT", t, "TOPLEFT", 50, -25); t.sub:SetWidth(tw - 58)
        do local sr, sg, sb = chip(ar); t.sub:SetTextColor(sr * .8 + .15, sg * .8 + .15, sb * .8 + .15) end
        t.badge:ClearAllPoints(); t.badge:SetPoint("TOPRIGHT", -8, -9); t.badge:SetTextColor(ns.Theme.C("dim"))
        t:SetAlpha(en and st ~= "soon" and 1 or .6)
        t.tipTitle = d.label or key
        t.tip = desc .. (st == "soon" and " Coming soon." or (not en and " It is switched off." or "")) .. "\nClick: go to it. Pages: " .. ar.label .. "."
        t:SetScript("OnClick", function()
          if st ~= "on" then return end
          if S.Thin(key) then S.OpenThin(key, _G.IsShiftKeyDown and _G.IsShiftKeyDown() == true); return end
          S.OpenModule(key); S.backTo = { page = "features" }
        end)
      end
      y = y + (folded and 0 or (math.ceil(#keys / cols) * (th + gap))) + 8
    end
  end
  for i = ti + 1, #f.ftiles do f.ftiles[i]:Hide() end
  for i = hi + 1, #f.fhdr do f.fhdr[i].t:Hide(); f.fhdr[i].ln:Hide(); if f.fhdr[i].btn then f.fhdr[i].btn:Hide() end end
  f.fch:SetHeight(y + 8)
  -- a redraw while you read keeps your place (it jumped back to the top on every redraw); only coming from another page starts at the top
  local mx = math.max(0, y + 8 - (tonumber(f.fsc:GetHeight()) or 0)); f.fsc:SetVerticalScroll(f.featSeen and math.min(tonumber(f.fsc:GetVerticalScroll()) or 0, mx) or 0); f.featSeen = true; scrollBar(f.fsc, f.fch)
end
local function pageMods(f, a, w, h)
  local c = cfg()
  if f.mpage then f.mpage:Hide() end
  if f.aprev then f.aprev:Hide() end; for _, b in ipairs(f.abtn or {}) do b:Hide() end
  if f.gback then f.gback:Hide() end
  -- 5.0.406 rule: a feature with nothing of its own to show has no page: its settings open in a window of their own and the area page stays
  if c.mod and S.Thin(c.mod) then local k = c.mod; c.mod = nil; pcall(S.OpenThin, k) end
  if c.mod and ns.Modules.Get(c.mod) and areaKey(ns.Modules.Get(c.mod)) == a.key then return pageMod(f, a, w, h, c.mod) end
  local GO = c.grp and GROUPS[c.grp]; if GO and GO.area ~= a.key then GO = nil end
  head(f, a, w, GO and GO.name or nil, GO and GO.tag or nil)
  local list = {}   -- a feature that is not for this character (the Beast notebook on a Warlock) is not listed at all
  local nat = 0
  for pass = 1, 2 do for _, key in ipairs(modulesOf(a.key)) do if ns.Modules.Status(key) ~= "notrelevant" and ((ns.Modules.Get(key).area == a.key) == (pass == 1)) then list[#list + 1] = key; if pass == 1 then nat = nat + 1 end end end end
  if GO then   -- a combined tile's page: a tile for each part, and a way back
    local keep = {}; for _, k in ipairs(GO.members) do for _, k2 in ipairs(list) do if k == k2 then keep[#keep + 1] = k end end end
    list = keep; nat = #list
    if not f.gback then f.gback = ns.Window.Button(f.page, "< Back", nil, 70, 20) end
    f.gback:ClearAllPoints(); f.gback:SetPoint("TOPRIGHT", f.page, "TOPRIGHT", 0, -4); f.gback:SetScript("OnClick", function() c.grp = nil; S.Layout() end); f.gback:Show()
  else   -- related features that share a tile: the group's first member's place holds the group tile
    for _, gk in ipairs(GORDER) do
      local G = GROUPS[gk]
      if G.area == a.key then
        local at, n = nil, 0; for i, k in ipairs(list) do for _, m in ipairs(G.members) do if k == m then n = n + 1; at = at or i end end end
        if n >= 2 then
          local out, placed = {}, false; local newNat = 0
          for i, k in ipairs(list) do
            local mine = false; for _, m in ipairs(G.members) do if k == m then mine = true end end
            if not mine then out[#out + 1] = k; if i <= nat then newNat = newNat + 1 end
            elseif not placed then out[#out + 1] = "grp:" .. gk; placed = true; if i <= nat then newNat = newNat + 1 end end
          end
          list, nat = out, newNat
        end
      end
    end
  end
  -- 3D + 3B: a tile per feature (icon, name, what it does, status), the picked one lit; at the right a live preview card of it with its buttons
  c.asel = c.asel or {}
  local sel = c.asel[a.key]; local okSel = false; for _, k in ipairs(list) do if k == sel then okSel = true end end
  if not okSel then sel = list[1]; c.asel[a.key] = sel end
  local side = 0   -- Grok mock-up: full-width two-column tiles; a click opens the feature page (its preview and settings)
  local lw = w - side - (side > 0 and 8 or 0)
  local cols = (lw >= 380) and 2 or 1
  local th = 46
  local tw = math.floor((lw - (cols - 1) * 8) / cols)
  for i, key in ipairs(list) do
    local gk = key:match("^grp:(.+)$"); local G = gk and GROUPS[gk]
    local d = ns.Modules.Get(key)
    if G then   -- a combined tile: the first part's icon, the parts' descriptions, one switch for all of them
      local m1 = ns.Modules.Get(G.members[1]) or {}
      local fe = {}; for _, m in ipairs(G.members) do local md = ns.Modules.Get(m); if md and md.features and md.features[1] then fe[#fe + 1] = (md.label or m) .. ": " .. md.features[1] end end
      d = { label = G.name, icon = m1.icon, features = fe }
    end
    local t = f.tiles[i]; if not t then t = newTile(f.page); f.tiles[i] = t end
    t:Show(); t.area = a; t:SetSize(tw, th); t:ClearAllPoints(); t:SetPoint("TOPLEFT", ((i <= nat and i or i - nat) - 1) % cols * (tw + 8), i <= nat and (-48 - math.floor((i - 1) / cols) * (th + 6)) or (-48 - math.ceil(nat / cols) * (th + 6) - 24 - math.floor((i - nat - 1) / cols) * (th + 6)))
    local st = G and "on" or ns.Modules.Status(key); local en; if G then en = grpOn(G) else en = ns.Modules.Enabled(key) end
    local what = (d.features and d.features[1]) and (d.features[1] .. ((#d.features > 1) and ("  +" .. (#d.features - 1)) or "")) or ns.Modules.StatusText(key)
    local badge = (st == "on" and not en) and "Off" or (st == "other" and "Other addon") or (st == "soon" and "Soon") or "On"
    local TG = G and { G.name, G.tag } or TAGS[key] or {}
    paintTile(t, a, TG[1] or d.label, TG[2] or what, key == sel and side > 0, false, badge, true, d.icon, true)
    newTag(t, ns.News and ns.News.Module(key))
  homeStyle(t, a, .045)      -- flat quiet card like the mock-up: faint area tint, hairline outline, no coloured edge bar
    t.chip:ClearAllPoints(); t.chip:SetPoint("LEFT", 8, 0)
    t.title:ClearAllPoints(); t.title:SetPoint("TOPLEFT", t, "TOPLEFT", 50, -9); t.title:SetWidth(tw - 50 - 40); t.title:SetJustifyV("TOP")
    t.badge:ClearAllPoints(); t.badge:SetPoint("TOPRIGHT", -10, -9)
    -- the one-word label under the name, in the area's colour (the full description is in the tooltip)
    t.sub:ClearAllPoints(); t.sub:SetPoint("TOPLEFT", t, "TOPLEFT", 50, -26); t.sub:SetWidth(tw - 50 - 8); t.sub:SetJustifyV("TOP"); if t.sub.SetWordWrap then t.sub:SetWordWrap(false) end
    do local sr, sg, sb = chip(a); t.sub:SetTextColor(sr * .8 + .15, sg * .8 + .15, sb * .8 + .15) end
    if st == "on" and en then t.badge:SetTextColor(statusRGB("on")) elseif st == "other" then t.badge:SetTextColor(statusRGB("other")) else t.badge:SetTextColor(ns.Theme.C("dim")) end
    -- the status as a small pill (green On, dim Off) at the right middle of the tile, as in the mock-up; the name and text stop before it
    if not t.pill then t.pill = RT(t, "ARTWORK", nil, "pill"); t.pill:SetHeight(16) end
    local bw = tonumber(t.badge:GetStringWidth()) or 14; local pwid = bw + 14
    t.pill:ClearAllPoints(); t.pill:SetPoint("TOPRIGHT", t, "TOPRIGHT", -8, -6); t.pill:SetWidth(pwid)
    t.badge:ClearAllPoints(); t.badge:SetPoint("CENTER", t.pill, "CENTER", 0, 0)
    t.title:SetWidth(math.max(40, tw - 50 - pwid - 12))
    local pr, pg, pb = ns.Theme.C("panel"); local br, bg2, bb
    if st == "on" and en then br, bg2, bb = statusRGB("on") else br, bg2, bb = ns.Theme.C("dim") end
    t.pill:SetColorTexture(pr + (br - pr) * .22, pg + (bg2 - pg) * .22, pb + (bb - pb) * .22, 1); t.pill:Show()
    -- a feature that can be switched is a small toggle (accent track when on, grey when off), not a text pill; Other addon and Soon keep their words
    if st == "on" then
      t.pill:Hide(); t.badge:Hide()
      local tg = t.tog
      if not tg then
        tg = CreateFrame("Button", nil, t); tg:SetSize(28, 18)
        tg.box = RT(tg, "ARTWORK", nil, "track"); tg.box:SetSize(22, 11); tg.box:SetPoint("CENTER")
        tg.knob = RT(tg, "OVERLAY", nil, "knob"); tg.knob:SetSize(7, 7)
        tg:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        t.tog = tg
      end
      tg:ClearAllPoints(); tg:SetPoint("TOPRIGHT", t, "TOPRIGHT", -6, -5)
      if en then tg.box:SetColorTexture(ns.Theme.C("accent")); tg.knob:SetColorTexture(.08, .07, .07, 1) else tg.box:SetColorTexture(.353, .373, .412, 1); tg.knob:SetColorTexture(.86, .86, .88, 1) end
      tg.knob:ClearAllPoints(); tg.knob:SetPoint("CENTER", tg.box, "CENTER", en and 5 or -5, 0)
      tg:SetScript("OnClick", function() if G then local nv = not grpOn(G); for _, m in ipairs(G.members) do ns.Modules.SetEnabled(m, nv) end else ns.Modules.SetEnabled(key, not ns.Modules.Enabled(key)) end S.Layout() end)
      tg:SetScript("OnEnter", function(x) if GameTooltip then S.TipAt(x); GameTooltip:SetText(d.label .. (en and ": On" or ": Off")); GameTooltip:AddLine(en and "Click to switch this feature off. While off nothing of it runs." or "Click to switch this feature on.", 1, 1, 1, true); GameTooltip:Show() end end)
      tg:Show()
      t.title:SetWidth(math.max(40, tw - 50 - 28 - 14))
    else t.badge:Show() end
    local desc = d.features and #d.features > 0 and table.concat(d.features, ". ", 1, math.min(4, #d.features)) or what
    t.tipTitle = d.label; t.tip = (side > 0) and "Click to see it on the right. Click again (or Open page) for its page: on or off, detect other addons, its settings." or ((st == "on") and (desc .. (S.Thin(key) and " Click to open it. Shift-click: on or off, detect and settings." or " Click to open its page.")) or "Coming soon. It moves in from 4.6 when its test marks are in.")
    t:SetScript("OnClick", function()
      S.backTo = nil
      if G and G.settings then c.page = "settings"; c.mod = nil; c.sec = G.settings; S.Layout(); return end      -- all the tooltip settings are on the one Tooltips page
      if G then c.grp = gk; S.Layout(); return end
      if S.Thin(key) then S.OpenThin(key, _G.IsShiftKeyDown and _G.IsShiftKeyDown() == true); return end      -- no empty page: the feature itself opens (Shift-click: its settings)
      if key == "addons" and not (_G.IsShiftKeyDown and _G.IsShiftKeyDown()) and ns.Modules.Status(key) == "on" and ns.Modules.Enabled(key) then   -- the Addon manager opens as the add-on list itself (Shift-click: its settings page)
        ns.Modules.Load(key, true); local ok, e = pcall(function() ns.AddonMgr.Open() end); if ok then cfg().mod = key; S.Layout(); return end; ns.Err("addon manager tile", e)
      end
      if not (_G.IsShiftKeyDown and _G.IsShiftKeyDown()) and ns.Modules.Status(key) == "on" and ns.Modules.Enabled(key) and not d.listText then   -- a tool whose page has no list of its own opens its window too
        local pt = ns.PageText and ns.PageText[key]; local okT, txt = false, nil; if pt then okT, txt = pcall(pt) end
        if not (okT and txt and txt ~= "") then
          local want = OPENBY[key]; local act
          for _, x in ipairs(d.actions or {}) do if type(x[1]) == "string" and ((want and x[1] == want) or (not want and x[1]:find("^Open"))) then act = x; break end end
          if act then ns.Modules.Load(key, true); local ok, e = pcall(act[2]); if not ok then ns.Err("tile open " .. key, e) end; cfg().mod = key; S.Layout(); return end
        end
      end
      if side > 0 and c.asel[a.key] ~= key then c.asel[a.key] = key; S.Layout() else cfg().mod = key; S.Layout() end
    end)
  end
  hiddenNote(f, a, modulesOf(a.key))
  if #list == 0 then emptyCard(f, a, w, "Nothing here for your character", "Features that fit your class and game appear on this page. Use Hidden at the top right to see what is left out and why.", 56) elseif f.empty then f.empty:Hide() end
  for i = #list + 1, #f.tiles do f.tiles[i]:Hide() end
  f.moreLbl = f.moreLbl or ns.Window.text(f.page, "GameFontNormalSmall", "dim")
  f.moreLbl:ClearAllPoints(); f.moreLbl:SetPoint("TOPLEFT", 0, -48 - math.ceil(nat / cols) * (th + 6) - 4); f.moreLbl:SetText(MORE[a.key] or "More"); f.moreLbl:SetShown(#list > nat)
  if a.key == "me" then
    local bottom = 48 + math.ceil(nat / cols) * (th + 6)
    if #list > nat then bottom = bottom + 24 + math.ceil((#list - nat) / cols) * (th + 6) end
    local nb = charInfo(f, a, w, bottom + 8)
    charDoll(f, a, w, (nb or bottom + 8) + 8)
  end
  if side == 0 or not sel then return end
  -- the card at the right
  local d = ns.Modules.Get(sel); local st = ns.Modules.Status(sel)
  local pp = f.aprev
  if not pp then
    pp = CreateFrame("Frame", nil, f.page); pp.bg = RT(pp, "BACKGROUND", nil, "card"); pp.bg:SetAllPoints()
    pp.t = pp:CreateFontString(nil, "OVERLAY", "GameFontNormal"); pp.t:SetPoint("TOPLEFT", 10, -7)
    pp.ln = pp:CreateTexture(nil, "ARTWORK"); pp.ln:SetHeight(2); pp.ln:SetPoint("TOPLEFT", 8, -27); pp.ln:SetPoint("TOPRIGHT", -8, -27)
    pp.clip = CreateFrame("Frame", nil, pp); if pp.clip.SetClipsChildren then pp.clip:SetClipsChildren(true) end
    pp.clip:SetPoint("TOPLEFT", 8, -32)
    pp.host = { body = CreateFrame("Frame", nil, pp.clip) }; pp.host.body:SetPoint("TOPLEFT", 0, 0)
    f.aprev = pp; S.Round(pp)
  end
  local pr, pg, pb = ns.Theme.C("panel"); pp.bg:SetColorTexture(pr, pg, pb, 1)
  local ar, ag, ab = chip(a); pp.t:SetTextColor(ar, ag, ab); pp.t:SetText(d.label); pp.ln:SetColorTexture(tint(a, .3))
  local cap
  if d.preview and st == "on" and ns.Modules.Enabled(sel) and ns.Preview and ns.Preview.Capture then ns.Modules.Load(sel); cap = ns.Preview.Capture(d.preview) end
  if not cap and ns.Preview and ns.Preview.DrawInto then
    local C = ns.Theme.C
    cap = { key = "areaf_" .. sel, draw = function(p)
      local tr, tg, tb = C("text"); local dr, dg, db = C("dim")
      p:Text(2, 2, ns.Modules.StatusText(sel), dr, dg, db, 220)
      for i, ft in ipairs(d.features or {}) do if i <= 8 then p:Text(2, 6 + i * 16, "- " .. ft, tr, tg, tb, 220) end end
    end }
  end
  if cap then
    pp.host.key = cap.key; ns.Preview.embed = pp.host
    local mw, mh = ns.Preview.DrawInto(pp.host, cap.draw); ns.Preview.embed = nil
    mw, mh = tonumber(mw) or 100, tonumber(mh) or 60
    local vh = math.min(mh + 4, 230)
    pp.host.body:SetSize(math.max(10, mw + 4), math.max(10, mh + 4)); pp.clip:SetSize(side - 16, math.max(10, vh))
    pp:ClearAllPoints(); pp:SetPoint("TOPLEFT", f.page, "TOPLEFT", lw + 8, -48); pp:SetSize(side, 32 + vh + 8); pp:Show()
    local by = -48 - (32 + vh + 8) - 8
    f.abtn = f.abtn or {}
    local acts = {
      { "Open page", function() cfg().mod = sel; S.Layout() end },
      { (ns.Modules.Enabled(sel) and "[x] " or "[ ] ") .. "On", function() ns.Modules.SetEnabled(sel, not ns.Modules.Enabled(sel)); S.Layout() end },
    }
    if d.preview and st == "on" then acts[#acts + 1] = { "Preview window", function() ns.Modules.Load(sel, true); d.preview() end } end
    local bl = {}
    for i, ac in ipairs(acts) do
      local b = f.abtn[i]; if not b then b = ns.Window.Button(f.page, "", nil, 100, 22); f.abtn[i] = b end
      b:SetLabel(ac[1]); b:SetScript("OnClick", popT("sel:" .. sel .. ":" .. ac[1], ac[2])); b:Show(); bl[#bl + 1] = b
    end
    for i = #acts + 1, #f.abtn do f.abtn[i]:Hide() end
    ns.Window.Flow(bl, lw + 8, by, side, 6, 22)
  end
end

local function pageSettings(f, a, w, h, icons)
  head(f, a, w, "Settings", "Look, windows and every feature.")
  -- 3B: the section list down the left, the content area (filter row, cards, live preview card) to its right
  local LW = 126
  local w0 = w - LW
  w = w0
  local P = f.sarea; if not P then P = CreateFrame("Frame", nil, f.page); f.sarea = P end
  P:ClearAllPoints(); P:SetPoint("TOPLEFT", f.page, "TOPLEFT", LW, 0); P:SetPoint("BOTTOMRIGHT", f.page, "BOTTOMRIGHT", 0, 0); P:Show()
  do local aw = tonumber(P:GetWidth()); if aw and aw > 100 and aw < w then w = aw end end      -- the real width of the area, so nothing runs past the scroll frame
  local rows = {
    { "Themes and accent colour", "Open", function() ns.Look.Show() end },
    { "What's new", "Open", function() ns.Dev.Notes() end },
    { "Setup", "Open", function() if ns.Load and ns.Load("tools") and ns.Setup then ns.Setup.Open() end end },
    { "Move over from 4.6", "Open", function() if ns.Load and ns.Load("tools") and ns.Migrate then ns.Migrate.Show() end end },
    { "Automatic", "Open", function() if ns.Load and ns.Load("extras") and ns.AutoAsk then ns.AutoAsk.Open() end end },
  }
  -- every feature that has a page of its own (the ones still coming soon have nothing to set yet), two columns
  local feats = {}
  for _, key in ipairs(ns.Modules.Keys()) do
    local d = ns.Modules.Get(key)
    if d and d.area and ns.Modules.Status(key) ~= "soon" then feats[#feats + 1] = { d.label or key, key } end
  end
  table.sort(feats, function(a, b) return a[1] < b[1] end)
  local half = math.floor((w - 8) / 2)
  local rowParent
  local function row(i, label, btn, fn, x, y, width, icon)
    local r = f.srows[i]
    if not r then
      r = CreateFrame("Frame", nil, f.sbody or P); r.bg = RT(r, "BACKGROUND", nil, "field"); r.bg:SetAllPoints()
      r.t = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.t:SetPoint("LEFT", 10, 0)
      r.b = ns.Window.Button(r, "", nil, 60, 20); r.b:SetPoint("RIGHT", -4, 0); f.srows[i] = r
    end
    r:SetParent(rowParent or P); r:Show(); r:SetSize(width, 26); r:ClearAllPoints(); r:SetPoint("TOPLEFT", x, y)
    r.b:SetSize(56, 20); r.b:ClearAllPoints(); r.b:SetPoint("RIGHT", -4, 0)
    if r.s then r.s:SetText("") end
    if icon then      -- the feature's own icon in front of its name (rows show icons, not just names)
      if not r.ico then r.ico = r:CreateTexture(nil, "ARTWORK"); r.ico:SetSize(16, 16); r.ico:SetPoint("LEFT", 8, 0) end
      setIconTex(r.ico, icon, nil, .88, .88, .94); r.ico:Show()
    elseif r.ico then r.ico:Hide() end
    r.t:ClearAllPoints(); r.t:SetPoint("LEFT", icon and 28 or 10, 0); r.t:SetPoint("RIGHT", r.b, "LEFT", -6, 0); r.t:SetJustifyH("LEFT"); r.t:SetWordWrap(false)   -- the label runs up to the button, never under it
    local pr, pg, pb = ns.Theme.C("btn"); r.bg:SetColorTexture(pr, pg, pb, 1)
    local tr, tg, tb = ns.Theme.C("text"); r.t:SetTextColor(tr, tg, tb); r.t:SetText(label)
    if r.s then r.s:SetText("") end
    r.b:SetLabel(btn); r.b:SetScript("OnClick", popT("row:" .. tostring(label), fn))
  end
  -- search box and filters (beta223): type to find any setting by its name, tip or tab; the filters list what you changed or what is off
  if not f.search then
    local e = CreateFrame("EditBox", nil, P); e:SetAutoFocus(false); e:SetFontObject("GameFontHighlightSmall"); e:SetTextInsets(6, 6, 0, 0); e:SetHeight(22); e:SetMaxLetters(40)
    e.bg = ns.Window.fill(e, "BACKGROUND", "inset"); e.bg:SetAllPoints()
    e.hint = e:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); e.hint:SetPoint("LEFT", 8, 0); e.hint:SetText("Search settings...")
    e:SetScript("OnTextChanged", function(self) self.hint:SetShown(self:GetText() == ""); local t = self:GetText(); if t ~= (f.q or "") then f.q = t; S.Layout() end end)
    e:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
    e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    f.search = e; f.fbtns = {}
    for i, fl in ipairs({ { "all", "All" }, { "changed", "Changed" }, { "off", "Off" } }) do
      local b = ns.Window.Button(P, fl[2], function() f.flt = fl[1]; S.Layout() end, 76, 20); f.fbtns[i] = { b, fl[1] }
      b:SetScript("OnEnter", function(self) if GameTooltip then S.TipAt(self); GameTooltip:SetText(fl[2]); GameTooltip:AddLine(fl[1] == "all" and "Every feature." or fl[1] == "changed" and "Only settings you changed from their default." or "Only features that are switched off.", 1, 1, 1, true); GameTooltip:Show() end end)
      b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    end
  end
  f.search:Hide(); f.q = ""      -- the top search of the window already finds any page, setting or item, so a second search box here is gone
  local same = function(a, b) if a == b then return true end if type(a) ~= "table" or type(b) ~= "table" then return false end for k = 1, 4 do if a[k] ~= b[k] then return false end end return true end
  local flt, q = f.flt or "all", (f.q or ""):lower()
  for i, e in ipairs(f.fbtns) do e[1]:ClearAllPoints(); e[1]:SetPoint("TOPLEFT", (i - 1) * 70, -44); e[1]:SetWidth(66); e[1]:SetSelected(flt == e[2]); e[1]:Show() end
  local list = {}
  if flt == "changed" or q ~= "" then
    if flt == "changed" then
      local m = AzerothMentor5DB.m or {}
      for _, mod in ipairs(ns.Settings.Modules()) do
        for _, sp in ipairs(ns.Settings.List(mod)) do
          local sv = m[mod] and m[mod][sp.key]
          local hay = q == "" or ((sp.label or "") .. " " .. (sp.tip or "") .. " " .. (sp.tab or "")):lower():find(q, 1, true)
          if sv ~= nil and not same(sv, sp.default) and hay and ns.Settings.Applies(sp) then list[#list + 1] = { module = mod, spec = sp } end
        end
      end
    else list = ns.Settings.Search(q) end
  elseif flt == "off" then
    for _, key in ipairs(ns.Modules.Keys()) do local d = ns.Modules.Get(key); if d and d.area and ns.Modules.Status(key) ~= "soon" and not ns.Modules.Enabled(key) then list[#list + 1] = { feature = key } end end
  end
  -- 3B: a strip of sections across the top; the section shows its features as panels (a coloured chip, the name, a 3 px rule, the on/off switch, then the feature's own settings)
  local SECS = {
    { "general", "General" }, { "cards", "Cards" }, { "tips", "Tooltips", { "unittip", "itemtip", "tipcursor", "mobwhy", "world", "items", "gear", "vendor", "disenchant", "bestfor", "account", "track", "tames", "pet" } }, { "plates", "Nameplates", { "nameplates" } }, { "ctext", "Combat text", { "combattext" } },
    { "profs", "Professions", { "professions", "fishing", "sparkle", "crafts", "profit", "disenchant" } }, { "auto", "Automation", { "autoask", "qol", "smallhelp", "manadrink", "macroranks", "frames", "mood", "gamemenu", "launcher" } }, { "more", "All features" } }
  S.Secs = SECS
  local SI = "Interface\\Icons\\"
  local SECICO = { general = SI .. "INV_Misc_Gear_01", looks = SI .. "INV_Misc_Spyglass_02", cards = SI .. "INV_Misc_Note_01", tips = SI .. "INV_Misc_Note_05", plates = SI .. "INV_Misc_Map_01", ctext = SI .. "Ability_Warrior_BattleShout", profs = SI .. "Trade_Engraving", auto = SI .. "INV_Gizmo_01", more = SI .. "INV_Misc_Book_09" }
  local cur = flt ~= "all" and "" or cfg().sec or "general"; if cur == "looks" then cur = "general" end      -- 5.0.461: Looks and dock joined General (two thin pages became one)
  local SECAREA = { general = "settings", looks = "home", cards = "pinned", tips = "pinned", plates = "combat", ctext = "combat", profs = "profs", auto = "tools", more = "learn" }   -- 3B: the colour of each section
  local SECGLYPH = { general = "list", looks = "star", cards = "bag", tips = "bulb", plates = "target", ctext = "combat", profs = "hammer", auto = "code", more = "grid" }
  f.secb = f.secb or {}
  local sb = {}
  for i, sc in ipairs(SECS) do
    local b = f.secb[i]; if not b then b = ns.Window.Button(P, "", nil, 80, 20); f.secb[i] = b end
    if prism() then      -- 3B: each section is a menu row with its own area chip; the open one is tinted in that colour, its name in that colour
      local ak = SECAREA[sc[1]] or "settings"; local sa = areaOf(ak); local r, g, bl = chip(sa)
      if not b.am5chip then b.am5chip = RT(b, "ARTWORK", nil, "mini"); b.am5chip:SetSize(20, 20); b.am5chip:SetPoint("LEFT", 5, 0); b.am5ico = b:CreateTexture(nil, "OVERLAY"); b.am5ico:SetSize(14, 14); b.am5ico:SetPoint("CENTER", b.am5chip) end
      local on = cur == sc[1]
      b.alignLeft, b.noIcon = 32, true
      b.am5chip:SetColorTexture(on and r or 0, on and g or 0, on and bl or 0, 1); if not on then b.am5chip:SetColorTexture(tint(sa, .45)) end
      setIconTex(b.am5ico, nil, SECGLYPH[sc[1]] or "sun", on and r * .11 or r, on and g * .11 or g, on and bl * .11 or bl); b.am5chip:Show(); b.am5ico:Show()
      if on then local ir, ig, ib = ns.Theme.C("inset"); b.custom = { ir + (r - ir) * .2, ig + (g - ig) * .2, ib + (bl - ib) * .2 }; b.fgCol = { r, g, bl } else b.custom, b.fgCol = nil, { ns.Theme.C("soft") } end
      b.flat = not on
      b:SetLabel(sc[2]); b:SetSelected(false)
    else
      b.alignLeft, b.noIcon, b.custom, b.fgCol, b.flat = nil, nil, nil, nil, nil; if b.am5chip then b.am5chip:Hide(); b.am5ico:Hide() end
      b:SetLabel(((iconStyle() == "game" and SECICO[sc[1]]) and ("|T" .. SECICO[sc[1]] .. ":13:13:0:0:64:64:5:59:5:59|t ") or "") .. sc[2]); b:SetSelected(cur == sc[1])
    end
    b:SetScript("OnClick", function() cfg().sec = sc[1]; f.flt = "all"; S.Layout() end); b:Show(); sb[#sb + 1] = b
    if b.paint then b.paint(b) end; if b.place then pcall(b.place, b) end
  end
  for i = #SECS + 1, #f.secb do f.secb[i]:Hide() end
  for i, b in ipairs(sb) do b:SetSize(LW - 8, 26); b:ClearAllPoints(); b:SetPoint("TOPLEFT", f.page, "TOPLEFT", 0, -48 - (i - 1) * 30) end
  local sy = -74
  if not f.ssc then
    f.ssc = CreateFrame("ScrollFrame", nil, P); f.ssc:EnableMouseWheel(true)
    f.sbody = CreateFrame("Frame", nil, f.ssc); f.ssc:SetScrollChild(f.sbody)
    f.ssc:SetScript("OnMouseWheel", function(sc, dl) S.Wheel(sc, f.sbody, dl, 40) end)
    f.spn = {}
  end
  if flt ~= "all" then      -- Changed and Off: one scrolling list beside the sections, each row with what it is now, what it was, and a way back
    if f.dstat then f.dstat:Hide() end; if f.prevp then f.prevp:Hide() end; if f.flist then f.flist:Hide() end; if f.rst then f.rst:Hide() end; if ns.Preview then ns.Preview.embed = nil end
    for _, pn in pairs(f.spn) do pn:Hide() end; for _, rw in pairs(f.crd or {}) do rw:Hide() end; if f.basic then f.basic:Hide() end
    f.note:SetText(#list == 0 and (flt == "changed" and "Nothing changed. Everything is as it came." or "Every feature is on.") or (flt == "changed" and (#list .. " changed") or (#list .. " off"))); f.note:ClearAllPoints(); f.note:SetPoint("TOPLEFT", P, "TOPLEFT", 2, -74); f.note:SetWidth(w - 8); f.note:Show()
    f.ssc:ClearAllPoints(); f.ssc:SetPoint("TOPLEFT", P, "TOPLEFT", 0, -94); f.ssc:SetPoint("BOTTOMRIGHT", P, "BOTTOMRIGHT", 0, 0); f.ssc:Show(); local rw = w - 12; f.sbody:SetWidth(rw); f.sbody:Show(); f.clist = f.clist or {}
    local function say(sp, v)
      if type(v) == "boolean" then return v and "On" or "Off" elseif type(v) == "table" then return ("|cff%02x%02x%02x#####|r"):format((tonumber(v[1]) or 1) * 255, (tonumber(v[2]) or 1) * 255, (tonumber(v[3]) or 1) * 255):gsub("#####", "colour") end
      for _, ch in ipairs(sp.choices or {}) do if ch[1] == v then return tostring(ch[2]) end end
      return v == nil and "-" or tostring(v)
    end
    local last, y2 = nil, 0; local ar, ag, ab = ns.Theme.C("accent")
    for i, it in ipairs(list) do
      local c = f.clist[i]
      if not c then
        c = CreateFrame("Button", nil, f.sbody); c:SetHeight(32); f.clist[i] = c; c.bg = RT(c, "BACKGROUND", nil, "field"); c.bg:SetAllPoints()
        c.t = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); c.t:SetPoint("TOPLEFT", 9, -4); c.t:SetJustifyH("LEFT"); c.t:SetWordWrap(false); c.s = c:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); c.s:SetPoint("BOTTOMLEFT", 9, 4); c.s:SetJustifyH("LEFT"); c.s:SetWordWrap(false)
        c.b = ns.Window.Button(c, "Reset", nil, 52, 20); c.b:SetPoint("RIGHT", -5, 0); c.b.noIcon = true
        c:SetScript("OnEnter", function(x) x.bg:SetColorTexture(ns.Theme.C("btnHot")); if GameTooltip then S.TipAt(x); GameTooltip:SetText(x.tt or ""); if x.tx then GameTooltip:AddLine(x.tx, 1, 1, 1, true) end GameTooltip:Show() end end)
        c:SetScript("OnLeave", function(x) x.bg:SetColorTexture(ns.Theme.C("btn")); if GameTooltip then GameTooltip:Hide() end end)
      end
      local d = ns.Modules.Get(it.feature or it.module) or {}
      c:ClearAllPoints(); c:SetPoint("TOPLEFT", 0, -y2); c:SetWidth(rw); c.bg:SetColorTexture(ns.Theme.C("btn")); c.t:SetWidth(rw - 78); c.s:SetWidth(rw - 78); c.t:SetTextColor(ns.Theme.C("text")); c:Show(); y2 = y2 + 35
      if it.feature then
        c.t:SetText(d.label or it.feature); c.s:SetText(areaOf(d.area).label .. "  -  off"); c.tt, c.tx = d.label, d.features and d.features[1]; c.b:SetLabel("Turn on")
        c:SetScript("OnClick", function() S.OpenModule(it.feature) end); c.b:SetScript("OnClick", function() ns.Modules.SetEnabled(it.feature, true); S.Layout() end)
      else
        local sp, m1 = it.spec, it.module
        c.t:SetText((sp.label or tostring(sp.key)) .. "   |cff" .. ("%02x%02x%02x"):format(ar * 255, ag * 255, ab * 255) .. say(sp, ns.Settings.Get(m1, sp.key)) .. "|r  |cff8f9bb3was " .. say(sp, sp.default) .. "|r")
        c.s:SetText((d.label or m1) .. (sp.tab and (" > " .. sp.tab) or "")); c.tt, c.tx = sp.label, sp.tip; c.b:SetLabel("Reset")
        c:SetScript("OnClick", function() S.OpenSetting(m1, sp.key) end); c.b:SetScript("OnClick", function() ns.Settings.Set(m1, sp.key, sp.default); S.Layout() end)
      end
    end
    for i = #list + 1, #f.clist do f.clist[i]:Hide() end; for i = 1, #f.srows do f.srows[i]:Hide() end; for _, hd in ipairs(f.shd or {}) do hd:Hide() end
    f.sbody:SetHeight(math.max(10, y2)); if f.cflt ~= flt then f.cflt = flt; f.ssc:SetVerticalScroll(0) end; scrollBar(f.ssc, f.sbody); if f.ssc.am5bar and f.ssc.am5bar.update then f.ssc.am5bar.update() end
    return
  end
  if f.cflt then f.cflt = nil; f.ssc:SetVerticalScroll(0) end; for _, c in ipairs(f.clist or {}) do c:Hide() end; if f.basic and cur ~= "general" then f.basic:Hide() end
  -- the detect line: another addon that already does what the features of this section do, and is loaded
  if not f.dstat then f.dstat = P:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); f.dstat:SetJustifyH("LEFT") end
  local seen, nseen, dlabel = nil, 0, nil
  do
    local sec1; for _, x in ipairs(SECS) do if x[1] == cur then sec1 = x end end
    for _, k in ipairs(sec1 and sec1[3] or {}) do local o = ns.Modules.Other(k); if o then nseen = nseen + 1; if not seen then seen, dlabel = o, (ns.Modules.Get(k) or {}).label or k end end end
  end
  if seen then
    f.dstat:ClearAllPoints(); f.dstat:SetPoint("TOPLEFT", P, "TOPLEFT", 2, sy + 2); f.dstat:SetWidth(w - 4); f.dstat:SetTextColor(.58, .82, .49)
    f.dstat:SetText(seen .. " found: " .. dlabel .. " stands aside" .. (nseen > 1 and (" (+" .. (nseen - 1) .. " more)") or "")); f.dstat:Show(); sy = sy - 18
  else f.dstat:Hide() end
  local sideW = 0      -- the live preview is its own card at the right when the page is wide enough
  -- the live preview is pinned above the scrolling settings, so it stays in view while you change them (the same preview the Preview button opens, drawn with the real code)
  do
    local secp; for _, x in ipairs(SECS) do if x[1] == cur then secp = x end end
    local pk; for _, key in ipairs(secp and secp[3] or {}) do local d = ns.Modules.Get(key); if d and d.preview and not NOPREV[key] and d.status == "on" and ns.Modules.Enabled(key) and cur ~= "auto" then pk = key; break end end      -- Automation has nothing to look at: its preview only repeated its own switches
    local cap
    if pk and ns.Preview and ns.Preview.Capture then ns.Modules.Load(pk); cap = ns.Preview.Capture(ns.Modules.Get(pk).preview) end
    if not cap and (cur == "general" or cur == "cards") and ns.Preview and ns.Preview.DrawInto then
      -- sections with no feature preview of their own show a sample card in the current theme (and the first card's size/opacity on the Cards page)
      local C = ns.Theme.C
      cap = { key = "sample_" .. cur, draw = function(p)
        local a = cur == "general" and cfg() or ((ns.Dock and ns.Dock.Cards and ns.Dock.Cards()[1]) and ns.Window.cfg("card_" .. ns.Dock.Cards()[1])) or {}
        local sc, al = tonumber(a.scale) or 1, tonumber(a.alpha) or 1
        local bw, bh = math.floor(200 * sc), math.floor(86 * sc)
        local br, bg2, bb = C("bg"); local hr, hg, hb = C("head"); local ar, ag, ab = C("accent"); local tr, tg, tb = C("text"); local dr, dg, db = C("dim")
        p:Box(0, 0, bw, bh, br, bg2, bb, al); p:Box(0, 0, bw, math.floor(20 * sc), hr, hg, hb, al); p:Box(0, 0, 3, bh, ar, ag, ab, al)
        p:Text(8, 4, "Sample card", ar, ag, ab); p:Text(8, math.floor(26 * sc), "A line of card text", tr, tg, tb); p:Text(8, math.floor(42 * sc), "A dim detail line", dr, dg, db)
        p:Text(8, math.floor(60 * sc), "[ Button ]", ar, ag, ab)
      end }
    end
    local pp = f.prevp
    local listTop
    if cap then
      if not pp then
        pp = CreateFrame("Frame", nil, P); pp.bg = RT(pp, "BACKGROUND", nil, "card"); pp.bg:SetAllPoints()
        pp.t = pp:CreateFontString(nil, "OVERLAY", "GameFontNormal"); pp.t:SetPoint("TOPLEFT", 10, -7)
        pp.ln = pp:CreateTexture(nil, "ARTWORK"); pp.ln:SetHeight(2); pp.ln:SetPoint("TOPLEFT", 8, -27); pp.ln:SetPoint("TOPRIGHT", -8, -27)
        pp.clip = CreateFrame("Frame", nil, pp); if pp.clip.SetClipsChildren then pp.clip:SetClipsChildren(true) end
        pp.clip:SetPoint("TOPLEFT", 8, -32)
        pp.host = { body = CreateFrame("Frame", nil, pp.clip) }; pp.host.body:SetPoint("TOPLEFT", 0, 0)
        f.prevp = pp; S.Round(pp)
      end
      local pr, pg, pb = ns.Theme.C("panel"); pp.bg:SetColorTexture(pr, pg, pb, 1)
      local ar, ag, ab = chip(AREAS[1]); pp.t:SetTextColor(ar, ag, ab); pp.t:SetText("Live preview"); pp.ln:SetColorTexture(tint(AREAS[1], .3))
      pp.host.key = cap.key; ns.Preview.embed = pp.host
      local mw, mh = ns.Preview.DrawInto(pp.host, cap.draw)
      mw, mh = tonumber(mw) or 100, tonumber(mh) or 60
      local side = w >= 900 and (tonumber(P:GetHeight()) or 600) < 480      -- the preview sits above the settings (they take the whole width, two columns) unless the window is wide and short
      local kk = math.min(1, ((side and 228 or (w - 20)) - 2) / math.max(1, mw + 4)); pp.host.body:SetScale(kk)      -- a wide preview shrinks to fit the Compact window instead of losing both ends
      local vh = math.min(mh * kk + 4, side and 330 or 150)           -- tall previews are cut at 150 px so the settings keep their room
      pp.host.body:SetSize(math.max(10, mw + 4), math.max(10, mh + 4)); pp.host.body:ClearAllPoints(); pp.host.body:SetPoint("TOP", pp.clip, "TOP", 0, 0)      -- centred in the card
      if side then
        sideW = 244; pp.clip:SetSize(sideW - 16, math.max(10, vh))
        pp:ClearAllPoints(); pp:SetPoint("TOPRIGHT", P, "TOPRIGHT", 0, sy); pp:SetSize(sideW - 8, 32 + vh + 8); pp:Show(); listTop = sy - (32 + vh + 8) - 6
      else
        pp.clip:SetSize(w - 20, math.max(10, vh))
        pp:ClearAllPoints(); pp:SetPoint("TOPLEFT", P, "TOPLEFT", 0, sy); pp:SetSize(w - 4, 32 + vh + 8); pp:Show()
        sy = sy - (32 + vh + 8) - 6
      end
    else if pp then pp:Hide() end; if ns.Preview then ns.Preview.embed = nil end end
    -- under the preview: the section's features as a short list (name, tiny on/off switch). A click jumps to that feature's settings (and opens it); Open all / Fold all
    local fl = f.flist
    local keys = {}
    if listTop and secp and secp[3] then for _, key in ipairs(secp[3]) do local d = ns.Modules.Get(key); if d and ns.Modules.Status(key) ~= "notrelevant" then keys[#keys + 1] = key end end end
    if #keys > 1 then
      if not fl then
        fl = CreateFrame("Frame", nil, P); fl.bg = RT(fl, "BACKGROUND", nil, "card"); fl.bg:SetAllPoints()
        fl.t = fl:CreateFontString(nil, "OVERLAY", "GameFontNormal"); fl.t:SetPoint("TOPLEFT", 10, -6); fl.t:SetText("Features")
        fl.ln = fl:CreateTexture(nil, "ARTWORK"); fl.ln:SetHeight(2); fl.ln:SetPoint("TOPLEFT", 8, -24); fl.ln:SetPoint("TOPRIGHT", -8, -24)
        fl.rows = {}
        fl.openAll = ns.Window.Button(fl, "Open all", nil, 70, 18); fl.foldAll = ns.Window.Button(fl, "Fold all", nil, 70, 18)
        f.flist = fl; S.Round(fl)
      end
      local pr, pg, pb = ns.Theme.C("panel"); fl.bg:SetColorTexture(pr, pg, pb, 1)
      local ar, ag, ab = chip(AREAS[1]); fl.t:SetTextColor(ar, ag, ab); fl.ln:SetColorTexture(tint(AREAS[1], .3))
      local avail = (tonumber(P:GetHeight()) or 420) + listTop - 8 - 52      -- room for the rows once the heading and the two buttons are counted
      local nrow = math.max(0, math.min(#keys, math.floor(avail / 20)))
      for i = 1, nrow do
        local key = keys[i]; local d = ns.Modules.Get(key)
        local rw = fl.rows[i]
        if not rw then
          rw = CreateFrame("Button", nil, fl); rw:SetHeight(20)
          rw.hl = rw:CreateTexture(nil, "BACKGROUND"); rw.hl:SetAllPoints(); rw.hl:Hide()
          rw.ico = rw:CreateTexture(nil, "ARTWORK"); rw.ico:SetSize(14, 14); rw.ico:SetPoint("LEFT", 6, 0); rw.ico:SetTexCoord(.08, .92, .08, .92)
          rw.t = rw:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); rw.t:SetPoint("LEFT", rw.ico, "RIGHT", 6, 0); rw.t:SetJustifyH("LEFT"); rw.t:SetWordWrap(false)
          rw.box = RT(rw, "ARTWORK", nil, "track"); rw.box:SetSize(22, 10); rw.box:SetPoint("RIGHT", -8, 0)
          rw.knob = RT(rw, "OVERLAY", nil, "knob"); rw.knob:SetSize(6, 6)
          rw.sw = CreateFrame("Button", nil, rw); rw.sw:SetSize(30, 20); rw.sw:SetPoint("RIGHT", -4, 0)
          fl.rows[i] = rw
        end
        local en = ns.Modules.Enabled(key); local a = areaOf(d.area); if a.key ~= d.area then a = AREAS[1] end
        local r, g, bl = chip(a)
        rw:ClearAllPoints(); rw:SetPoint("TOPLEFT", fl, "TOPLEFT", 4, -28 - (i - 1) * 20); rw:SetPoint("TOPRIGHT", fl, "TOPRIGHT", -4, -28 - (i - 1) * 20)
        if d.icon then setIconTex(rw.ico, d.icon, nil, r + (1 - r) * .25, g + (1 - g) * .25, bl + (1 - bl) * .25); rw.ico:Show() else rw.ico:Hide() end
        rw.t:SetWidth(sideW - 8 - 8 - 6 - 14 - 6 - 40); rw.t:SetText(d.label or key); if en then rw.t:SetTextColor(ns.Theme.C("text")) else rw.t:SetTextColor(ns.Theme.C("dim")) end
        if en then rw.box:SetColorTexture(ns.Theme.C("accent")); rw.knob:SetColorTexture(.08, .07, .07, 1) else rw.box:SetColorTexture(.353, .373, .412, 1); rw.knob:SetColorTexture(.86, .87, .9, 1) end
        rw.knob:ClearAllPoints(); rw.knob:SetPoint("CENTER", rw.box, "CENTER", en and 5 or -5, 0)
        rw.hl:SetColorTexture(ns.Theme.C("btn")); rw.hl:SetAlpha(.6)
        rw:SetScript("OnClick", function() local ex = cfg().pexp or {}; cfg().pexp = ex; ex[key] = true; f.jump = key; S.Layout() end)
        rw:SetScript("OnEnter", function(x) x.hl:Show(); if GameTooltip then GameTooltip:SetOwner(x, "ANCHOR_LEFT"); GameTooltip:SetText(d.label or key); GameTooltip:AddLine("Click to jump to its settings. The switch turns the feature on or off.", 1, 1, 1, true); GameTooltip:Show() end end)
        rw:SetScript("OnLeave", function(x) x.hl:Hide(); if GameTooltip then GameTooltip:Hide() end end)
        rw.sw:SetScript("OnClick", function() ns.Modules.SetEnabled(key, not ns.Modules.Enabled(key)); S.Layout() end)
        rw.sw:SetScript("OnEnter", function(x) rw.hl:Show(); if GameTooltip then GameTooltip:SetOwner(x, "ANCHOR_LEFT"); GameTooltip:SetText((d.label or key) .. (ns.Modules.Enabled(key) and ": On" or ": Off")); GameTooltip:AddLine("Click to switch it " .. (ns.Modules.Enabled(key) and "off." or "on."), 1, 1, 1, true); GameTooltip:Show() end end)
        rw.sw:SetScript("OnLeave", function() rw.hl:Hide(); if GameTooltip then GameTooltip:Hide() end end)
        rw:Show()
      end
      for i = nrow + 1, #fl.rows do fl.rows[i]:Hide() end
      local function setAll(open) local ex = cfg().pexp or {}; cfg().pexp = ex; for _, k in ipairs(keys) do ex[k] = open end; S.Layout() end
      fl.openAll:SetScript("OnClick", function() setAll(true) end); fl.foldAll:SetScript("OnClick", function() setAll(false) end)
      local by = -28 - nrow * 20 - 4
      fl.openAll:ClearAllPoints(); fl.openAll:SetPoint("TOPLEFT", 8, by); fl.foldAll:ClearAllPoints(); fl.foldAll:SetPoint("LEFT", fl.openAll, "RIGHT", 4, 0)
      fl:ClearAllPoints(); fl:SetPoint("TOPRIGHT", P, "TOPRIGHT", 0, listTop); fl:SetSize(sideW - 8, 28 + nrow * 20 + 28); fl:Show()
    elseif fl then fl:Hide() end
  end
  f.ssc:ClearAllPoints(); f.ssc:SetPoint("TOPLEFT", P, "TOPLEFT", 0, sy); f.ssc:SetPoint("BOTTOMRIGHT", P, "BOTTOMRIGHT", -sideW, 0); f.ssc:Show()
  if sideW > 0 then w = w - sideW; half = math.floor((w - 8) / 2) end   -- the two-column rows must fit beside the preview card, not run under it
  w = w - 10; half = math.floor((w - 8) / 2)      -- room for the thin scroll bar
  f.sbody:SetWidth(w); f.sbody:Show(); rowParent = f.sbody
  for _, pn in pairs(f.spn) do pn:Hide() end
  if f.crd then for _, rw in pairs(f.crd) do rw:Hide() end end
  -- Reset: put this section's features back to their defaults (asks twice)
  if not f.rst then f.rst = ns.Window.Button(P, "Reset", nil, 58, 22) end
  local sec0; for _, x in ipairs(SECS) do if x[1] == cur then sec0 = x end end
  if sec0 and sec0[3] then
    f.rst:ClearAllPoints(); f.rst:SetPoint("TOPLEFT", 3 * 70 + 8, -44); f.rst:SetLabel(f.rstSure == cur and "Sure?" or "Reset")
    f.rst:SetScript("OnClick", function()
      if f.rstSure == cur then f.rstSure = nil; ns.Settings.LoadFor(sec0[3]); for _, k in ipairs(sec0[3]) do ns.Settings.Reset(k) end; S.Layout() else f.rstSure = cur; S.Layout() end
    end)
    f.rst:SetScript("OnEnter", function(b) if GameTooltip then S.TipAt(b); GameTooltip:SetText("Reset this section"); GameTooltip:AddLine("Puts every setting of the features in this section back to its default. What they have learned stays. Click twice.", 1, 1, 1, true); GameTooltip:Show() end end)
    f.rst:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    f.rst:Show()
  else f.rstSure = nil end
  f.shd = f.shd or {}
  local NAMES = { qol = "Quality of life", items = "Items", party = "Party", gear = "Gear", world = "World", combat = "Combat", tools = "Tools", me = "Me", profs = "Professions", learn = "Learn" }
  local nh, nr = 0, 0
  local function header(a, title, y)   -- a section heading inside the scrolled body
    nh = nh + 1
    local hd = f.shd[nh]
    if not hd then
      hd = CreateFrame("Frame", nil, f.sbody); hd:SetHeight(26)
      hd.band = RT(hd, "BACKGROUND", nil, "nav"); hd.band:SetAllPoints()
      hd.chip = RT(hd, "ARTWORK", nil, "mini"); hd.chip:SetSize(18, 18); hd.chip:SetPoint("LEFT", 4, 1)
      hd.ico = hd:CreateTexture(nil, "OVERLAY"); hd.ico:SetSize(14, 14); hd.ico:SetPoint("CENTER", hd.chip); hd.ico:SetTexCoord(.08, .92, .08, .92)
      hd.t = hd:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); hd.t:SetPoint("LEFT", hd.chip, "RIGHT", 7, 0)
      hd.ln = hd:CreateTexture(nil, "ARTWORK"); hd.ln:SetHeight(4); hd.ln:SetPoint("BOTTOMLEFT", 0, 0); hd.ln:SetPoint("BOTTOMRIGHT", 0, 0)
      f.shd[nh] = hd
    end
    local r, g, bl = chip(a)
    hd:SetWidth(w - 4); hd:ClearAllPoints(); hd:SetPoint("TOPLEFT", 0, y); hd:Show()
    hd.chip:SetColorTexture(tint(a, .45)); if a.ic then setIco(hd.ico, a); hd.ico:Show() else hd.ico:Hide() end
    hd.band:SetColorTexture(0, 0, 0, 0); hd.t:SetTextColor(r, g, bl); hd.t:SetText(title); hd.ln:SetHeight(1); hd.ln:SetColorTexture(tint(a, .7))
    return y - (cfg().compact and 26 or 32)
  end
  local function rowsGrid(items, y)   -- rows put back to the old two-column button list inside the scrolled body
    local one = half < 170      -- the Compact window: one column, so the names are never cut to two letters
    for i, it in ipairs(items) do
      local col = one and 0 or (i - 1) % 2
      nr = nr + 1; local r = row(nr, it[1], it[2], it[3], col * (half + 8), y, one and (w - 4) or half, it[4])
      if one or col == 1 or i == #items then y = y - (cfg().compact and 24 or 28) end
    end
    return y - 6
  end
  -- one feature as a panel: header (chip, name, On/Off), then its settings drawn inline
  local function panel(key, x, y, pw, idx, many)
    local d = ns.Modules.Get(key); if not d or ns.Modules.Status(key) == "notrelevant" then return 0 end
    local pn = f.spn[key]
    if not pn then
      pn = CreateFrame("Frame", nil, f.sbody)
      pn.bg = RT(pn, "BACKGROUND", nil, "tile"); pn.bg:SetAllPoints()
      pn.band = RT(pn, "BACKGROUND", 1, "tile", { corners = { TOPLEFT = true, TOPRIGHT = true } }); pn.band:SetHeight(28); pn.band:SetPoint("TOPLEFT", 0, 0); pn.band:SetPoint("TOPRIGHT", 0, 0)   -- a tinted strip behind the panel's title
      pn.edge = RT(pn, "BACKGROUND", -1, "tile", { plus = 1 }); pn.edge:SetPoint("TOPLEFT", -1, 1); pn.edge:SetPoint("BOTTOMRIGHT", 1, -1)   -- thin outline (flat card, like Home)
      pn.stripe = pn:CreateTexture(nil, "ARTWORK"); pn.stripe:SetWidth(1); pn.stripe:SetPoint("TOPLEFT", 0, 0); pn.stripe:SetPoint("BOTTOMLEFT", 0, 0)
      pn.chip = RT(pn, "ARTWORK", nil, "chip"); pn.chip:SetSize(20, 20); pn.chip:SetPoint("TOPLEFT", 8, -4)
      pn.ico = pn:CreateTexture(nil, "OVERLAY"); pn.ico:SetSize(14, 14); pn.ico:SetPoint("CENTER", pn.chip); pn.ico:SetTexCoord(.08, .92, .08, .92)
      pn.t = pn:CreateFontString(nil, "OVERLAY", "GameFontNormal"); pn.t:SetPoint("LEFT", pn.chip, "RIGHT", 7, 0)
      pn.ln = pn:CreateTexture(nil, "ARTWORK"); pn.ln:SetHeight(2); pn.ln:SetPoint("TOPLEFT", 0, -28); pn.ln:SetPoint("TOPRIGHT", 0, -28)
      pn.on = ns.Window.Button(pn, "", nil, 46, 20); pn.on:SetPoint("TOPRIGHT", -8, -8)
      pn.open = ns.Window.Button(pn, "Page", nil, 42, 18); pn.open:SetPoint("RIGHT", pn.on, "LEFT", -4, 0)
      pn.fold = ns.Window.Button(pn, "-", nil, 20, 18); pn.fold:SetPoint("RIGHT", pn.open, "LEFT", -4, 0)
      pn.body = CreateFrame("Frame", nil, pn); pn.body:SetPoint("TOPLEFT", 8, -32)
      f.spn[key] = pn; S.Round(pn)
    end
    local ar = areaOf(d.area); if ar.key ~= d.area then ar = AREAS[1] end
    local r, g, bl = chip(ar)
    local pr, pg, pb = ns.Theme.C("panel"); pn.bg:SetColorTexture(pr, pg, pb, 0); pn.band:SetColorTexture(0, 0, 0, 0); pn.edge:SetColorTexture(0, 0, 0, 0)      -- flat: no tile behind a feature
    pn.stripe:SetColorTexture(0, 0, 0, 0); pn.chip:SetColorTexture(tint(ar, .45)); if d.icon then setIconTex(pn.ico, d.icon, nil, r + (1 - r) * .25, g + (1 - g) * .25, bl + (1 - bl) * .25); pn.ico:Show() else pn.ico:Hide() end
    pn.t:SetTextColor(r, g, bl); pn.t:SetText((TAGS[key] and TAGS[key][1]) or d.label or key); pn.t:SetWidth(pw - 112); pn.t:SetJustifyH("LEFT"); pn.t:SetWordWrap(false); if ns.FitText then ns.FitText(pn.t, pw - 116) end; pn.ln:SetHeight(3); pn.ln:SetColorTexture(tint(ar, .6))
    local M, enabled = ns.Modules, ns.Modules.Enabled(key)
    pn.on:Hide()   -- the On/Off is a small switch now (like the feature page), not a button
    local sw = swBtn(pn, "sw", "", enabled, enabled and "On. Click to switch this feature off." or "Off. Click to switch this feature on.", function() M.SetEnabled(key, not M.Enabled(key)); S.Layout() end)
    sw:SetWidth(34); sw:SetHeight(18); sw:ClearAllPoints(); sw:SetPoint("TOPRIGHT", -6, -5); sw.bg:SetColorTexture(0, 0, 0, 0)
    pn.open:ClearAllPoints(); pn.open:SetPoint("RIGHT", sw, "LEFT", -4, 0)
    pn.open:SetScript("OnClick", function() S.OpenModule(key) end)
    -- fold: a long section starts with its first two features open and the rest folded; your choice is remembered
    local ex = cfg().pexp or {}; cfg().pexp = ex
    local open = ex[key]; if open == nil then open = (not many) or idx <= 2 end
    pn.fold:SetLabel(open and "-" or "+"); pn.fold:SetScript("OnClick", function() ex[key] = not open; S.Layout() end)
    pn.fold:SetScript("OnEnter", function(b) if GameTooltip then S.TipAt(b); GameTooltip:SetText(open and "Fold" or "Open"); GameTooltip:AddLine("Fold or open this feature's settings.", 1, 1, 1, true); GameTooltip:Show() end end)
    pn.fold:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    pn:ClearAllPoints(); pn:SetPoint("TOPLEFT", f.sbody, "TOPLEFT", x, y); pn:SetWidth(pw); pn.body:SetWidth(pw - 16)
    -- Detect: when another addon already does this and is loaded, Mentor stays out of the way
    local top = 0
    if not pn.det then
      pn.det = ns.Window.Button(pn, "", nil, 100, 20); pn.det:SetPoint("TOPLEFT", 8, -32); pn.det.flat = true
      pn.dA = ns.Window.Button(pn, "Auto", nil, 46, 20); pn.dB = ns.Window.Button(pn, "Off", nil, 40, 20)      -- Detect as a segmented choice: Auto (stand aside when another addon does it) or Off
      pn.dB:SetPoint("TOPRIGHT", -8, -32); pn.dA:SetPoint("RIGHT", pn.dB, "LEFT", -2, 0)
      pn.det:SetScript("OnEnter", function(b) if GameTooltip and b.names then S.TipAt(b); GameTooltip:SetText("Detect other addons"); GameTooltip:AddLine("When another addon already does this and is loaded, Mentor stays out of the way so nothing is shown twice.", 1, 1, 1, true); GameTooltip:AddLine("Looks for: " .. b.names, .7, .8, 1, true); GameTooltip:Show() end end)
      pn.det:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    end
    if d.detect and open then
      local dOn = M.DetectOn(key); pn.det.names = table.concat(d.detect, ", ")
      pn.det:SetWidth(pw - 16 - 96)
      local lbl = "Detect"      -- one word; the tooltip lists the addons it looks for
      pn.det:SetLabel(lbl)
      pn.dA:SetSelected(dOn); pn.dB:SetSelected(not dOn)
      pn.dA:SetScript("OnClick", function() M.SetDetect(key, true); S.Layout() end); pn.dB:SetScript("OnClick", function() M.SetDetect(key, false); S.Layout() end)
      pn.det:Show(); pn.dA:Show(); pn.dB:Show(); top = 24
    else pn.det:Hide(); pn.dA:Hide(); pn.dB:Hide() end
    pn.body:ClearAllPoints(); pn.body:SetPoint("TOPLEFT", 8, -32 - top)
    local used = 0
    if d.status == "on" and open then
      M.Load(key); pn.body:Show()
      if ns.SettingsUI then local full = pw >= 520; used = tonumber(ns.SettingsUI.Draw(pn.body, key, pw - 16, S.Layout, full or nil, full or nil)) or 0 end      -- a page that has the whole width shows every group side by side
    else pn.body:Hide() end
    if open and pn.body:IsShown() then local rr = reach(pn.body, 3); if rr > used then used = rr end end
    pn.body:SetHeight(math.max(1, used)); local ph = open and (32 + top + used + 8) or 28; pn:SetHeight(ph); pn:Show()
    return ph
  end
  local sec; for _, x in ipairs(SECS) do if x[1] == cur then sec = x end end
  local cols = (w >= 520 and not (sec and sec[3] and #sec[3] == 1)) and 2 or 1      -- a section with one feature (Nameplates, Combat text) gets the whole width
  local pw = math.floor((w - 4 - (cols - 1) * 18) / cols)
  local y = 0
  if cur == "general" then
    -- the basics, set right here (5.0.699)
    y = header(AREAS[1], "Basics", y); local bf = f.basic; if not bf then bf = CreateFrame("Frame", nil, f.sbody); f.basic = bf; bf.v = ns.View.New(bf, w - 4) end
    bf:ClearAllPoints(); bf:SetPoint("TOPLEFT", 0, y); bf:SetWidth(w - 4); bf:Show(); local v = bf.v:Begin(w - 4); local lk = AzerothMentor5DB.look or {}
    local function shellSet(k) return function(x) cfg()[k] = x / 100; if S.win and S.win.Apply then S.win:Apply() end; S.Layout() end end
    v:Slider("Text size", tonumber(lk.tsize) or 100, 70, 150, 5, function(x) AzerothMentor5DB.look = AzerothMentor5DB.look or {}; AzerothMentor5DB.look.tsize = x ~= 100 and x or nil; ns.Theme.Refresh(); S.Layout() end, "The size of Mentor's text, in percent."); v:OnReset((tonumber(lk.tsize) or 100) ~= 100 and function() AzerothMentor5DB.look.tsize = nil; ns.Theme.Refresh(); S.Layout() end or nil)
    v:Slider("Window size", math.floor((cfg().scale or 1) * 100 + .5), 50, 200, 5, shellSet("scale"), "How big this window is, in percent."); v:OnReset((cfg().scale or 1) ~= 1 and function() shellSet("scale")(100) end or nil)
    v:Slider("Opacity", math.floor((cfg().alpha or 1) * 100 + .5), 30, 100, 5, shellSet("alpha"), "How solid this window is, in percent."); v:OnReset((cfg().alpha or 1) ~= 1 and function() shellSet("alpha")(100) end or nil)
    do local T, D = ns.Theme, ns.Window.cfg("dock"); local th = {}; for _, t in ipairs(T.themes) do th[#th + 1] = { t.key, t.label } end
      v:Dropdown("Theme", T.ThemeKey(), th, function(x) T.SetTheme(x); S.Layout() end, "The colours of every Mentor window.")
      v:Slider("Dock size", math.floor((tonumber(D.scale) or 1) * 100 + .5), 50, 200, 5, function(x) D.scale = x / 100; if ns.Dock and ns.Dock.Layout then ns.Dock.Layout() end end, "How big the dock is, in percent."); v:OnReset((tonumber(D.scale) or 1) ~= 1 and function() D.scale = nil; ns.Dock.Layout(); S.Layout() end or nil)
      v:Check("Dock", not D.hidden, function(x) D.hidden = (not x) or nil; ns.Dock.Layout(); S.Layout() end, "Shows the dock.")
    end
    v:Check("Compact spacing", cfg().compact and true or false, function(x) cfg().compact = x or nil; S.Layout() end, "Rows sit closer together on every page.")
    v:Choice("Messages", ns.Settings.Get("toasts", "mentor") or "card", { { "card", "Card" }, { "chat", "Chat" }, { "off", "Off" } }, function(x) ns.Settings.Set("toasts", "mentor", x); S.Layout() end, "Where Mentor's own short lines go, like 'You are missing materials': on the message card, in chat, or nowhere.")
    v:Check("Minimap list", ns.Settings.Get("gamemenu", "btn") ~= false, function(x) ns.Modules.Load("gamemenu"); ns.Settings.Set("gamemenu", "btn", x); S.Layout() end, "Mentor in the Esc menu and in the addon list at the minimap.")
    local bh = tonumber(v:End()) or 100; bf:SetHeight(bh); y = y - bh - 10
    y = header(AREAS[1], "General", y); y = rowsGrid({ rows[1], rows[2], rows[3], rows[4] }, y)
    y = header(AREAS[1], "Looks and dock", y)
    y = rowsGrid({
      { "Dock options", "Open", function() local dk = _G.AM5Dock; if dk and ns.Window.Options then ns.Window.Options(dk) end end } }, y)
  elseif cur == "cards" then
    y = header(AREAS[1], "Cards", y)
    f.crd = f.crd or {}
    local K = ns.Dock
    local list = {}; for _, ck in ipairs(K.Cards()) do if ck ~= "labsession" or ns.DevMode() then list[#list + 1] = ck end end      -- the Rotation lab's card only in Dev mode
    if #list == 0 then
      nr = nr + 1; local r = row(nr, "No cards yet. Cards appear when a feature has something to show.", "", function() end, 0, y, w - 4); y = y - 30
    end
    local cw = (cols == 2) and (pw) or (w - 4)
    local colY = {}; for c = 1, cols do colY[c] = y end
    for i, key in ipairs(list) do
      local title, icon, win = K.Info(key)
      local rw = f.crd[key]
      if not rw then
        rw = CreateFrame("Frame", nil, f.sbody); rw:SetHeight(68)
        rw.bg = RT(rw, "BACKGROUND", nil, "field"); rw.bg:SetAllPoints()
        rw.ico = rw:CreateTexture(nil, "ARTWORK"); rw.ico:SetSize(18, 18); rw.ico:SetPoint("TOPLEFT", 8, -6); rw.ico:SetTexCoord(.08, .92, .08, .92)
        rw.t = rw:CreateFontString(nil, "OVERLAY", "GameFontNormal"); rw.t:SetPoint("LEFT", rw.ico, "RIGHT", 6, 0); rw.t:SetJustifyH("LEFT"); rw.t:SetWordWrap(false)
        rw.snz = ns.Window.Button(rw, "", nil, 60, 18); rw.snz:SetPoint("TOPLEFT", 8, -28)
        rw.on = ns.Window.Button(rw, "", nil, 44, 18); rw.on:SetPoint("LEFT", rw.snz, "RIGHT", 4, 0)
        rw.sm = ns.Window.Button(rw, "-", nil, 20, 18); rw.sm:SetPoint("BOTTOMLEFT", 8, 6)
        rw.sv = rw:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); rw.sv:SetWidth(76); rw.sv:SetJustifyH("CENTER"); rw.sv:SetWordWrap(false)
        rw.sp = ns.Window.Button(rw, "+", nil, 20, 18)
        rw.om = ns.Window.Button(rw, "-", nil, 20, 18)
        rw.ov = rw:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); rw.ov:SetWidth(86); rw.ov:SetJustifyH("CENTER"); rw.ov:SetWordWrap(false)
        rw.op = ns.Window.Button(rw, "+", nil, 20, 18)
        rw.sv:SetPoint("LEFT", rw.sm, "RIGHT", 2, 0); rw.sp:SetPoint("LEFT", rw.sv, "RIGHT", 2, 0)
        rw.om:SetPoint("LEFT", rw.sp, "RIGHT", 10, 0); rw.ov:SetPoint("LEFT", rw.om, "RIGHT", 2, 0); rw.op:SetPoint("LEFT", rw.ov, "RIGHT", 2, 0)
        f.crd[key] = rw
      end
      local cc = ns.Window.cfg("card_" .. key)
      local off = K.IsOff(key)
      local pr, pg, pb = ns.Theme.C("panel"); rw.bg:SetColorTexture(pr, pg, pb, 1)
      if icon then setIconTex(rw.ico, icon); rw.ico:Show() else rw.ico:Hide() end
      rw.t:SetText(title); rw.t:SetWidth(cw - 44)
      rw.on:SetLabel(off and "Off" or "On"); rw.on:SetColor(not off and { .16, .38, .2 } or nil)
      rw.on:SetScript("OnClick", function() K.SetOff(key, not K.IsOff(key)); S.Layout() end)
      local snz = K.IsSnoozed(key)
      rw.snz:SetLabel(snz and "Wake" or "Snooze")
      rw.snz:SetScript("OnClick", function() if K.IsSnoozed(key) then K.Unsnooze(key); if K.Reopen then K.Reopen(key) end else K.Snooze(key) end S.Layout() end)
      rw.sv:SetText(("Size %d%%"):format(math.floor((cc.scale or 1) * 100 + .5)))
      rw.ov:SetText(("Opacity %d%%"):format(math.floor((cc.alpha or 1) * 100 + .5)))
      local function step(k, d, lo, hi) return function() local v = math.floor(((cc[k] or 1) + d) * 100 + .5) / 100; cc[k] = math.max(lo, math.min(hi, v)); local _, _, wn = K.Info(key); if wn and wn.Apply then wn:Apply() end; S.Layout() end end
      rw.sm:SetScript("OnClick", step("scale", -.1, .6, 1.6)); rw.sp:SetScript("OnClick", step("scale", .1, .6, 1.6))
      rw.om:SetScript("OnClick", step("alpha", -.1, .3, 1)); rw.op:SetScript("OnClick", step("alpha", .1, .3, 1))
      local tipf = function(b) if GameTooltip then S.TipAt(b); GameTooltip:SetText(title); GameTooltip:AddLine("On/Off shows or hides this card. Snooze hides it for the snooze time (right-click the card does the same). Size and opacity change the card at once.", 1, 1, 1, true); GameTooltip:Show() end end
      for _, b in ipairs({ rw.on, rw.snz, rw.sm, rw.sp, rw.om, rw.op }) do b:SetScript("OnEnter", tipf); b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end) end
      local c = 1; for k = 2, cols do if colY[k] > colY[c] then c = k end end      -- y runs downward (negative): the next card goes in the column that is higher up
      rw:SetWidth(cw); rw:ClearAllPoints(); rw:SetPoint("TOPLEFT", f.sbody, "TOPLEFT", (c - 1) * (pw + 8), colY[c]); rw:Show()
      colY[c] = colY[c] - 74
    end
    for key, rw in pairs(f.crd) do local keep = false; for _, k2 in ipairs(list) do if k2 == key then keep = true end end if not keep then rw:Hide() end end
    y = math.huge; for c = 1, cols do y = math.min(y, colY[c]) end
    y = y - 4
  elseif cur == "more" then
    local byArea, order = {}, {}
    -- the same features in the same groups as the Features page, so both count the same (5.0.699)
    for _, ar in ipairs(FEATAREAS) do for _, key in ipairs(modulesOf(ar)) do if ns.Modules.Status(key) ~= "notrelevant" then
      if not byArea[ar] then byArea[ar] = {}; order[#order + 1] = ar end
      local d = ns.Modules.Get(key); byArea[ar][#byArea[ar] + 1] = { d.label or key, "Open", function() S.OpenModule(key) end, d.icon }
    end end end
    local rank = {}; for i, x in ipairs(AREAS) do rank[x.key] = i end
    table.sort(order, function(x, z) return (rank[x] or 99) < (rank[z] or 99) or ((rank[x] or 99) == (rank[z] or 99) and x < z) end)
    for _, ar in ipairs(order) do
      local am = areaOf(ar); if am.key ~= ar then am = { key = ar, label = NAMES[ar] or ar, c = AREAS[1].c, ic = AREAS[1].ic } end
      local fc = cfg().fcol or {}; cfg().fcol = fc
      y = header(am, NAMES[ar] or am.label, y)
      local hd = f.shd[nh]
      if hd then
        hd:EnableMouse(true); hd.t:SetText((fc["s" .. ar] and "+  " or "-  ") .. (NAMES[ar] or am.label) .. "   " .. #byArea[ar])
        hd:SetScript("OnMouseUp", function() fc["s" .. ar] = (not fc["s" .. ar]) or nil; S.Layout() end)
        hd:SetScript("OnEnter", function(s2) if GameTooltip then S.TipAt(s2); GameTooltip:SetText("Collapse"); GameTooltip:AddLine("Click to fold or unfold this group.", .8, .8, .8, true); GameTooltip:Show() end end)
        hd:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
      end
      if not fc["s" .. ar] then y = rowsGrid(byArea[ar], y) end
    end
  elseif sec and sec[3] then
    local colY = {}; for c = 1, cols do colY[c] = 0 end
    local many, pi = #sec[3] > 3, 0
    for _, key in ipairs(sec[3]) do
      local d = ns.Modules.Get(key)
      if d then
        pi = pi + 1
        local c = 1; for k = 2, cols do if colY[k] < colY[c] then c = k end end
        f.spy = f.spy or {}; f.spy[key] = colY[c]
        local h = panel(key, (c - 1) * (pw + 18), -colY[c], pw, pi, many)
        colY[c] = colY[c] + h + 8
      end
    end
    y = 0; for c = 1, cols do y = math.min(y, -colY[c]) end
  end
  for i = nr + 1, #f.srows do f.srows[i]:Hide() end
  f.sbody:SetHeight(math.max(40, -y + 12))
  do   -- a change on the same section keeps the scroll position (it used to jump back to the top after every click)
    local prev = (f.sPrevCur == cur) and (tonumber(f.ssc:GetVerticalScroll()) or 0) or 0; f.sPrevCur = cur
    local mx = math.max(0, (tonumber(f.sbody:GetHeight()) or 0) - (tonumber(f.ssc:GetHeight()) or 0))
    f.ssc:SetVerticalScroll(math.min(mx, prev)); scrollBar(f.ssc, f.sbody)
  end
  if f.jump then   -- a click in the Features list: scroll to that feature's panel
    local k = f.jump; f.jump = nil
    local py = f.spy and f.spy[k]
    if py then local mx = math.max(0, (tonumber(f.sbody:GetHeight()) or 0) - (tonumber(f.ssc:GetHeight()) or 0)); f.ssc:SetVerticalScroll(math.min(mx, math.max(0, py))); scrollBar(f.ssc, f.sbody) end
  end
end

-- Dev tools tab: every testing tool in one place. Dev mode switch first; the debug tools only show while it is on.
-- a side tile: icon left, name and one line, a click action (the Pinned and Dev tools pages)
local function sideTile(f, i, a, x, y, tw, th, name, sub, ico, badge, tip, fn)
  local t = f.tiles[i]; if not t then t = newTile(f.page); f.tiles[i] = t end
  t:Show(); t:SetSize(tw, th); t:ClearAllPoints(); t:SetPoint("TOPLEFT", x, y)
  paintTile(t, a, name, sub, false, false, badge, true, ico, true)
  homeStyle(t, a, .045)      -- flat quiet card like the mock-up: faint area tint, hairline outline, no coloured edge bar
  t.tipTitle, t.tip = name, tip or sub
  t:SetScript("OnClick", popT("tile:" .. tostring(name), fn))
end
-- Pin anything: besides features, a Dock card ("card:key"), a Dev tool ("tool:Label") or a Home tile ("go:page" / "mod:key") can be pinned (Shift-click a tile, or Pin in a card's ... options)
function S.TogglePin(id) local x = cfg().xpins or {}; cfg().xpins = x; x[id] = (not x[id]) or nil; S.Layout() end
local function pinInfo(id)   -- name, sub, icon, area, action for a pinned card / tool / Home tile (nil when it is gone)
  local kind, k = id:match("^(%a+):(.+)$")
  if kind == "card" then local t, ic = ns.Dock.Info(k); if t then return t, "Dock card", ic, areaOf("learn"), function() ns.Dock.Reopen(k) end end
  elseif kind == "tool" and ns.DebugMode() then for _, it in ipairs(S.DevItems()) do if it[1] == k then return k, "Dev tool", nil, areaOf("tools"), it[3] end end
  elseif kind == "go" then local ar = areaOf(k); if ar then return ar.label, "Page", nil, ar, function() S.Go(k) end end
  elseif kind == "mod" then local d = ns.Modules.Get(k); if d then return d.label or k, "Feature", d.icon, areaOf(d.area), function() S.OpenModule(k) end end end
end
local function pagePinned(f, a, w, icons)
  local pins = cfg().pins or {}
  local list = {}
  for _, key in ipairs(ns.Modules.list) do if pins[key] and ns.Modules.Get(key) and ns.Modules.Status(key) ~= "notrelevant" then list[#list + 1] = key end end
  local xl = {}; for id in pairs(cfg().xpins or {}) do local nm, sb, ic, ar, fn = pinInfo(id); if nm then xl[#xl + 1] = { id, nm, sb, ic, ar, fn } end end
  table.sort(xl, function(x, y) return x[2] < y[2] end)
  local total = #list + #xl
  head(f, a, w, "Pinned", total > 0 and (total .. (total == 1 and " pinned item" or " pinned items")) or "Your shortcuts")
  local cols = (w >= 400) and 2 or 1
  local tw = math.floor((w - (cols - 1) * 8) / cols)
  -- the hint banner of the mock-up: how things get here
  local pb = f.pinBanner
  if not pb then
    pb = CreateFrame("Frame", nil, f.page); pb.bg = RT(pb, "BACKGROUND", nil, "tile"); pb.bg:SetAllPoints()
    pb.chip = RT(pb, "ARTWORK", nil, "chip"); pb.chip:SetSize(22, 22); pb.chip:SetPoint("LEFT", 8, 0)
    pb.ico = pb:CreateTexture(nil, "OVERLAY"); pb.ico:SetSize(16, 16); pb.ico:SetPoint("CENTER", pb.chip)
    pb.t = pb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); pb.t:SetPoint("LEFT", pb.chip, "RIGHT", 10, 0); pb.t:SetJustifyH("LEFT")
    pb.t:SetText("Pin a feature on its page, a card in its options, or Shift-click a Home tile" .. (ns.DebugMode() and " or Dev tool" or "") .. ".")
    f.pinBanner = pb
  end
  pb:ClearAllPoints(); pb:SetPoint("TOPLEFT", f.page, "TOPLEFT", 0, -46); pb:SetSize(w, 34); pb:Show()
  pb.bg:SetColorTexture(tint(a, .12)); pb.chip:SetColorTexture(tint(a, .45)); setIco(pb.ico, a); pb.t:SetWidth(w - 56); pb.t:SetTextColor(ns.Theme.C("text"))
  for i, key in ipairs(list) do
    local d = ns.Modules.Get(key); local ar = areaOf(d.area); local st = ns.Modules.Status(key)
    sideTile(f, i, ar, ((i - 1) % cols) * (tw + 8), -88 - math.floor((i - 1) / cols) * 62, tw, 54, d.label, ns.Modules.StatusText(key), d.icon, (st == "on" and not ns.Modules.Enabled(key)) and "Off" or nil, "Open " .. (d.label or key) .. ". Unpin it on its own page.", function() S.OpenModule(key) end)
  end
  for j, e in ipairs(xl) do
    local i = #list + j
    sideTile(f, i, e[5] or a, ((i - 1) % cols) * (tw + 8), -88 - math.floor((i - 1) / cols) * 62, tw, 54, e[2], e[3], e[4], nil, "Open " .. e[2] .. ". Shift-click unpins it.", function() if _G.IsShiftKeyDown and IsShiftKeyDown() then S.TogglePin(e[1]) else e[6]() end end)
  end
  for i = total + 1, #f.tiles do f.tiles[i]:Hide() end
  if total == 0 then
    f.note:ClearAllPoints(); f.note:SetPoint("TOPLEFT", 0, -92); f.note:SetWidth(w); f.note:SetText("Nothing pinned yet. Pin something and it gets a tile here."); f.note:Show()
  end
end

function S.DevItems()   -- the Dev tools tiles, also used by the Pinned page
  local on = ns.FeatureOn("debug")
  local items = {
    { ns.DebugMode() and "Debug mode: ON" or "Debug mode: off", "The tester tools: reports, test marks, debug windows. Dev mode (set defaults) is the author's: the Dev mode command.", function() if ns.DevMode() then return end ns.SetDebugMode(not ns.DebugMode()); S.Layout() end, ns.DebugMode() },
    { "Dev buttons: " .. (AzerothMentor5DB and AzerothMentor5DB.hideDevUI and "hidden" or "shown"), "Hides the Dev and Debug buttons that sit on each page and window (Set default, Open test marks, Set default in the ... popup, the did-it-work questions). Dev mode stays on and this menu stays.", function() ns.SetHideDevUI(not (AzerothMentor5DB and AzerothMentor5DB.hideDevUI)); S.Layout() end, not (AzerothMentor5DB and AzerothMentor5DB.hideDevUI) },
    { "Coming soon", "What is coming soon, what is finished, and what you marked Broken or Change it.", function() ns.Roadmap.Show() end },
    { "Report guide", "Pick a report: why, options and the steps to run it (reload, run, play, run).", function() ns.Guide.Show() end },
    { "Dev report", "Cost report: memory, load time, events.", function() ns.Dev.Show() end },
    { "Bug report", "Version, errors, dev report and test marks in one text.", function() ns.Dock.BugReport() end },
    { "Window shots", "Opens Mentor's windows one by one and takes a game screenshot of each, for Claude to check. About a minute; Esc stops it. Only Mentor's own windows, nothing in the game world.", function() ns.Load("tools"); ns.Shots.Start() end },
    { "Test windows", "Mark features Works / Broken / Do not need / Change it.", function() ns.TestWin.Show() end },
    { "Move windows", "Grid, snap, turn windows on or off (also the Move button on every window).", function() ns.Layout.Move(true) end },
    { "Windows", "Options and reset for every window and card: size, opacity, title bar, background, border, lock. Works even when a title bar is off.", function() ns.WinMgr.Show() end },
    { "Reset all", "Puts every setting and every window back to its default. What Mentor has learned from your play stays. Press twice within ten seconds.", function()
      if ns.resetArm and ns.resetArm > (_G.GetTime and _G.GetTime() or 0) then
        ns.resetArm = nil
        ns.Settings.LoadFor()
        for _, m in ipairs(ns.Settings.Modules()) do ns.Settings.Reset(m) end
        ns.WinMgr.ResetAll()
        if ns.Say then ns.Say("Everything is back to its defaults.") end
      else ns.resetArm = (_G.GetTime and _G.GetTime() or 0) + 10; if ns.Say then ns.Say("Press Reset all again within ten seconds to put every setting and window back to its default.") end end
    end },
    { "Default tour", "Every option of Mentor one at a time: see it, try it, and decide what new installs get. It remembers where you stopped.", function() ns.Defaults.Tour.Open() end },
    { "Defaults", "Set the default for any window, the look, the new-window spot; flag reset on update; copy for ShippedDefaults.lua.", function() ns.Defaults.Show() end },
  }
  if ns.DevMode() then
    items[#items + 1] = { "Look defaults", "Dev mode: change the colour of any page, the Hello card or any tile on its own. Set as default in Defaults > Look.", function() ns.Load("tools"); ns.LookDef.Show("colors") end }
    items[#items + 1] = { "Icon defaults", "Dev mode: change any icon on any page (line glyph and game icon). Set as default in Defaults > Look.", function() ns.Load("tools"); ns.LookDef.Show("icons") end }
  end
  if on then
    for _, t in ipairs(ns.Debug.list or {}) do if ns.Debug.Label(t) == "Copy EVERYTHING" then items[#items + 1] = { "Copy EVERYTHING", t.tip, t.fn } end end
    for _, g in ipairs(ns.Debug.groups) do items[#items + 1] = { g.label, g.tip, function() ns.Debug.Group(g.key) end } end
  else
    items[#items + 1] = { "More tools", "Turn Debug mode on to show the debug tool groups.", function() end }
  end
  return items
end
-- the Dev tools in a few combined tiles: a tile opens a page with a tile for each part (and Back)
local DGRP = { { g = 2, name = "Reports", tag = "Guide, Dev, Bug, Copy", icon = "INV_Misc_Note_01" }, { g = 3, name = "Tests", tag = "Windows, Modules, Items", icon = "INV_Misc_Spyglass_02" },
  { g = 4, name = "Windows", tag = "Move, Layout", icon = "INV_Misc_Map_01" }, { g = 5, name = "Defaults", tag = "Tour, Defaults, Looks, Icons", icon = "INV_Misc_Gear_01" }, { g = 6, name = "Logs", tag = "Speed, State, Lab", icon = "INV_Misc_Book_09" } }
local function pageDev(f, a, w, icons)
  local opened = ((S.devQuery or "") == "") and S.devGrp or nil
  local OG; if opened then for _, G in ipairs(DGRP) do if G.g == opened then OG = G end end end
  if f.gback then f.gback:Hide() end
  head(f, a, w, OG and OG.name or "Dev tools", OG and OG.tag or "Testing tools. Output opens in the copy window.")
  if OG then
    if not f.gback then f.gback = ns.Window.Button(f.page, "< Back", nil, 70, 20) end
    f.gback:ClearAllPoints(); f.gback:SetPoint("TOPRIGHT", f.page, "TOPRIGHT", 0, -4); f.gback:SetScript("OnClick", function() S.devGrp = nil; S.Layout() end); f.gback:Show()
  end
  local items = S.DevItems()
  local I = "Interface\\Icons\\"
  local ICO = { ["Coming soon"] = "INV_Misc_PocketWatch_01", ["Report guide"] = "INV_Misc_Book_09", ["Dev report"] = "INV_Misc_Note_05", ["Bug report"] = "INV_Misc_Note_01", ["Test windows"] = "INV_Misc_Spyglass_02", ["Move windows"] = "INV_Misc_Map_01", ["Defaults"] = "INV_Misc_Gear_01", ["Default tour"] = "INV_Misc_Spyglass_02", ["Dev buttons"] = "INV_Misc_Eye_01", ["More tools"] = "INV_Misc_Gear_02" }
  local sc = ns.Window.cfg("shell")
  local cols = tonumber(sc.devCols) or ((w >= 400) and 2 or 1); cols = math.max(1, math.min(4, cols))
  local th = math.max(26, math.min(54, tonumber(sc.devH) or 46))
  if not f.dbtns then
    f.dbtns = {}
    local function mk(i, fn, tip) local b = ns.Window.Button(f.page, "", fn, 96, 20); f.dbtns[i] = b; ns.Window.Tip(b, "Dev tools size", tip, "ANCHOR_TOP") end
    local function re() S.Layout() end
    mk(1, function() local c = ns.Window.cfg("shell"); local n = (tonumber(c.devCols) or 2) + 1; if n > 4 then n = 1 end c.devCols = n; re() end, "How many tiles per row. More columns make each tile narrower, so the page needs less height.")
    mk(2, function() local c = ns.Window.cfg("shell"); c.devH = math.max(26, (tonumber(c.devH) or 46) - 4); re() end, "Shorter tiles.")
    mk(3, function() local c = ns.Window.cfg("shell"); c.devH = math.min(54, (tonumber(c.devH) or 46) + 4); re() end, "Taller tiles.")
    f.dbtns[2]:SetWidth(70); f.dbtns[3]:SetWidth(70)
  end
  local b1, b2, b3 = f.dbtns[1], f.dbtns[2], f.dbtns[3]
  b1:SetLabel("Columns: " .. cols); b2:SetLabel("Height -"); b3:SetLabel("Height +")
  b1:ClearAllPoints(); b1:SetPoint("TOPLEFT", 0, -44); b2:ClearAllPoints(); b2:SetPoint("LEFT", b1, "RIGHT", 6, 0); b3:ClearAllPoints(); b3:SetPoint("LEFT", b2, "RIGHT", 6, 0)
  for i = 1, 3 do f.dbtns[i]:Show() end
  if not f.dbtns[4] then      -- search (Dev and Debug menus only): filters the tiles and finds single debug tools in every group
    local e = CreateFrame("EditBox", nil, f.page); e:SetAutoFocus(false); e:SetFontObject("GameFontHighlightSmall"); e:SetTextInsets(6, 6, 0, 0); e:SetSize(150, 20); e:SetMaxLetters(40)
    e.bg = e:CreateTexture(nil, "BACKGROUND"); e.bg:SetAllPoints(); ns.Theme.Fill(e.bg, "inset")
    e.hint = e:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); e.hint:SetPoint("LEFT", 8, 0); e.hint:SetText("Search dev tools"); ns.Theme.Text(e.hint, "dim")
    e:SetScript("OnEscapePressed", function(x) x:SetText(""); x:ClearFocus() end)
    e:SetScript("OnTextChanged", function(x) x.hint:SetShown((x:GetText() or "") == ""); S.devQuery = (x:GetText() or ""):lower(); S.Layout() end)
    f.dbtns[4] = e; ns.Window.Tip(e, "Search", "Type part of a tool name or what it does. Finds the group tiles and every single debug tool inside the groups.", "ANCHOR_TOP")
  end
  f.dbtns[4]:ClearAllPoints(); f.dbtns[4]:SetPoint("LEFT", b3, "RIGHT", 8, 0); f.dbtns[4]:Show()
  local q = S.devQuery or ""
  if q ~= "" then
    local keep, have = {}, {}
    for _, it in ipairs(items) do have[it[1]:gsub("^Debug mode:.*", "Debug mode")] = true; if (it[1] .. " " .. (it[2] or "")):lower():find(q, 1, true) then keep[#keep + 1] = it end end
    if ns.FeatureOn("debug") and ns.Debug and ns.Debug.list then
      for _, t in ipairs(ns.Debug.list) do local lab = ns.Debug.Label(t); if not have[lab] and (lab .. " " .. (t.tip or "")):lower():find(q, 1, true) then keep[#keep + 1] = { lab, t.tip, function() t.fn() end } end end
    end
    items = keep
  end
  local tw = math.floor((w - (cols - 1) * 8) / cols)
  -- the tools in groups, each group in its own colour and icon, starting on a new row: switches, reports, tests, windows, defaults, logs and state
  local DG = { ["Debug mode"] = 1, ["Dev buttons"] = 1, ["Report guide"] = 2, ["Dev report"] = 2, ["Bug report"] = 2, ["Copy EVERYTHING"] = 2, ["Test windows"] = 3, ["Coming soon"] = 3, ["Module checks"] = 3, ["Item checks"] = 3, ["Module tools (soon)"] = 3,
    ["Move windows"] = 4, ["Windows and layout"] = 4, ["Default tour"] = 5, ["Defaults"] = 5, ["Look defaults"] = 5, ["Icon defaults"] = 5 }
  local DGA = { "settings", "learn", "combat", "world", "tools", "me" }
  local DGI = { "INV_Misc_Wrench_01", "INV_Misc_Note_01", "INV_Misc_Spyglass_02", "INV_Misc_Map_01", "INV_Misc_Gear_01", "INV_Misc_Book_09" }
  local function labOf(it) return (it[1]:gsub("^Debug mode:.*", "Debug mode"):gsub("^Dev buttons:.*", "Dev buttons")) end
  local ordered = {}
  for k, it in ipairs(items) do ordered[#ordered + 1] = { it = it, g = DG[labOf(it)] or 6, k = k } end
  table.sort(ordered, function(x, y) if x.g ~= y.g then return x.g < y.g end return x.k < y.k end)
  local entries = {}
  if q ~= "" then for _, o in ipairs(ordered) do entries[#entries + 1] = { o = o } end
  elseif OG then for _, o in ipairs(ordered) do if o.g == OG.g then entries[#entries + 1] = { o = o } end end
  else
    for _, o in ipairs(ordered) do if o.g == 1 then entries[#entries + 1] = { o = o } end end
    for _, G in ipairs(DGRP) do local n = 0; for _, o in ipairs(ordered) do if o.g == G.g then n = n + 1 end end if n > 0 then entries[#entries + 1] = { grp = G } end end
  end
  local pos, lastG = 0, nil
  for i, e in ipairs(entries) do
   if e.grp then
    local G = e.grp
    sideTile(f, i, areaOf(DGA[G.g] or "me"), (pos % cols) * (tw + 8), -72 - math.floor(pos / cols) * (th + 8), tw, th, G.name, G.tag, I .. G.icon, nil, G.name .. ": " .. G.tag .. ". Click to open.", function() S.devGrp = G.g; S.Layout() end)
    pos = pos + 1
   else
    local o = e.o
    local it = o.it
    local lab = labOf(it)
    if q ~= "" and lastG and o.g ~= lastG and pos % cols ~= 0 then pos = pos + (cols - pos % cols) end
    lastG = o.g
    local ga = areaOf(DGA[o.g] or "me")
    sideTile(f, i, ga, (pos % cols) * (tw + 8), -72 - math.floor(pos / cols) * (th + 8), tw, th, lab, it[4] and "On" or nil, I .. (ICO[lab] or (lab == "Debug mode" and "INV_Misc_Wrench_01") or DGI[o.g] or "INV_Misc_Gear_02"), nil, it[2] .. " Shift-click: pin it to Pinned.", function() if _G.IsShiftKeyDown and IsShiftKeyDown() then S.TogglePin("tool:" .. it[1]) else it[3]() end end)
    pos = pos + 1
   end
  end
  for i = #entries + 1, #f.tiles do f.tiles[i]:Hide() end
end

-- history for Mouse 4 / 5: every distinct place the window shows (page, feature, group, character) is remembered; Back and Forward walk it
local hist, hpos = {}, 0
local function hkey() local c = cfg(); return table.concat({ tostring(c.page), tostring(c.mod), tostring(c.grp), tostring(ns.AltsView and ns.AltsView.sel) }, "|"), { page = c.page, mod = c.mod, grp = c.grp, sel = ns.AltsView and ns.AltsView.sel } end
local function hpush()
  local k, st = hkey(); st.k = k
  if hist[hpos] and hist[hpos].k == k then return end
  for i = #hist, hpos + 1, -1 do hist[i] = nil end   -- going somewhere new drops the Forward part
  hist[#hist + 1] = st; if #hist > 30 then table.remove(hist, 1) end
  hpos = #hist
end
function S.NavStep(d)
  local t = hist[hpos + d]; if not t or not S.win then return end
  hpos = hpos + d
  local c = cfg(); c.page = t.page; c.mod = t.mod; c.grp = t.grp
  if ns.AltsView then ns.AltsView.sel = t.sel end
  S.Layout()
end
function S.Layout()
  local f = S.win; if not f then return end
  hpush()
  if f.gback then f.gback:Hide() end      -- the Back button of a combined tile's page; the page that needs it shows it again
  if f.cinfo then f.cinfo:Hide() end      -- the Character card belongs to the Me page only
  if f.cdoll then f.cdoll:Hide() end      -- and so does the paperdoll
  local c = cfg()
  local icons = ns.Window.cfg("shell").icons and true or false
  local page = c.page or "home"
  if page == "dev" and not ns.DebugMode() then page = "home"; c.page = "home" end      -- Dev tools exists only while Dev mode is on
  local P = prism()
  local navW = icons and 40 or 132
  -- 5.0.692: two sizes, Compact (the default) and Large (the + in the title bar), and every page uses the same one: the window no longer changes size or place from page to page. What does not fit scrolls.
  local wantW, wantH = S.Size()
  f.baseH = wantH
  local widthChanged, hGrown = f.fullW ~= wantW, nil
  local side = (tonumber(f:GetWidth()) or 0) - (tonumber(f.body:GetWidth()) or 0)      -- the frame's own edge around the body, measured before the size changes
  if f.fullH ~= wantH or widthChanged then
    S.PinCorner(f)
    f.fullW, f.fullH = wantW, wantH; f:SetWidth(wantW); f:SetHeight(wantH + (ns.Window.HeadH() - 26) + (tonumber(ns.Window.cfg("shell").extraH) or 0)); hGrown = tonumber(f:GetHeight()) or wantH
  end
  local bw, bh = f.body:GetWidth(), f.body:GetHeight()
  local insW, insH = P and 0 or 16, P and ns.Window.HeadH() or 40      -- Prism: the body runs edge to edge under the 34 px title bar (3A)
  if widthChanged then bw = wantW - ((side > 0 and side < 40) and side or insW) end
  if hGrown then bh = hGrown - insH end
  if type(bw) ~= "number" or bw < 50 then bw, bh = f.fullW - insW, f.fullH - insH end
  if type(bh) ~= "number" or bh < 50 then bh = f.fullH - insH end
  f.nav:SetWidth(navW)
  -- title bar (beta457): Move as wide as its label, the search field takes what is left between the title and the buttons (never under either)
  if f.move and ns.Window.FitButton then ns.Window.FitButton(f.move, 40, 18) end
  if f.PlaceFb then pcall(f.PlaceFb) end      -- the Dev mode note button comes and goes with Dev mode, and the search field keeps clear of it
  if f.shSearch then
    local fbOn = f.fb and f.fb:IsShown() and true or false
    if f.shSearch.am5fb ~= fbOn then f.shSearch.am5fb = fbOn; f.shSearch:ClearAllPoints(); f.shSearch:SetPoint("RIGHT", fbOn and f.fb or f.move or f.opt, "LEFT", -8, 0) end
    local fw = tonumber(f.fullW) or 560
    local tl = tonumber(f.title and f.title:GetStringWidth()) or 150
    local ml, fl = f.move and tonumber((f.move:GetLeft())), tonumber((f:GetLeft()))
    local rightUsed = (ml and fl and ml > fl) and (fw - (ml - fl)) or ((f.move and tonumber(f.move:GetWidth()) or 40) + 80)
    local avail = fw - (P and 10 or 8) - tl - 14 - rightUsed - 10 - (fbOn and 24 or 0)
    f.shSearch:SetWidth(math.max(80, math.min(220, math.floor(avail))))
    f.shSearch.hint:SetWordWrap(false); f.shSearch.hint:SetPoint("RIGHT", f.shSearch, "RIGHT", -6, 0)   -- a short field cuts its hint, never spills
  end
  for _, b in ipairs(f.stepBtns or {}) do b:Hide() end
  for i, a in ipairs(AREAS) do
    local b = f.navb[i]
    if not b then
      b = CreateFrame("Button", nil, f.nav)
      b.sel = RT(b, "BACKGROUND", nil, "nav"); b.sel:SetAllPoints()
      b.chip = RT(b, "ARTWORK", nil, "mini"); b.chip:SetSize(20, 20); b.chip:SetPoint("LEFT", 4, 0)
      b.glyph = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); b.glyph:SetPoint("CENTER", b.chip)
      b.ico = b:CreateTexture(nil, "OVERLAY"); b.ico:SetSize(14, 14); b.ico:SetPoint("CENTER", b.chip); b.ico:SetTexCoord(.08, .92, .08, .92)
      b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.label:SetPoint("LEFT", b.chip, "RIGHT", 7, 0); b.label.am5role = "nav"
      b.num = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); b.num:SetPoint("RIGHT", -8, 0)      -- the small count or dot on the right of a menu entry (mock-up)
      b:SetScript("OnEnter", function(s) if GameTooltip then S.TipAt(s); GameTooltip:SetText(s.name or ""); if s.numTip then GameTooltip:AddLine(s.numTip, 1, 1, 1, true) end GameTooltip:Show() end end)
      b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
      f.navb[i] = b
    end
    b.name = a.label; b:SetShown(a.key ~= "dev")
    if P then b:SetSize(navW - 12, icons and 30 or 28); b:ClearAllPoints(); b:SetPoint("TOPLEFT", 6, -6 - (i - 1) * (icons and 32 or 30))      -- 3A: 28 px rows, 2 px apart, 6 px in
    else b:SetSize(navW - 8, icons and 30 or 26); b:ClearAllPoints(); b:SetPoint("TOPLEFT", 4, -4 - (i - 1) * (icons and 34 or 28)) end
    local r, g, bl = chip(a)
    b.chip:SetColorTexture(0, 0, 0, 0); b.glyph:SetTextColor(r, g, bl); b.glyph:SetText(a.ic and "" or a.label:sub(1, 1)); if a.ic then setIco(b.ico, a); b.ico:Show() else b.ico:Hide() end
    if icons then b.chip:ClearAllPoints(); b.chip:SetPoint("CENTER") ; b.label:Hide() else b.chip:ClearAllPoints(); b.chip:SetPoint("LEFT", P and 5 or 4, 0); b.label:Show(); b.label:SetText(a.label) end
    if P then      -- 3A menu: every entry has its area chip; the open page is a 20 % tint of its own colour, its name in that colour, its chip solid with a dark icon
      local on = page == a.key
      if on then b.sel:SetColorTexture(tint(a, .2)); local ir, ig, ib = ns.Theme.C("inset"); b.sel:SetColorTexture(ir + (r - ir) * .2, ig + (g - ig) * .2, ib + (bl - ib) * .2, 1); b.chip:SetColorTexture(r, g, bl, 1); b.label:SetTextColor(r, g, bl)
        if a.ic and iconStyle() == "line" and not b.ico.isClass then b.ico:SetVertexColor(r * .11, g * .11, bl * .11) end; b.glyph:SetTextColor(r * .11, g * .11, bl * .11)
      else b.sel:SetColorTexture(0, 0, 0, 0); b.chip:SetColorTexture(tint(a, .45)); b.label:SetTextColor(ns.Theme.C("soft")) end
    elseif page == a.key then local ar, ag, ab = ns.Theme.AccentRGB()[1], ns.Theme.AccentRGB()[2], ns.Theme.AccentRGB()[3]; local ir, ig, ib = ns.Theme.C("inset"); b.sel:SetColorTexture(ir + (ar - ir) * .26, ig + (ag - ig) * .26, ib + (ab - ib) * .26, 1); b.label:SetTextColor(ns.Theme.C("text")) else b.sel:SetColorTexture(0, 0, 0, 0); b.label:SetTextColor(ns.Theme.C("text")) end
    b:SetScript("OnClick", function() S.Go(a.key) end)
    -- badges: Pinned = how many pins; Gear = a dot while the bags are nearly full
    local txt, tip
    if a.key == "pinned" then local n = 0; for k, v in pairs(cfg().pins or {}) do if v and ns.Modules.Get(k) and ns.Modules.Status(k) ~= "notrelevant" then n = n + 1 end end; if n > 0 then txt, tip = tostring(n), n .. " pinned" end
    elseif a.key == "gear" then local bu2, bt2 = ns.State.Bags(); if bt2 and bt2 > 0 and bt2 - bu2 <= 4 then txt, tip = "\226\128\162", ("Bags nearly full (%d of %d)"):format(bu2, bt2) end end
    if ns.News then      -- 5.0.606: a page with something added lately says New until you have opened it
      local nn, nl = ns.News.Area(a.key)
      if nn > 0 then txt = (txt and (txt .. " ") or "") .. "|TInterface\\Buttons\\WHITE8X8:6:6:0:0:8:8:0:8:0:8:102:230:115|t"; tip = (tip and (tip .. "\n") or "") .. "New here:\n" .. nl end
    end
    b.numTip = tip; b.num:SetText(txt or ""); b.num:SetShown(not icons and txt ~= nil); b.num:SetTextColor(chip(a))
  end
  -- Debug / Developer sit at the bottom of the menu under a thin rule (3A), only while one of those modes is on
  if not f.navDev then
    local b = CreateFrame("Button", nil, f.nav); b:SetPoint("BOTTOMLEFT", 4, 66); b:SetPoint("BOTTOMRIGHT", -4, 66); b:SetHeight(24)
    b.rule = b:CreateTexture(nil, "ARTWORK"); b.rule:SetPoint("BOTTOMLEFT", b, "TOPLEFT", 2, 4); b.rule:SetPoint("BOTTOMRIGHT", b, "TOPRIGHT", -2, 4); b.rule:SetHeight(1)
    b.sel = RT(b, "BACKGROUND", nil, "nav"); b.sel:SetAllPoints()
    b.chip = RT(b, "ARTWORK", nil, "pill"); b.chip:SetSize(14, 14); b.chip:SetPoint("LEFT", 8, 0)
    b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.label:SetPoint("LEFT", b.chip, "RIGHT", 8, 0)
    b:SetScript("OnClick", function() S.Go("dev") end)
    b:SetScript("OnEnter", function(x) if GameTooltip then S.TipAt(x); GameTooltip:SetText(x.label:GetText() or ""); GameTooltip:AddLine(ns.DevMode() and "Author tools: defaults, notes, tools. Dev mode is on." or "Tester tools: test marks, copyable reports. Debug mode is on (/am5 debug).", 1, 1, 1, true); GameTooltip:Show() end end)
    b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    f.navDev = b
  end
  do
    local b = f.navDev
    local dev = ns.DevMode(); local col = dev and { .62, .42, .95 } or { .9, .4, .78 }
    local on = ns.DebugMode()
    b:SetShown(on)
    if on then
      b.rule:SetColorTexture(ns.Theme.C("line")); b.chip:SetColorTexture(col[1] * .45, col[2] * .45, col[3] * .45, 1)
      b.label:SetText(dev and "Developer" or "Debug"); b.label:SetTextColor(col[1], col[2], col[3])
      b.sel:SetColorTexture(page == "dev" and col[1] * .22 or 0, page == "dev" and col[2] * .22 or 0, page == "dev" and col[3] * .22 or 0, page == "dev" and 1 or 0)
      b.label:SetShown(not icons)
    end
  end
  -- Reminders (N): shown only while something is waiting there (things you pressed Remind me later on); it sits above Debug / Developer
  if not f.navRem then
    local b = CreateFrame("Button", nil, f.nav); b:SetHeight(24)
    b.rule = b:CreateTexture(nil, "ARTWORK"); b.rule:SetPoint("BOTTOMLEFT", b, "TOPLEFT", 2, 4); b.rule:SetPoint("BOTTOMRIGHT", b, "TOPRIGHT", -2, 4); b.rule:SetHeight(1)
    b.chip = RT(b, "ARTWORK", nil, "pill"); b.chip:SetSize(14, 14); b.chip:SetPoint("LEFT", 8, 0)
    b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.label:SetPoint("LEFT", b.chip, "RIGHT", 8, 0)
    b:SetScript("OnClick", popT("reminders", function() if ns.Load("helpers") and ns.Remind then ns.Remind.Open() end end))
    b:SetScript("OnEnter", function(x) if GameTooltip then S.TipAt(x); GameTooltip:SetText("Reminders"); GameTooltip:AddLine("Things you pressed Remind me later on. Open the list and press Done on each when it is dealt with.", 1, 1, 1, true); GameTooltip:Show() end end)
    b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    f.navRem = b
  end
  do
    local b = f.navRem
    local rl = AzerothMentor5DB and AzerothMentor5DB.remind
    local n = type(rl) == "table" and #rl or 0
    local devShown = f.navDev and f.navDev:IsShown() and true or false
    b:SetShown(n > 0)
    if n > 0 then
      b:ClearAllPoints(); b:SetPoint("BOTTOMLEFT", 4, 66 + (devShown and 28 or 0)); b:SetPoint("BOTTOMRIGHT", -4, 66 + (devShown and 28 or 0))
      b.rule:SetColorTexture(ns.Theme.C("line")); b.chip:SetColorTexture(.5, .4, .1, 1)
      b.label:SetText("Reminders (" .. n .. ")"); b.label:SetTextColor(1, .82, .3); b.label:SetShown(not icons)
      if devShown then f.navDev.rule:Hide() end
    elseif devShown then f.navDev.rule:Show() end
  end
  -- 5.0.655 Website: the support site, one row above the character strip; a click opens the small copy box (the game cannot open a browser)
  if not f.navWeb then
    local b = CreateFrame("Button", nil, f.nav); b:SetPoint("BOTTOMLEFT", 4, 38); b:SetPoint("BOTTOMRIGHT", -4, 38); b:SetHeight(24)
    b.ico = b:CreateTexture(nil, "ARTWORK"); b.ico:SetSize(14, 14); b.ico:SetPoint("LEFT", 8, 0); b.ico:SetTexture("Interface\\Icons\\INV_Misc_Note_01"); b.ico:SetTexCoord(.08, .92, .08, .92)
    b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.label:SetPoint("LEFT", b.ico, "RIGHT", 8, 0); b.label:SetText(S.SITE)
    b.hl = b:CreateTexture(nil, "HIGHLIGHT"); b.hl:SetAllPoints(); b.hl:SetColorTexture(1, 1, 1, .06)
    b:SetScript("OnClick", function() S.Site() end)
    b:SetScript("OnEnter", function(x) if GameTooltip then S.TipAt(x); GameTooltip:SetText("Website"); GameTooltip:AddLine(S.SITE .. "\nHelp, news and downloads. Click to copy the link.", 1, 1, 1, true); GameTooltip:Show() end end)
    b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    f.navWeb = b
  end
  -- 5.0.704 Thanks: a small button at the end of the Website row
  if not f.navThx then
    local b = CreateFrame("Button", nil, f.nav); b:SetSize(20, 20); b:SetPoint("BOTTOMRIGHT", -8, 40); b:SetFrameLevel(f.navWeb:GetFrameLevel() + 2)
    b.ico = b:CreateTexture(nil, "ARTWORK"); b.ico:SetSize(14, 14); b.ico:SetPoint("CENTER"); b.ico:SetTexture("Interface\\Icons\\INV_ValentinesCandy"); b.ico:SetTexCoord(.08, .92, .08, .92)
    b.hl = b:CreateTexture(nil, "HIGHLIGHT"); b.hl:SetAllPoints(); b.hl:SetColorTexture(1, 1, 1, .1)
    b:SetScript("OnClick", function() if ns.Load("extras") ~= false and ns.Thanks then ns.Thanks.Open() end end)
    b:SetScript("OnEnter", function(x) if GameTooltip then S.TipAt(x); GameTooltip:SetText("Thanks"); GameTooltip:AddLine("The players whose ideas are in Mentor, and the ones who donated.", 1, 1, 1, true); GameTooltip:Show() end end)
    b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    f.navThx = b
  end
  f.navThx:SetShown(not icons)
  f.navWeb.label:SetTextColor(ns.Theme.C("accent")); f.navWeb.label:SetShown(not icons)
  f.navWeb.ico:ClearAllPoints(); f.navWeb.ico:SetPoint("CENTER"); f.navWeb.ico:SetShown(icons and true or false); f.navWeb.label:ClearAllPoints(); f.navWeb.label:SetPoint("LEFT", 8, 0)      -- the name alone, so the Thanks button fits beside it
  -- the character strip at the bottom of the menu (3A): class icon, name and level; it opens Me
  if not f.navFoot then
    local b = CreateFrame("Button", nil, f.nav); b:SetPoint("BOTTOMLEFT", 4, 4); b:SetPoint("BOTTOMRIGHT", -4, 4); b:SetHeight(30)
    b.bg = RT(b, "BACKGROUND", nil, "field"); b.bg:SetAllPoints()
    b.ico = b:CreateTexture(nil, "ARTWORK"); b.ico:SetSize(20, 20); b.ico:SetPoint("LEFT", 5, 0)
    b.name = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.name:SetPoint("LEFT", b.ico, "RIGHT", 6, 0); b.name:SetJustifyH("LEFT"); b.name:SetWordWrap(false)
    b.lvl = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); b.lvl:SetPoint("RIGHT", -6, 0)
    b:SetScript("OnClick", function() S.Go("me") end)
    b:SetScript("OnEnter", function(x) if GameTooltip then S.TipAt(x); GameTooltip:SetText(x.who or ""); GameTooltip:AddLine("Opens Me.", 1, 1, 1); GameTooltip:Show() end end)
    b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    f.navFoot = b
  end
  do
    local b, pl = f.navFoot, ns.State.Player()
    local r, g, bl = ns.Theme.C("btn"); b.bg:SetColorTexture(r, g, bl, 1)
    setIco(b.ico, { key = "me", ic = "Interface\\Icons\\INV_Misc_Gear_01" })
    b.who = ("%s, level %s %s"):format(tostring(pl.name), tostring(pl.level), tostring(pl.class))
    b.name:SetText(tostring(pl.name)); b.name:SetTextColor(ns.Theme.C("text")); b.lvl:SetText(tostring(pl.level)); b.lvl:SetTextColor(ns.Theme.C("accent"))
    b.name:SetWidth(math.max(10, navW - 80)); b.name:SetShown(not icons); b.lvl:SetShown(not icons)
    if icons then b.ico:ClearAllPoints(); b.ico:SetPoint("CENTER") else b.ico:ClearAllPoints(); b.ico:SetPoint("LEFT", 5, 0) end
    b:Show()
  end
  local pw = bw - navW - (P and 24 or 8); f.pwUsed = pw
  f.page:ClearAllPoints()
  local psc = f.psc; psc:ClearAllPoints()
  local tabRoom = ns.Tabs and ns.Tabs.Room() or 0      -- open tabs sit in a strip above the page (UI/Tabs)
  if P then psc:SetPoint("TOPLEFT", f.nav, "TOPRIGHT", 12, -10 - tabRoom); psc:SetPoint("BOTTOMRIGHT", f.body, "BOTTOMRIGHT", -12, 10)      -- 3A main: padding 10 px 12 px
  else psc:SetPoint("TOPLEFT", f.nav, "TOPRIGHT", 8, -tabRoom); psc:SetPoint("BOTTOMRIGHT", f.body, "BOTTOMRIGHT", 0, 0) end
  bh = bh - tabRoom; f.viewH = math.max(60, bh - (P and 20 or 0)); f.page:SetPoint("TOPLEFT", psc, "TOPLEFT", 0, 0); f.page:SetSize(pw, f.viewH)
  local at = page .. ":" .. tostring(c.mod) .. ":" .. tostring(c.grp) .. ":" .. tostring(c.sec); if f.scrollAt ~= at then if f.scrollAt and ns.Tabs then ns.Tabs.Leave() end; f.scrollAt = at; psc:SetVerticalScroll(0) end      -- another page was opened: it shows, the tabs stay in the strip
  f.helloSub:SetWidth(pw)
  f.hello:Hide(); f.helloSub:Hide(); f.note:Hide(); f.go:Hide(); if f.empty then f.empty:Hide() end; if f.hid then f.hid:Hide() end
  f.hello:ClearAllPoints(); f.hello:SetPoint("TOPLEFT", 0, -2); f.helloSub:ClearAllPoints(); f.helloSub:SetPoint("TOPLEFT", 0, -24)
  if f.hchip then f.hchip:Hide(); f.hglyph:Hide(); if f.hico then f.hico:Hide() end; f.xpBg:Hide(); f.xpFg:Hide(); f.xpTxt:Hide(); f.xpLbl:Hide(); f.hcard:Hide(); f.hedge:Hide() end
  if f.tipUI then for _, x in ipairs(f.tipUI) do x:Hide() end end
  if f.achip then f.achip:Hide(); f.aico:Hide() end
  for _, b in ipairs(f.pbtn or {}) do b:Hide() end
  if f.moreLbl then f.moreLbl:Hide() end
  for _, k in ipairs({ "pstat", "pnext" }) do for _, b in ipairs(f[k] or {}) do b:Hide() end end; if f.pnextH then f.pnextH:Hide(); f.pnextL:Hide() end      -- 5.0.692: the Professions numbers and Next list stayed on every page opened after it
  if f.plearn then f.plearn:Hide() end      -- the orange "Can learn" line of Professions stayed on after leaving that page: the stray orange text
  for _, e in ipairs(f.pbar or {}) do e.bg:Hide(); e.fg:Hide() end
  for _, t in ipairs(f.tiles) do t:Hide() end
  for _, r in ipairs(f.srows) do r:Hide() end
  for _, r in ipairs(f.shd or {}) do r:Hide() end
  for _, r in ipairs(f.secb or {}) do r:Hide() end
  if f.sarea and page ~= "settings" then f.sarea:Hide() end
  for _, b in ipairs(f.todayP or {}) do b:Hide() end      -- the Home pills belong to Home only
  if f.ssc then f.ssc:Hide(); if f.ssc.am5bar then f.ssc.am5bar:Hide() end end
  if f.mpage and f.mpage.sc and f.mpage.sc.am5bar and not f.mpage:IsShown() then f.mpage.sc.am5bar:Hide() end
  if f.rst then f.rst:Hide() end
  if f.fsc and page ~= "features" then f.featSeen = nil; f.fsc:Hide(); if f.fsc.am5bar then f.fsc.am5bar:Hide() end end
  if f.pguide then f.pguide.body:Hide() end      -- the profession guide belongs to the Professions page only (pageProfs shows it again when a profession is picked)
  if f.prevp then f.prevp:Hide() end
  if f.pinBanner then f.pinBanner:Hide() end
  if f.aprev then f.aprev:Hide() end; for _, b in ipairs(f.abtn or {}) do b:Hide() end
  if f.dstat then f.dstat:Hide() end
  if f.search and page ~= "settings" then f.search:Hide(); for _, e in ipairs(f.fbtns) do e[1]:Hide() end end      -- hiding the box while it is being typed in would drop the cursor
  for i, r in ipairs(f.dbtns or {}) do if not (i == 4 and page == "dev") then r:Hide() end end
  if f.mpage and page ~= (cfg().page) then f.mpage:Hide() end
  if f.mpage and #modulesOf(page) == 0 then f.mpage:Hide() end
  local a; for _, x in ipairs(AREAS) do if x.key == page then a = x end end
  a = a or AREAS[1]
  local hr, hg, hb = chip(a); f.hello:SetTextColor(hr, hg, hb)
  local dr, dg, db2 = ns.Theme.C("dim"); f.helloSub:SetTextColor(dr, dg, db2); f.note:SetTextColor(ns.Theme.C("text"))
  local okp, perr = pcall(function()      -- a page that fails shows its error here (and the window still opens), never a window that will not open
  if page == "home" then pageHome(f, pw, bh, icons)
  elseif page == "profs" then
    if cfg().mod and S.Thin(cfg().mod) then local k = cfg().mod; cfg().mod = nil; pcall(S.OpenThin, k) end
    local pm = cfg().mod and ns.Modules.Get(cfg().mod)
    if pm and areaKey(pm) == "profs" then pageMod(f, a, pw, bh, cfg().mod) else if f.mpage then f.mpage:Hide() end pageProfs(f, a, pw, icons) end
  elseif page == "settings" then pageSettings(f, a, pw, bh, icons)
  elseif page == "dev" then pageDev(f, a, pw, icons)
  elseif page == "pinned" then pagePinned(f, a, pw, icons)
  elseif page == "features" then pageFeatures(f, a, pw, bh)
  elseif #modulesOf(a.key) > 0 then pageMods(f, a, pw, bh)
  else pageText(f, a, pw) end
  end)
  if not okp then
    f.note:ClearAllPoints(); f.note:SetPoint("TOPLEFT", 0, -48); f.note:SetWidth(pw); f.note:SetText("This page hit an error:\n" .. tostring(perr)); f.note:Show()
    if ns.Errors and ns.Errors.Add then pcall(ns.Errors.Add, "shell page " .. tostring(page), tostring(perr)) end
  end
  if ns.Fonts and (P or f.am5fontsOn) then f.am5fontsOn = P and true or nil; ns.Fonts.SkinTree(f) end      -- Prism fonts on the page just drawn (and back off after a theme switch)
  if ns.Tabs and f.tabstrip then ns.Tabs.Paint(a.label, a.key ~= "me" and a.ic or nil) end
  ns.Sched.After(.05, function() S.FitHeight() end)
end

-- The window grows (or shrinks back to its normal height) to hold whatever page is showing, so no row can ever sit below the window frame.
-- It looks at the lowest shown thing on the page once the game has laid it out; it never goes past the screen.
local function pinnedBottom(c)      -- stretched down to its parent's bottom edge: it follows the window, so it can never ask for more room (it used to add 10 px at every tab click)
  local n = c.GetNumPoints and c:GetNumPoints(); if type(n) ~= "number" then return false end
  for i = 1, n do local p, _, rp = c:GetPoint(i); if type(p) == "string" and type(rp) == "string" and p:find("BOTTOM") and rp:find("BOTTOM") then return true end end
  return false
end
local function lowest(fr, depth, low)
  for _, c in ipairs({ fr:GetChildren() }) do
    if c.IsShown and c:IsShown() and not pinnedBottom(c) and not (c.GetObjectType and c:GetObjectType() == "ScrollFrame") then   -- a scroll area fills the window down to its edge and scrolls inside it: it never asks the window for more room
      local b = c.GetBottom and tonumber((c:GetBottom()))      -- the extra brackets keep a nil answer from becoming a call with no argument
      local sc = c.GetEffectiveScale and tonumber((c:GetEffectiveScale())) or 1
      if b and (not low or b * sc < low) then low = b * sc end
      if depth < 3 and not (c.GetObjectType and c:GetObjectType() == "ScrollFrame") then low = lowest(c, depth + 1, low) end   -- what is inside a scroll area scrolls: it must not make the window taller
    end
  end
  return low
end
function S.FitHeight()
  local f = S.win; if not (f and f:IsShown() and f.body and f.body:IsShown() and f.viewH) or f.dragging or f.gripping then return end
  local view = tonumber(f.psc:GetHeight()) or f.viewH; if view < 60 then view = f.viewH end
  local real = tonumber(f.psc:GetWidth()) or 0      -- right after Large / Compact the page can be drawn a little wider than its room (the right column ran under the scroll bar): once more, with the width it really has
  if real > 100 and f.pwUsed and math.abs(real - f.pwUsed) > 1 and f.refitAt ~= real then f.refitAt = real; S.Layout(); return end
  if real > 100 and f.pwUsed and math.abs(real - f.pwUsed) <= 1 then f.refitAt = nil end
  local top, sc = tonumber(f.page:GetTop()), tonumber(f.page:GetEffectiveScale()) or 1
  local low = lowest(f.page, 0, nil); if not (top and low) then return end
  local need = (top * sc - low) / sc + 6                -- how far down the page reaches; a page whose own list scrolls inside asks for no more than the window has
  local pg = cfg().page; if pg == "settings" or pg == "features" then need = view end      -- their lists scroll by themselves
  f.page:SetHeight(need > view + 4 and need or view)
  local max = math.max(0, (tonumber(f.page:GetHeight()) or view) - view)
  if (tonumber(f.psc:GetVerticalScroll()) or 0) > max then f.psc:SetVerticalScroll(max) end
  scrollBar(f.psc, f.page); local bar = f.psc.am5bar; bar:ClearAllPoints(); bar:SetPoint("TOPRIGHT", f.psc, "TOPRIGHT", 9, 0); bar:SetPoint("BOTTOMRIGHT", f.psc, "BOTTOMRIGHT", 9, 0)
end
-- Compact or Large, never bigger than the screen
function S.Size()
  local big = ns.Window.cfg("shell").big and true or false
  local k = (tonumber(UIParent:GetEffectiveScale()) or 1) / (tonumber(S.win and S.win:GetEffectiveScale()) or 1)
  local sw, sh = (tonumber(UIParent:GetWidth()) or 1024) * k, (tonumber(UIParent:GetHeight()) or 768) * k
  local w, h = big and 860 or 560, big and 720 or 540
  return math.max(400, math.min(w, math.floor(sw) - 20)), math.max(300, math.min(h, math.floor(sh) - 40))
end
-- hold the window by its top left corner, so another size grows from the same place (a window that was never moved hangs from its middle and slid sideways)
function S.PinCorner(f)
  local l, t = tonumber(f:GetLeft()), tonumber(f:GetTop()); if not (l and t) or f.dragging then return end
  f:ClearAllPoints(); f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l, t)
  local c = ns.Window.cfg("shell"); if c.point then c.point, c.rel, c.x, c.y = "TOPLEFT", "BOTTOMLEFT", l, t end
end
function S.ToggleSize() local c = ns.Window.cfg("shell"); c.big = not c.big and true or nil; c.extraH = nil; S.Layout(); S.SizeBtn() end
function S.SizeBtn() local b = S.win and S.win.sizeb; if b then local big = ns.Window.cfg("shell").big; local l = big and "Compact" or "Large"; b.text:SetWidth(0); b.text:SetText(l); b:SetWidth(math.max(big and 68 or 46, math.ceil((tonumber(b.text:GetStringWidth()) or 0) + 18))); b:SetLabel(l) end end      -- as wide as its name needs in your font

-- ---------- the window itself: real rounded corners (3A / 1C) ----------
-- The window's fill, outline and title bar are Window.RTex shapes (Core/Window): here they keep 7 px corners in every theme (Prism: the mock-up's 10 px).
-- In Prism the menu runs to the window's edge (3A) and its bottom-left corner follows the window's.
local RR = 7
function S.RoundWindow(f)
  if f.am5rw then return end
  f.am5rw = true
  for _, t in ipairs({ f.bg, f.edge, f.headBg }) do if t.SetRadiusOpts then t:SetRadiusOpts({ always = RR }) end end
  local function hbg(x)
    if prism() then x:SetColorTexture(ns.Theme.C("head")); return end
    local cr, cg, cb = ns.Theme.C("panel"); local ar, ag, ab = ns.Theme.C("accent"); x:SetColorTexture(cr + (ar - cr) * .06, cg + (ag - cg) * .06, cb + (ab - cb) * .06, 1)
  end
  ns.Theme.Watch(f.headBg, hbg)
  f.bodyInset = function() if prism() then return { 0, 0, 0, 0 } end return nil end
end

-- ---------- the search in the title bar (3A): pages, features and settings; Enter opens the first match ----------
-- 5.0.699: words people type that are not in a setting's name -> what they mean. { "set", module, key } a setting, { "mod", module } a feature, { "act", name, where, fn } anything else
local function lookAct(name) return { "act", name, "Look", function() ns.Look.Show() end } end
local ALSO = {
  sell = { { "set", "qol", "sell" }, { "set", "qol", "button" }, { "mod", "sellwhere" } }, vendor = { { "set", "qol", "sell" }, { "set", "qol", "repair" }, { "mod", "vendor" } }, junk = { { "set", "qol", "sell" } }, repair = { { "set", "qol", "repair" } },
  move = { { "act", "Move windows", "Every window", function() if ns.Load("tools") and ns.Layout then ns.Layout.Move(true) end end }, { "mod", "frames" } },
  scale = { lookAct("Text size"), { "act", "Window size", "Settings > General", function() cfg().sec = "general"; S.Go("settings") end }, { "mod", "frames" } },
  minimap = { { "mod", "tracking" }, { "set", "gamemenu", "btn" } }, tooltip = { { "act", "Tooltips", "Settings", function() cfg().sec = "tips"; S.Go("settings") end }, { "mod", "itemtip" }, { "mod", "unittip" } },
  bag = { { "mod", "bags" }, { "mod", "items" } }, loot = { { "mod", "loot" }, { "mod", "rollwin" } }, quest = { { "mod", "adventure" }, { "mod", "gear" } }, sound = { { "set", "alerts", "sound" }, { "set", "smartalerts", "rareSound" }, { "set", "qol", "bgSound" } },
  theme = { lookAct("Theme and accent") }, colour = { lookAct("Theme and accent") }, dark = { lookAct("Theme and accent") }, font = { lookAct("Font") }, text = { lookAct("Font and text size") }, opacity = { { "act", "Opacity", "Settings > General", function() cfg().sec = "general"; S.Go("settings") end } },
  reset = { { "act", "Reset", "Settings > Changed", function() if S.win then S.win.flt = "changed" end; S.Go("settings") end } }, changed = { { "act", "Changed settings", "Settings", function() if S.win then S.win.flt = "changed" end; S.Go("settings") end } },
}
for a, b in pairs({ size = "scale", bigger = "scale", smaller = "scale", zoom = "scale", color = "colour", accent = "theme", letter = "font", bags = "bag", inventory = "bag", tooltips = "tooltip", sounds = "sound", volume = "sound", mute = "sound", audio = "sound", drag = "move", position = "move", transparency = "opacity", transparent = "opacity", alpha = "opacity", default = "reset", defaults = "reset", merchant = "vendor", shop = "vendor", selling = "sell", trash = "junk", grey = "junk", quests = "quest" }) do ALSO[a] = ALSO[b] end
-- pages and features first, then settings, then what only mentions the word; people and items of the game come last, so they never push a setting out of the list
local function searchItems(q)
  q = (q or ""):lower():gsub("^%s+", ""):gsub("%s+$", ""); local out, had = {}, {}
  if q == "" then return out end
  local function add(score, it, id) if id then if had[id] then return end had[id] = true end it.score = score; it.n = #out + 1; out[#out + 1] = it end
  local function rank(label, base) local l = (label or ""):lower(); if l == q then return base elseif l:sub(1, #q) == q then return base + .2 end
    local at = l:find(q, 1, true); if not at then return nil end return l:sub(at - 1, at - 1):find("%a") and base + .8 or base + .4 end      -- the start of a word beats the middle of one
  local function may(d) return d and not d.hidden and not (d.devOnly and not (d.devOnly == "dev" and ns.DevMode() or d.devOnly ~= "dev" and ns.DebugMode())) and true or false end
  local function setting(score, mod, sp)
    local d = ns.Modules.Get(mod); if not may(d) then return end
    add(score, { t = sp.label or tostring(sp.key), s = (d.label or mod) .. (sp.tab and sp.tab ~= d.label and (" > " .. sp.tab) or ""), a = areaOf(ALIAS[d.area] or d.area), go = function() S.OpenSetting(mod, sp.key) end }, mod .. "." .. tostring(sp.key))
  end
  local function feature(score, key) local d = ns.Modules.Get(key); if may(d) then add(score, { t = d.label, s = areaOf(ALIAS[d.area] or d.area).label .. "  -  feature", a = areaOf(ALIAS[d.area] or d.area), go = function() S.OpenModule(key) end }, "mod." .. key) end end
  local as = ALSO[q]; if not as and #q >= 3 then for w, l in pairs(ALSO) do if w:sub(1, #q) == q and (not as or w < as.w) then as = { w = w, l = l } end end; as = as and as.l end
  for i, e in ipairs(as or {}) do
    if e[1] == "mod" then feature(-1 + i * .01, e[2])
    elseif e[1] == "set" then pcall(ns.Modules.Load, e[2]); for _, sp in ipairs(ns.Settings.List(e[2]) or {}) do if sp.key == e[3] and ns.Settings.Applies(sp) then setting(-1 + i * .01, e[2], sp) end end
    else add(-1 + i * .01, { t = e[2], s = e[3], a = areaOf("settings"), go = e[4] }, "act." .. e[2]) end
  end
  for _, a in ipairs(AREAS) do
    if (a.key ~= "dev" or ns.DebugMode()) then local sc = rank(a.label, 0); if sc then add(sc, { t = a.label, s = "Page", a = a, go = function() S.Go(a.key) end }) end end
  end
  for _, key in ipairs(ns.Modules.list) do
    local d = ns.Modules.Get(key)
    if may(d) then
      local sc = rank(d.label, 2)
      if not sc and d.features then for _, ft in ipairs(d.features) do if tostring(ft):lower():find(q, 1, true) then sc = 6; break end end end
      if sc then feature(sc, key) end
    end
  end
  for _, r in ipairs(ns.Settings.Search(q)) do setting(rank(r.spec.label or tostring(r.spec.key), 4) or 7, r.module, r.spec) end
  -- NPCs and items a vendor sells (3+ letters); a click opens what the vendor sells and leads you there
  if #q >= 3 and ns.Modules.IsOn("vendor") then
    if not ns.Vendors then pcall(ns.Modules.Load, "vendor") end
    local V = ns.Vendors
    if V and V.Find then
      local okf, found = pcall(V.Find, q, 8)
      for _, r in ipairs(okf and found or {}) do
        local function lead(v)
          if V.Open then pcall(V.Open, v) end
          if not (ns.Places and ns.Places.Lead) then pcall(ns.Load, "world") end
          if ns.Places and ns.Places.Lead and v.map and v.x and v.y then ns.Places.Lead({ label = v.name, map = v.map, get = function() return v.x, v.y end }) end
        end
        if r.kind == "npc" then
          add(9, { t = r.name, s = ("NPC  -  %s%s"):format(r.zone or "?", r.title and ("  -  " .. r.title) or ""), a = areaOf("world"), go = function() lead(r) end })
        elseif r.v then
          add(9.5, { t = r.name, s = ("Item  -  sold by %s, %s%s"):format(r.v.name or "?", r.v.zone or "?", (tonumber(r.price) or 0) > 0 and ("  -  " .. (ns.Api.Money(r.price, "colour"))) or ""), a = areaOf("gear"), go = function() lead(r.v) end })
        end
      end
    end
  end
  table.sort(out, function(x, y) if x.score ~= y.score then return x.score < y.score end return x.n < y.n end)
  return out
end
S.SearchItems = searchItems
local SROWS = 10
function S.SearchPaint(e)
  local pop, items = e.pop, e.items or {}; local n = math.min(#items, SROWS); e.off = math.max(0, math.min(e.off or 0, #items - n))
  for i = 1, SROWS do
    local r = pop.rows[i]; local it = i <= n and items[e.off + i]
    if it then
      local cr, cg, cb = chip(it.a)
      r.chip:SetColorTexture(cr * .5, cg * .5, cb * .5, 1); r.t:SetText(it.t); r.t:SetTextColor(ns.Theme.C("text")); r.s:SetText(it.s); r.s:SetTextColor(cr, cg, cb); r.go = it.go; r.it = it; r:Show()
      local sw = math.min(tonumber(r.s:GetStringWidth()) or 120, 210); r.s:SetWidth(sw + 2); r.t:SetWidth(pop.w - 8 - 14 - 6 - sw - 14)      -- where it belongs is readable first; the name takes the rest
    else r:Hide() end
  end
  local more = #items - n; pop.more:SetShown(more > 0)
  if more > 0 then local left = more - e.off; pop.more:SetText(left > 0 and ("+%d more, scroll"):format(left) or ("%d of %d"):format(#items, #items)) end
  pop:SetHeight(n * 24 + 8 + (more > 0 and 16 or 0)); pop:Show()
end
function S.SearchRun(f)
  local e = f.shSearch; if not e then return end
  local txt = e:GetText(); if type(txt) ~= "string" then txt = "" end
  e.items = searchItems(txt); e.off = 0
  if #e.items == 0 then e.pop:Hide(); return end
  S.SearchPaint(e)
end
function S.BuildSearch(f)
  if f.shSearch then return end
  local e = CreateFrame("EditBox", nil, f.head); e:SetAutoFocus(false); e:SetFontObject("GameFontHighlightSmall"); e:SetTextInsets(8, 6, 0, 0); e:SetHeight(18); e:SetMaxLetters(40)
  e:SetPoint("RIGHT", f.move or f.opt, "LEFT", -8, 0); e:SetWidth(168)
  e.bg = ns.Window.fill(e, "BACKGROUND", "inset", nil, "field"); e.bg:SetAllPoints()
  ns.Theme.Watch(e.bg, function(t) t:SetColorTexture(ns.Theme.C(prism() and "field" or "inset")) end)      -- 3A: the search field is a rounded 8 px field
  e.hint = e:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); e.hint:SetPoint("LEFT", 8, 0); e.hint:SetText("Search pages, settings, items")
  local pop = CreateFrame("Frame", nil, f); pop:SetPoint("TOPRIGHT", e, "BOTTOMRIGHT", 0, -3); pop.w = 400; pop:SetWidth(pop.w); pop:SetFrameStrata("DIALOG"); pop:SetClampedToScreen(true); pop:EnableMouse(true); pop:EnableMouseWheel(true); pop:SetScript("OnMouseWheel", function(_, d) e.off = (e.off or 0) - (d > 0 and 2 or -2); S.SearchPaint(e) end); pop:SetFrameLevel((tonumber(f:GetFrameLevel()) or 1) + 40); pop:Hide()
  pop.edge = ns.Window.fill(pop, "BACKGROUND", "line", nil, "card", { plus = 1 }); pop.edge:SetPoint("TOPLEFT", -1, 1); pop.edge:SetPoint("BOTTOMRIGHT", 1, -1)
  pop.bg = ns.Window.fill(pop, "BORDER", "panel", nil, "card"); pop.bg:SetAllPoints()
  pop.more = pop:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); pop.more:SetPoint("BOTTOMRIGHT", -10, 5)
  pop.rows = {}
  for i = 1, SROWS do
    local r = CreateFrame("Button", nil, pop); r:SetHeight(22); r:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 24); r:SetPoint("TOPRIGHT", -4, -4 - (i - 1) * 24)
    r.bg = RT(r, "BACKGROUND", nil, "small"); r.bg:SetAllPoints(); r.bg:SetColorTexture(0, 0, 0, 0)
    r.chip = r:CreateTexture(nil, "ARTWORK"); r.chip:SetSize(6, 16); r.chip:SetPoint("LEFT", 3, 0)
    r.t = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.t:SetPoint("LEFT", 14, 0); r.t:SetJustifyH("LEFT"); r.t:SetWordWrap(false); r.t:SetWidth(150)
    r.s = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); r.s:SetPoint("RIGHT", -6, 0); r.s:SetJustifyH("RIGHT"); r.s:SetWordWrap(false); r.s:SetWidth(112)
    r:SetScript("OnEnter", function(x) x.bg:SetColorTexture(ns.Theme.C("btnHot")); if GameTooltip and x.it then S.TipAt(x); GameTooltip:SetText(x.it.t); GameTooltip:AddLine(x.it.s, .8, .85, .95, true); GameTooltip:Show() end end)
    r:SetScript("OnLeave", function(x) x.bg:SetColorTexture(0, 0, 0, 0); if GameTooltip then GameTooltip:Hide() end end)
    r:SetScript("OnClick", function(x) local go = x.go; if GameTooltip then GameTooltip:Hide() end; e:SetText(""); e:ClearFocus(); pop:Hide(); if go then go() end end)
    pop.rows[i] = r
  end
  e.pop = pop
  e:SetScript("OnTextChanged", function(self) self.hint:SetShown(self:GetText() == "" and not self:HasFocus()); S.SearchRun(f) end)
  e:SetScript("OnEditFocusGained", function(self) self.hint:Hide() end)
  e:SetScript("OnEditFocusLost", function(self) self.hint:SetShown(self:GetText() == ""); ns.Sched.After(.2, function() if S.win and S.win.shSearch and not S.win.shSearch:HasFocus() then S.win.shSearch.pop:Hide() end end) end)
  e:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus(); pop:Hide() end)
  e:SetScript("OnEnterPressed", function(self) local it = self.items and self.items[1]; self:SetText(""); self:ClearFocus(); pop:Hide(); if it then it.go() end end)
  f.shSearch = e
end

function S.Show(page)
  local f = S.win
  if not f then
    f = ns.Window.New({ key = "shell", title = "Azeroth Mentor " .. tostring(ns.version), w = 560, h = 540, resize = true, freshH = true })      -- resize: the corner grip pulls the height (double-click: normal)
    f.fullW = 560
    f.nav = CreateFrame("Frame", nil, f.body); f.nav:SetPoint("TOPLEFT"); f.nav:SetPoint("BOTTOMLEFT")
    f.navBg = ns.Window.fill(f.nav, "BACKGROUND", "inset", nil, "window", { corners = { BOTTOMLEFT = true } }); f.navBg:SetAllPoints()   -- Prism: the menu's bottom-left corner is the window's
    f.psc = CreateFrame("ScrollFrame", nil, f.body); f.psc:EnableMouseWheel(true)
    f.page = CreateFrame("Frame", nil, f.psc); f.psc:SetScrollChild(f.page)
    f.psc:SetScript("OnMouseWheel", function(sc, dl)
      for _, i in ipairs({ f.fsc or false, f.ssc or false, f.mpage and f.mpage.sc or false }) do      -- a page whose own list scrolls: the wheel always reaches that list, wherever the pointer is
        if i and i ~= sc and i:IsVisible() then local h = i:GetScript("OnMouseWheel"); if h then h(i, dl); return end end
      end
      S.Wheel(sc, f.page, dl, 40) end)
    f.sizeb = ns.Window.Button(f.head, "", S.ToggleSize, 20, 20); f.sizeb.noIcon = true; f.sizeb.flat = true; f.sizeb:SetPoint("RIGHT", f.opt, "LEFT", -4, 0); f.move:ClearAllPoints(); f.move:SetPoint("RIGHT", f.sizeb, "LEFT", -4, 0)
    ns.Window.Tip(f.sizeb, "Size", "Makes the window large or compact again. Every page keeps the size you pick.", "ANCHOR_BOTTOM")
    f.hello = f.page:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); f.hello:SetPoint("TOPLEFT", 0, -2)
    f.helloSub = f.page:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); f.helloSub:SetPoint("TOPLEFT", 0, -24); f.helloSub:SetJustifyH("LEFT")
    f.note = f.page:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); f.note:SetPoint("TOPLEFT", 0, -56); f.note:SetJustifyH("LEFT")
    f.go = ns.Window.Button(f.page, "", nil, 130, 22); f.go:SetPoint("TOPLEFT", 0, -100)
    f.navb, f.tiles, f.srows = {}, {}, {}
    S.RoundWindow(f); S.BuildSearch(f)
    f.OnApply = function() S.Layout() end
    ns.Theme.Watch(f.nav, function() if S.win then S.Layout() end end)
    S.win = f
    -- Mouse 4 / 5: only while the window is open, a light check (4 times a second) of whether the pointer is over it; the two buttons are bound just for that time
    local back = CreateFrame("Button", "AM5NavBack", UIParent); back:SetScript("OnClick", function() if f:IsShown() and f:IsMouseOver() then S.NavStep(-1) end end)
    local fwd = CreateFrame("Button", "AM5NavFwd", UIParent); fwd:SetScript("OnClick", function() if f:IsShown() and f:IsMouseOver() then S.NavStep(1) end end)
    local bound, acc = false, 0
    local function unbind() if bound and not (_G.InCombatLockdown and _G.InCombatLockdown()) then pcall(_G.ClearOverrideBindings, back); bound = false end end
    f:HookScript("OnHide", unbind)
    f:HookScript("OnUpdate", function(_, el)
      acc = acc + el; if acc < .25 then return end; acc = 0
      if _G.InCombatLockdown and _G.InCombatLockdown() then return end
      local on = ns.Settings.Get("dock", "mousenav") ~= false and f:IsMouseOver()
      if on and not bound then
        local ok1 = pcall(_G.SetOverrideBindingClick, back, true, "BUTTON4", "AM5NavBack", "LeftButton")
        local ok2 = pcall(_G.SetOverrideBindingClick, back, true, "BUTTON5", "AM5NavFwd", "LeftButton")
        bound = ok1 and ok2
      elseif bound and not on then unbind() end
    end)
  end
  if page then cfg().page = page end
  f:Show(); f:Raise(); S.SizeBtn(); S.Layout()
end
function S.Toggle() local f = S.win; if f and f:IsShown() then f:Hide() else S.Show() end end

ns.Mark("Core/Shell")

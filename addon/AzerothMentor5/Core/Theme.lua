-- Core/Theme: colours for every 5.0 window. Nine themes (Obsidian is the default), four class-colour styles (Aurora, Banner, Edge, Onyx) and an accent colour (your class colour by default).
-- Prism (beta455) is the design mock-up made into a theme: its exact colours, one colour per area, rounded quiet cards (T.Radius), Nunito Sans and Outfit
-- (Core/Fonts). T.Prism() is the Prism spec while that theme is on (nil otherwise), so a page can draw the mock-up's own shapes only then.
-- Nothing paints a colour by hand: pieces call T.Fill(texture, "token") / T.Text(fontstring, "token") / T.Watch(fn), and T.Refresh() repaints all of them,
-- so picking a theme changes every open window at once. Tokens: bg panel inset btn btnHot line text dim accent head sel.
local _, ns = ...
local T = {}
ns.Theme = T

local THEMES = {
  { key = "obsidian", label = "Obsidian", note = "Dark, neutral. The default.", bg = { .055, .059, .085 }, panel = { .069, .073, .106 }, inset = { .038, .04, .063 }, btn = { .11, .118, .15 }, btnHot = { .16, .17, .22 }, line = { .165, .176, .235 }, rule = { .227, .243, .3 }, text = { .902, .906, .918 }, dim = { .69, .71, .74 } },
  { key = "midnight", label = "Midnight", note = "Deep blue.", bg = { .04, .06, .12 }, panel = { .07, .1, .18 }, inset = { .03, .04, .09 }, btn = { .12, .17, .28 }, btnHot = { .2, .27, .42 }, line = { .25, .33, .5 }, text = { .9, .93, 1 }, dim = { .55, .62, .78 } },
  { key = "ember", label = "Ember", note = "Warm dark red-brown.", bg = { .09, .05, .04 }, panel = { .13, .08, .06 }, inset = { .06, .03, .02 }, btn = { .22, .13, .1 }, btnHot = { .34, .2, .14 }, line = { .45, .28, .2 }, text = { 1, .94, .9 }, dim = { .75, .6, .52 } },
  { key = "forest", label = "Forest", note = "Dark green.", bg = { .04, .08, .06 }, panel = { .07, .12, .09 }, inset = { .02, .05, .03 }, btn = { .12, .2, .15 }, btnHot = { .18, .3, .22 }, line = { .25, .42, .3 }, text = { .92, .98, .93 }, dim = { .58, .72, .62 } },
  { key = "royal", label = "Royal", note = "Deep purple.", bg = { .07, .05, .11 }, panel = { .1, .08, .17 }, inset = { .04, .03, .08 }, btn = { .18, .14, .28 }, btnHot = { .28, .22, .42 }, line = { .38, .3, .55 }, text = { .95, .92, 1 }, dim = { .68, .62, .8 } },
  { key = "slate", label = "Slate", note = "Soft grey, easy on the eyes.", bg = { .13, .14, .16 }, panel = { .17, .18, .21 }, inset = { .09, .1, .12 }, btn = { .24, .26, .3 }, btnHot = { .34, .37, .42 }, line = { .42, .45, .5 }, text = { .95, .96, .98 }, dim = { .7, .73, .78 } },
  { key = "parchment", label = "Parchment", note = "Soft, warm paper. Dark text.", light = true, bg = { .73, .68, .57 }, panel = { .67, .62, .51 }, inset = { .79, .75, .65 }, btn = { .61, .56, .45 }, btnHot = { .54, .49, .38 }, line = { .4, .35, .26 }, text = { .1, .07, .03 }, dim = { .24, .19, .13 } },
  { key = "mono", label = "Mono", note = "Black and white, highest contrast.", bg = { 0, 0, 0 }, panel = { .05, .05, .05 }, inset = { 0, 0, 0 }, btn = { .12, .12, .12 }, btnHot = { .25, .25, .25 }, line = { .4, .4, .4 }, text = { 1, 1, 1 }, dim = { .65, .65, .65 } },
}
-- ---------- Prism: the mock-up (design-options.html frames 3A-3D), every value read from its CSS ----------
local function px(r, g, b) return { r / 255, g / 255, b / 255 } end
local PRISM = {
  key = "prism", label = "Prism", prism = true, fonts = true,
  note = "The Prism mock-up: deep ink, every area keeps its own colour, quiet rounded cards, Nunito Sans and Outfit text.",
  bg = px(19, 20, 27), panel = px(27, 29, 39), inset = px(22, 23, 32), headC = px(24, 26, 35), headH = 28,   -- window, cards and popups, the left menu, the title bar
  btn = px(42, 45, 60), btnHot = px(60, 65, 84), field = px(35, 38, 52), line = px(47, 51, 68), rule = px(52, 56, 73),
  text = px(236, 238, 246), soft = px(213, 216, 228), muted = px(195, 199, 214), dim = px(162, 167, 186),
  good = px(147, 210, 126), warn = px(240, 160, 90), bad = px(239, 139, 123), canvas = px(12, 13, 18),
  accent = px(244, 140, 186), onAccent = px(26, 15, 21),                                            -- Home pink, and the dark text on it
  -- one colour per area: fg = the area colour, chip = icon chip, tile = card fill, edge = the card's hairline (3A tiles and menu chips)
  areas = {
    home = { fg = px(244, 140, 186), chip = px(64, 44, 59), tile = px(37, 30, 40), edge = px(75, 50, 67) },
    pinned = { fg = px(233, 185, 73), chip = px(58, 50, 34), tile = px(36, 33, 31), edge = px(62, 53, 36) },
    combat = { fg = px(239, 139, 123), chip = px(61, 40, 39), tile = px(33, 29, 34), edge = px(58, 42, 43) },
    world = { fg = px(79, 195, 176), chip = px(31, 54, 51), tile = px(24, 36, 42), edge = px(35, 57, 58) },
    gear = { fg = px(240, 160, 90), chip = px(59, 46, 34), tile = px(36, 31, 27), edge = px(62, 48, 34) },
    profs = { fg = px(185, 162, 242), chip = px(46, 41, 68), tile = px(31, 28, 44), edge = px(51, 44, 74) },
    me = { fg = px(127, 178, 247), chip = px(34, 48, 74), tile = px(27, 33, 48), edge = px(39, 54, 80) },
    learn = { fg = px(147, 210, 126), chip = px(40, 58, 42), tile = px(26, 35, 29), edge = px(42, 61, 44) },
    tools = { fg = px(166, 186, 214), chip = px(40, 50, 68), tile = px(31, 33, 42), edge = px(52, 57, 70) },
    settings = { fg = px(191, 195, 207), chip = px(44, 47, 59), tile = px(33, 34, 41), edge = px(53, 55, 63) },
    dev = { fg = px(230, 102, 199), chip = px(57, 35, 58), tile = px(36, 27, 41), edge = px(61, 36, 62) },
  },
  -- corner radius per kind of shape (CSS border-radius)
  radius = { window = 10, card = 12, tile = 10, big = 12, btn = 8, small = 7, chip = 7, chipL = 9, mini = 6, nav = 8, tip = 10, pill = 5, round = 99, dock = 9, field = 8, bar = 3, track = 7, knob = 5 },
}
THEMES[#THEMES + 1] = PRISM
-- ---------- the four class-colour styles (5.0.752, from the "1. Final" design): the window takes your class colour (or the accent you picked) and a second colour beside it ----------
-- style = how the window itself is painted (Core/Window: W.Style): a glow in two corners, a coloured top, a coloured edge, or nearly black. mix = how much of the accent a colour takes on.
local STYLEBASE = { panel = px(24, 25, 33), inset = px(13, 14, 20), btn = px(37, 39, 50), btnHot = px(54, 57, 72), field = px(31, 33, 43), line = px(43, 45, 56), rule = px(50, 52, 64), headC = px(12, 13, 19), canvas = px(8, 9, 13),
  text = px(238, 240, 248), soft = px(214, 218, 232), muted = px(190, 195, 211), dim = px(158, 164, 186), good = px(63, 214, 189), warn = px(255, 165, 82), bad = px(255, 122, 107), onAccent = px(8, 9, 12) }
local SAREAS = { pinned = px(255, 207, 74), features = px(52, 198, 232), combat = px(255, 122, 107), world = px(63, 214, 189), gear = px(255, 165, 82), profs = px(185, 155, 255), me = px(111, 177, 255), learn = px(150, 214, 120), tools = px(157, 184, 232), settings = px(191, 197, 214), dev = px(230, 102, 199) }
local function style(key, label, note, bg, over)
  local t = { key = key, label = label, note = note, prism = true, fonts = true, style = key, bg = bg, radius = PRISM.radius, headH = 34, mix = { panel = .05, btn = .06, field = .05, line = .12, rule = .16 } }
  for k, v in pairs(STYLEBASE) do t[k] = v end; for k, v in pairs(over or {}) do t[k] = v end
  local ink, areas = px(16, 17, 26), {}
  local function m(c, k) return { ink[1] + (c[1] - ink[1]) * k, ink[2] + (c[2] - ink[2]) * k, ink[3] + (c[3] - ink[3]) * k } end
  for a, c in pairs(SAREAS) do areas[a] = { fg = c, chip = m(c, .24), tile = m(c, .13), edge = m(c, .34) } end      -- home follows the accent, so it is worked out when it is drawn
  t.areas = areas; THEMES[#THEMES + 1] = t
end
style("aurora", "Aurora", "Your class colour glows in two corners of the window.", px(11, 12, 18))
style("banner", "Banner", "The top of the window in your class colour.", px(13, 14, 20))
style("edge", "Edge", "A border and a bar in your class colour.", px(14, 15, 21))
style("onyx", "Onyx", "Nearly black. Only the small parts take your class colour.", px(5, 5, 7), { panel = px(13, 14, 19), field = px(20, 21, 28), btn = px(26, 28, 37), headC = px(5, 5, 7), mix = { line = .08, rule = .12 } })
local ACCENTS = {
  { key = "class", label = "Class colour" },
  { key = "pink", label = "Pink", c = { 1, .6, .8 } }, { key = "gold", label = "Gold", c = { 1, .82, .2 } }, { key = "orange", label = "Orange", c = { 1, .55, .2 } },
  { key = "red", label = "Red", c = { .9, .3, .3 } }, { key = "green", label = "Green", c = { .4, .85, .4 } }, { key = "teal", label = "Teal", c = { .2, .8, .75 } },
  { key = "blue", label = "Blue", c = { .35, .6, 1 } }, { key = "purple", label = "Purple", c = { .7, .5, .95 } }, { key = "white", label = "White", c = { .92, .92, .95 } },
  { key = "theme", label = "The theme's own colour (Prism: pink; other themes: your class colour)" },
}
T.themes, T.accents = THEMES, ACCENTS
local byKey, accByKey = {}, {}
for _, t in ipairs(THEMES) do byKey[t.key] = t end
for _, a in ipairs(ACCENTS) do accByKey[a.key] = a end

local function db() AzerothMentor5DB = AzerothMentor5DB or {}; AzerothMentor5DB.look = AzerothMentor5DB.look or {}; return AzerothMentor5DB.look end
function T.ThemeKey() local k = db().theme; return byKey[k] and k or "obsidian" end
function T.AccentKey() local k = db().accent; return accByKey[k] and k or "class" end
function T.Theme() return byKey[T.ThemeKey()] end
-- the Prism spec while the Prism theme is on, nil for every other theme
function T.Prism() local th = T.Theme(); return th and th.prism and th or nil end
-- the corner radius of a kind of shape: the Prism value, or 0 (square) in the other themes
function T.Radius(kind) local th = T.Theme(); if th and th.radius then return th.radius[kind or "card"] or th.radius.card end return 0 end

local function classColor()
  local tok = _G.UnitClass and select(2, UnitClass("player"))
  local c = tok and _G.RAID_CLASS_COLORS and RAID_CLASS_COLORS[tok]
  if type(c) == "table" and c.r then return { c.r, c.g, c.b } end
  return { 1, .6, .8 }
end
local function mix(a, b, k) return { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k } end

function T.AccentRGB(key)
  key = key or T.AccentKey()
  if key == "class" then return classColor() end
  if key == "theme" then local th = T.Theme(); local c = th and th.accent; if c then return { c[1], c[2], c[3] } end return classColor() end
  return (accByKey[key] and accByKey[key].c) or classColor()
end

-- the second colour of the class styles: every class has its own; any other accent gets a deeper shade of itself
local SECOND = { WARRIOR = px(140, 74, 47), PALADIN = px(233, 185, 73), HUNTER = px(47, 143, 107), ROGUE = px(201, 138, 30), PRIEST = px(143, 168, 216), SHAMAN = px(31, 201, 176), MAGE = px(90, 92, 240), WARLOCK = px(176, 74, 216), DRUID = px(194, 59, 59) }
function T.Second()
  local k, th = T.AccentKey(), T.Theme()
  if k == "class" or (k == "theme" and not th.accent) then local tok = _G.UnitClass and select(2, UnitClass("player")); local c = tok and SECOND[tok]; if c then return c[1], c[2], c[3] end end
  local c = T.AccentRGB(); return c[1] * .62, c[2] * .55, c[3] * .72
end
function T.Style() local th = T.Theme(); return th and th.style or nil end

-- the colour of a token for a theme (default: the current theme and accent)
function T.C(token, theme, accentKey)
  local th = theme and byKey[theme] or T.Theme()
  local acc = T.AccentRGB(accentKey)
  if token == "accent" then return acc[1], acc[2], acc[3] end
  if token == "head" and th.style == "banner" then local c = mix(th.bg, acc, .5); return c[1], c[2], c[3] end
  if th.mix and th.mix[token] and th[token] then local c = mix(th[token], acc, th.mix[token]); return c[1], c[2], c[3] end
  if token == "head" then if th.headC then return th.headC[1], th.headC[2], th.headC[3] end local c = mix(th.panel, acc, th.light and .4 or .1); return c[1], c[2], c[3] end
  if token == "sel" then local c = th.prism and mix(th.bg, acc, .2) or mix(th.btn, acc, .22); return c[1], c[2], c[3] end
  if token == "onAccent" then if th.onAccent then return th.onAccent[1], th.onAccent[2], th.onAccent[3] end return .1, .06, .08 end
  if th[token] and (token == "good" or token == "warn" or token == "bad") then local c = th[token]; return c[1], c[2], c[3] end
  if token == "good" or token == "warn" or token == "bad" then   -- one set of status colours (dark pages / light themes)
    local c = ({ good = th.light and { .1, .45, .27 } or { .44, .83, .63 }, warn = th.light and { .62, .33, 0 } or { 1, .71, .34 }, bad = th.light and { .7, .13, .13 } or { 1, .45, .45 } })[token]; return c[1], c[2], c[3]
  end
  if token == "rule" then local c = th.rule or th.line; return c[1], c[2], c[3] end
  local c = th[token] or th[({ soft = "text", muted = "dim", field = "btn", canvas = "bg" })[token] or "text"] or th.text
  return c[1], c[2], c[3]
end

-- painters: weak table object -> function(object)
local watch = setmetatable({}, { __mode = "k" })
function T.Watch(obj, fn) watch[obj] = fn; fn(obj) end
function T.Fill(tex, token, alpha) T.Watch(tex, function(t) local r, g, b = T.C(token); t:SetColorTexture(r, g, b, alpha or 1) end) end
function T.Text(fs, token) T.Watch(fs, function(t) local r, g, b = T.C(token); if t.SetTextColor then t:SetTextColor(r, g, b) end if ns.Fonts and ns.Fonts.Skin then pcall(ns.Fonts.Skin, t) end end) end   -- the colour, and the Prism font while Prism is on (a font problem never stops the painting)
function T.Refresh()
  for obj, fn in pairs(watch) do pcall(fn, obj) end
  if ns.Fonts and ns.Fonts.SkinAll then pcall(ns.Fonts.SkinAll) end     -- text that was not made with T.Text (Prism fonts on or off)
end

-- Prism brings its own pink: picking it while the accent is the class colour (the default) moves the accent to the theme's colour; any other accent stays
function T.SetTheme(key)
  if not byKey[key] then return end
  db().theme = key
  if byKey[key].accent and (db().accent == nil or db().accent == "class") then db().accent = "theme" end
  T.Refresh()
  for _, w in ipairs(ns.Window and ns.Window.all or {}) do if w.Apply and w:IsShown() and not w.dragging then pcall(w.Apply, w) end end      -- the title bar and the insets differ per theme
end

-- ---------- area colours ----------
-- T.Area(key) -> the Prism colours of an area (fg, chip, tile, edge) while Prism is on, else nil
function T.Area(key) local p = T.Prism(); return p and key and p.areas[key] or nil end
-- T.AreaMix(area, k, fg): an area colour mixed into the background by k (0 = background, 1 = full colour), the way every page tints its cards.
-- Prism snaps k to the mock-up's own colours: about 0.08 = the card fill, 0.2-0.35 = the hairline, 0.45 = the icon chip, more = towards the full colour.
-- fg = the area's colour for areas Prism has no row for. Returns r, g, b.
local function lerp(a, b, k) return a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k end
function T.AreaMix(key, k, fg)
  local p = T.Prism()
  if not p then local base = T.Theme().panel; fg = fg or { T.C("accent") }; return lerp(base, fg, k) end
  local a = p.areas[key]
  if not a then
    fg = fg or p.accent
    a = { fg = fg, tile = { lerp(p.bg, fg, .08) }, edge = { lerp(p.bg, fg, .2) }, chip = { lerp(p.bg, fg, .18) } }
  end
  if k <= .05 then return lerp(p.bg, a.tile, k / .05 * .6)
  elseif k <= .12 then return a.tile[1], a.tile[2], a.tile[3]
  elseif k <= .2 then return a.chip[1], a.chip[2], a.chip[3]
  elseif k <= .35 then return a.edge[1], a.edge[2], a.edge[3]
  elseif k <= .55 then return a.chip[1], a.chip[2], a.chip[3]
  end
  return lerp(a.edge, a.fg, (k - .55) / .45)
end
function T.SetAccent(key) if accByKey[key] then db().accent = key; T.Refresh() end end

ns.Feature("look", { label = "Themes and looks", ready = true })
ns.Mark("Core/Theme")

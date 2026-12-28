-- Core/Fonts: the fonts that ship with Mentor (Media\Fonts: Nunito Sans Regular/SemiBold/Bold and Outfit SemiBold/Bold, SIL Open Font License,
-- licence texts beside them) and the Prism text styles. F.Set(fs, role, size) puts one on a text and falls back to the game's own font when a file
-- does not load (SetFont returns false, or the text has no font after it), so a text is never left blank. F.Skin / F.SkinTree give the text of a
-- Mentor window the Prism fonts while the Prism theme is on and put the game font back when you leave it.
local _, ns = ...
local F = {}
ns.Fonts = F

local DIR = "Interface\\AddOns\\AzerothMentor5\\Media\\Fonts\\"
F.dir = DIR
F.files = {
  body = DIR .. "NunitoSans-Regular.ttf",      -- Nunito Sans 400: body text, sub lines
  semi = DIR .. "NunitoSans-SemiBold.ttf",     -- Nunito Sans 600: menu, labels
  bold = DIR .. "NunitoSans-Bold.ttf",         -- Nunito Sans 700: tile names, counts, buttons, pills
  head = DIR .. "Outfit-SemiBold.ttf",         -- Outfit 600: window titles, card titles, the greeting
  headBold = DIR .. "Outfit-Bold.ttf",         -- Outfit 700: big numbers
}
F.names = { body = "Nunito Sans", semi = "Nunito Sans SemiBold", bold = "Nunito Sans Bold", head = "Outfit SemiBold", headBold = "Outfit Bold" }
F.bad = {}          -- files that failed to load on this client: never tried again, the game font is used instead

local function fallback() return _G.STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF" end
F.Fallback = fallback

-- put a font on a text (FontString or EditBox). role = a key of F.files or a file path. Returns true when the Mentor font took, false on the fallback.
function F.Set(fs, role, size, flags)
  if not (fs and fs.SetFont) then return false end
  local path = F.files[role] or role
  size, flags = tonumber(size) or 12, flags or ""
  if type(path) == "string" and not F.bad[path] then
    local ok, res = pcall(fs.SetFont, fs, path, size, flags)
    if ok and res == true then return true end                               -- clients that answer: true = the file loaded
    if ok and res == nil then                                                -- clients that do not answer: the text must now carry this file
      local p = fs.GetFont and fs:GetFont()
      local function norm(x) return tostring(x):lower():gsub("/", "\\") end
      if p ~= nil and norm(p) == norm(path) then return true end
    end
    F.bad[path] = true
  end
  if not pcall(fs.SetFont, fs, fallback(), size, flags) or not (fs.GetFont and fs:GetFont()) then      -- never leave a text without a font ("Font not set")
    if fs.SetFontObject and _G.GameFontHighlight then pcall(fs.SetFontObject, fs, _G.GameFontHighlight) end
  end
  return false
end

-- check every file once (after login): a missing or broken file is marked bad so nothing ever shows blank text
function F.Check()
  if F.checked or not _G.CreateFrame then return F.bad end
  F.checked = true
  local holder = CreateFrame("Frame", nil, _G.UIParent); holder:Hide()
  local fs = holder:CreateFontString(nil, "OVERLAY")
  for _, path in pairs(F.files) do F.Set(fs, path, 12, "") end
  return F.bad
end

-- LibSharedMedia (when another addon brings it): the fonts become pickable in other addons too. Optional, nothing needs it.
function F.RegisterLSM()
  local LS = _G.LibStub
  local lsm = LS and LS.GetLibrary and LS:GetLibrary("LibSharedMedia-3.0", true)
  if not (lsm and lsm.Register) then return false end
  for role, path in pairs(F.files) do if not F.bad[path] then pcall(lsm.Register, lsm, "font", F.names[role], path) end end
  return true
end

-- ---------- the Prism text styles ----------
-- The game's text templates become the mock-up's styles (CSS: body 12-13 px Nunito Sans, headings Outfit 600 14-16 px, counts and buttons 700).
local STYLE = {
  GameFontNormalHuge = { "head", 20 }, GameFontHighlightHuge = { "head", 20 }, GameFontNormalHuge2 = { "head", 24 },
  GameFontNormalLarge = { "head", 16 }, GameFontHighlightLarge = { "head", 16 }, GameFontDisableLarge = { "head", 16 },
  GameFontNormalMed3 = { "head", 15 }, GameFontHighlightMedium = { "head", 15 }, GameFontNormalMed2 = { "head", 15 },
  GameFontNormal = { "head", 14 }, GameFontHighlight = { "body", 13 }, GameFontDisable = { "body", 13 }, GameFontWhite = { "body", 13 }, GameFontRed = { "body", 13 }, GameFontGreen = { "body", 13 },
  GameFontNormalSmall = { "bold", 12 }, GameFontHighlightSmall = { "semi", 12 }, GameFontDisableSmall = { "body", 12 }, GameFontWhiteSmall = { "semi", 12 },
  GameFontRedSmall = { "semi", 12 }, GameFontGreenSmall = { "semi", 12 }, GameFontHighlightSmallLeft = { "semi", 12 }, GameFontNormalSmallLeft = { "bold", 12 },
  GameFontNormalTiny = { "bold", 11 }, GameFontHighlightExtraSmall = { "semi", 11 }, GameFontDisableTiny = { "body", 11 },
  ChatFontNormal = { "body", 13 }, ChatFontSmall = { "body", 12 }, NumberFontNormal = { "bold", 12 }, NumberFontNormalSmall = { "bold", 11 },
  GameTooltipHeaderText = { "head", 15 }, GameTooltipText = { "body", 13 }, GameTooltipTextSmall = { "body", 12 },
}
F.STYLE = STYLE
-- explicit roles a piece of code can give its text (fs.am5role): the mock-up's named styles
F.ROLES = {
  title = { "head", 14 }, cardTitle = { "head", 15 }, hello = { "head", 16 }, heroTitle = { "head", 18 }, big = { "head", 18 }, bigNum = { "headBold", 18 },
  btn = { "bold", 12 }, nav = { "semi", 12 }, tileName = { "bold", 12 }, value = { "bold", 13 }, label = { "semi", 13 }, sub = { "body", 12 }, small = { "bold", 11 },
  navTab = { "semi", 11 }, heroName = { "headBold", 24 }, ringNum = { "headBold", 22 }, statL = { "body", 11 }, statV = { "headBold", 16 },
  pill = { "bold", 11 }, count = { "bold", 12 }, body = { "body", 13 }, edit = { "body", 13 },
}
-- the Prism style of a text: (role, size); nil = leave it (fs.am5keep = the code picked its own font)
function F.StyleOf(fs, orig)
  if fs.am5keep then return nil end
  local r = fs.am5role and F.ROLES[fs.am5role]
  if r then return r[1], r[2] end
  local fo = fs.GetFontObject and fs:GetFontObject()
  local nm = fo and fo.GetName and fo:GetName()
  local st = nm and STYLE[nm]
  local sz = orig and tonumber(orig[2]) or 12
  if st then
    local _, fsz = fo:GetFont()
    fsz = tonumber(fsz)
    if not fsz or math.abs(fsz - sz) < .6 then return st[1], st[2] end      -- still the template's size: the template's Prism style
  end
  -- a size the code set itself: keep the size, pick the face by it
  if sz >= 14 then return "head", sz end
  return "semi", sz
end

local function prismOn() return ns.Theme and ns.Theme.Prism and ns.Theme.Prism() ~= nil end
F.On = prismOn
-- the font a text should have now (Window buttons ask this before they shrink a label to fit): face, size, flags
function F.Base(fs, face0, size0, flags0)
  if prismOn() and fs and fs.am5f0 and fs.am5pf then local s = fs.am5pf; return s[1], s[2], s[3] end
  return face0, size0, flags0
end

-- the Look window's font and text size, on top of whatever the text has (Prism or the game's own). The text's own font and size are kept
-- (fs.am5u) so a change shows at once on every open window and going back to the defaults puts them back.
local function userLook() local d = _G.AzerothMentor5DB; local l = d and d.look; return l and l.font, l and tonumber(l.tsize) end
local function undoUser(fs)
  local u = fs.am5u; if not u then return end
  local p, s = fs:GetFont()
  if p == u[4] and s == u[5] then pcall(fs.SetFont, fs, u[1], u[2], u[3]) end
  fs.am5u = nil
end
local function applyUser(fs)
  local ft, pc = userLook()
  if fs.am5tip then pc = nil end      -- tooltip lines: the font only, never the text size (the game rebuilds them on every show, a scale on top shrank them)
  if not ft and (not pc or pc == 100) then return end
  local p, s, fl = fs:GetFont(); if not p then return end
  fs.am5u = { p, s, fl }
  if pcall(fs.SetFont, fs, ft or p, math.max(6, math.floor((s or 12) * ((pc or 100) / 100) + .5)), fl or "") then
    local p2, s2 = fs:GetFont(); fs.am5u[4], fs.am5u[5] = p2, s2
    if not p2 then pcall(fs.SetFont, fs, p, s, fl or ""); fs.am5u = nil end
  else fs.am5u = nil end
end
local skinCore
-- give one text the Prism font (Prism on) or its own font back (Prism off)
function F.Skin(fs)
  if not (fs and fs.GetFont and fs.SetFont) then return end
  undoUser(fs); skinCore(fs); applyUser(fs)
end
function skinCore(fs)
  if not (fs and fs.GetFont and fs.SetFont) then return end
  local p, s, fl = fs:GetFont()
  if prismOn() then
    if fs.am5keep then return end
    if not fs.am5f0 or p ~= fs.am5fp then fs.am5f0 = { p, s, fl } end    -- first time, or the code changed the font since: that is the text's own font now
    local role, size = F.StyleOf(fs, fs.am5f0)
    if not role then return end
    local flags = fs.am5f0[3] or ""
    F.Set(fs, role, size, flags)
    fs.am5fp = fs:GetFont(); fs.am5pf = { fs.am5fp, size, flags }
  elseif fs.am5f0 then
    local o = fs.am5f0
    if p == fs.am5fp and o[1] then pcall(fs.SetFont, fs, o[1], o[2] or 12, o[3] or "") end
    fs.am5f0, fs.am5fp, fs.am5pf = nil, nil, nil
  end
end

-- every text under a frame (regions and child frames, a few levels deep). Protected frames are skipped in combat.
local function walk(fr, depth)
  if type(fr) ~= "table" then return end
  if fr.am5noskin then return end
  local combat = _G.InCombatLockdown and _G.InCombatLockdown()
  if combat and fr.IsProtected and fr:IsProtected() then return end
  local ot = fr.GetObjectType and fr:GetObjectType()
  if ot == "EditBox" then if not fr.am5role then fr.am5role = "edit" end F.Skin(fr) end
  if fr.GetRegions then
    for _, r in ipairs({ fr:GetRegions() }) do if r.GetObjectType and r:GetObjectType() == "FontString" then F.Skin(r) end end
  end
  if depth > 0 and fr.GetChildren then for _, c in ipairs({ fr:GetChildren() }) do walk(c, depth - 1) end end
end
function F.SkinTree(fr, depth) local ok = pcall(walk, fr, depth or 14); return ok end
-- every Mentor window (Theme switch): open ones now, the others when they next open
function F.SkinAll()
  local W = ns.Window
  for _, f in ipairs(W and W.all or {}) do if f.IsShown and f:IsShown() then F.SkinTree(f) else f.am5skinLater = true end end
  for _, fr in ipairs(F.roots or {}) do F.SkinTree(fr) end
end
F.roots = {}       -- frames that are not Mentor windows but carry Mentor text (the dock, the bags window adds itself)
function F.AddRoot(fr) if fr then F.roots[#F.roots + 1] = fr end end

if ns.Ev and ns.Ev.On then
  ns.Ev.On("PLAYER_LOGIN", "fonts", function() F.Check(); F.RegisterLSM() end)
end
ns.Mark("Core/Fonts")

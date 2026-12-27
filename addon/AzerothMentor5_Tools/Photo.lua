-- Photo mode (Dev tools): an overlay for screenshots you send for comparison. It draws a grid in UI units with numbers, rulers along the edges, a 100 x 100 and a 200 x 50 test box,
-- text-size samples, the theme colours, and a header with the version, scene, screen size in pixels and UI scale, so a screenshot shows the real size of everything in it.
-- Scenes: "Next" opens the next module's live preview (the same drawing the settings pages use), so one scene is one thing to look at. Nothing runs while it is closed.
--   /am5 photo            open or close            /am5 photo next | prev | <number> | list | live (the real windows in batches)
local ns = AzerothMentor5NS
local P = {}
ns.Photo = P
local root, bar, header, grid, state
local scenes, idx = nil, 0
local extra = {}      -- frames the scenes make themselves; hidden when the scene changes
state = { step = 100, dark = 0, hidden = false }
local function hex(r, g, b) return ("%02x%02x%02x"):format(math.floor((r or 0) * 255 + .5), math.floor((g or 0) * 255 + .5), math.floor((b or 0) * 255 + .5)) end
local function line(parent, x, y, w, h, r, g, b, a, layer)
  local t = parent:CreateTexture(nil, layer or "ARTWORK"); t:SetColorTexture(r, g, b, a or 1); t:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y); t:SetSize(w, h); return t
end
local function label(parent, x, y, txt, size, r, g, b, just)
  local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  local f, _, fl = fs:GetFont(); if f then pcall(fs.SetFont, fs, f, size or 10, fl or "OUTLINE") end
  fs:SetPoint(just or "TOPLEFT", parent, just or "TOPLEFT", x, -y); fs:SetText(txt or ""); fs:SetTextColor(r or 1, g or 1, b or 1); return fs
end
local function screen()
  local w, h = UIParent:GetWidth(), UIParent:GetHeight()
  local s = UIParent:GetEffectiveScale() or 1
  return math.floor(w + .5), math.floor(h + .5), s
end
local function buildScenes()
  scenes = { { "Core window", function() if ns.Shell and ns.Shell.Show then ns.Shell.Show() end end } }
  for _, key in ipairs(ns.Modules and ns.Modules.list or {}) do
    local m = ns.Modules.Get(key)
    if type(m) == "table" and type(m.preview) == "function" then scenes[#scenes + 1] = { "Preview: " .. key, m.preview } end
  end
  scenes[#scenes + 1] = { "Dock", function() if ns.Dock and ns.Dock.ShowDock then ns.Dock.ShowDock() end end }
  scenes[#scenes + 1] = { "Metrics: fonts and text widths", function() P.Metrics() end }
  for _, key in ipairs({ "unittip", "items" }) do
    local m = ns.Modules and ns.Modules.Get(key)
    if type(m) == "table" and type(m.preview) == "function" then scenes[#scenes + 1] = { "Compare: " .. key .. " (real tooltip left, preview right)", function() P.Compare(key, m.preview) end } end
  end
end
function P.Scenes() if not scenes then buildScenes() end return scenes end
local liveText
function P.Header()
  if not header then return end
  local w, h, s = screen()
  local cls = "?"; if UnitClass then local _, c = UnitClass("player"); cls = c or "?" end
  local th = ns.Theme and ns.Theme.Theme and ns.Theme.Theme() or {}
  local sc = P.Scenes()
  if state.live and liveText then
    header:SetText(("Azeroth Mentor %s   |   %s   |   screen %d x %d px   |   UI %d x %d units, scale %.2f   |   %s   |   theme %s   |   %s"):format(tostring(ns.version), liveText, math.floor(w * s + .5), math.floor(h * s + .5), w, h, s, tostring(cls), tostring((th and th.key) or "?"), date("%H:%M:%S")))
    return
  end
  header:SetText(("Azeroth Mentor %s   |   scene %d/%d: %s   |   screen %d x %d px   |   UI %d x %d units, scale %.2f   |   %s   |   theme %s   |   %s"):format(
    tostring(ns.version), idx, #sc, idx > 0 and sc[idx][1] or "(none)", math.floor(w * s + .5), math.floor(h * s + .5), w, h, s, tostring(cls), tostring(th.key or "?"), date("%H:%M:%S")))
end
local function drawGrid()
  if grid then grid:Hide(); grid:SetParent(nil); grid = nil end
  local w, h, s = screen()
  grid = CreateFrame("Frame", nil, root); grid:SetAllPoints(root)
  local px = 1 / (s > 0 and s or 1)        -- one physical pixel, in UI units
  local step = state.step
  if step > 0 then
    for x = step, w - 1, step do line(grid, x, 0, px, h, 1, 1, 1, .22); label(grid, x + 2, 2, tostring(x), 9, .9, .9, .5) end
    for y = step, h - 1, step do line(grid, 0, y, w, px, 1, 1, 1, .22); label(grid, 2, y + 1, tostring(y), 9, .9, .9, .5) end
  end
  -- rulers: a tick every 10 units, a taller one every 50, along the top and the left edge
  for x = 0, w, 10 do local big = x % 50 == 0; line(grid, x, 0, px, big and 14 or 7, 1, .85, .2, .9) end
  for y = 0, h, 10 do local big = y % 50 == 0; line(grid, 0, y, big and 14 or 7, px, 1, .85, .2, .9) end
  -- test boxes with known sizes (the screenshot shows how big they came out)
  local ox, oy = math.floor(w / 2 - 330), 52
  line(grid, ox, oy, 100, 100, 0, 0, 0, .6, "BACKGROUND")
  for _, e in ipairs({ { 0, 0, 100, px }, { 0, 100 - px, 100, px }, { 0, 0, px, 100 }, { 100 - px, 0, px, 100 } }) do line(grid, ox + e[1], oy + e[2], e[3], e[4], 1, 1, 1, 1) end
  label(grid, ox + 6, oy + 42, "100 x 100\nunits", 10)
  line(grid, ox + 112, oy, 200, 50, 0, 0, 0, .6, "BACKGROUND")
  for _, e in ipairs({ { 0, 0, 200, px }, { 0, 50 - px, 200, px }, { 0, 0, px, 50 }, { 200 - px, 0, px, 50 } }) do line(grid, ox + 112 + e[1], oy + e[2], e[3], e[4], 1, 1, 1, 1) end
  label(grid, ox + 118, oy + 18, "200 x 50 units", 10)
  -- text sizes
  local ty = oy + 58
  line(grid, ox + 112, ty, 200, 52, 0, 0, 0, .6, "BACKGROUND")
  local x2 = ox + 118
  for _, sz in ipairs({ 8, 10, 12, 14, 16 }) do local fs = label(grid, x2, ty + 6, tostring(sz) .. "pt", sz, 1, 1, 1); x2 = x2 + 38 end
  -- theme colours with their values
  local sx = ox + 330
  local k = 0
  for _, tok in ipairs({ "bg", "panel", "inset", "btn", "line", "text", "accent", "head" }) do
    local ok, r, g, b = pcall(ns.Theme.C, tok)
    if ok and tonumber(r) then
      line(grid, sx + k * 54, oy, 50, 36, r, g, b, 1, "ARTWORK")
      label(grid, sx + k * 54, oy + 38, tok .. "\n#" .. hex(r, g, b), 9)
      k = k + 1
    end
  end
  P.Header()
end
local function applyDark()
  if not root then return end
  root.dark:SetColorTexture(0, 0, 0, state.dark)
end
local function build()
  if root then return end
  root = CreateFrame("Frame", "AzerothMentor5Photo", UIParent)
  root:SetAllPoints(UIParent); root:SetFrameStrata("MEDIUM"); root:EnableMouse(false)
  root.dark = root:CreateTexture(nil, "BACKGROUND"); root.dark:SetAllPoints(root)
  header = label(root, 0, 2, "", 10, 1, 1, .6, "TOP")
  header:SetPoint("TOP", root, "TOP", 0, -20)
  bar = CreateFrame("Frame", "AzerothMentor5PhotoBar", UIParent)
  bar:SetSize(560, 34); bar:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 330); bar:SetFrameStrata("DIALOG"); bar:EnableMouse(true)
  bar.bg = bar:CreateTexture(nil, "BACKGROUND"); bar.bg:SetAllPoints(); bar.bg:SetColorTexture(0, 0, 0, .8)
  local W = ns.Window
  local function btn(txt, x, w, fn) local b = W.Button(bar, txt, fn, w, 24); b:SetPoint("LEFT", bar, "LEFT", x, 0); return b end
  btn("Prev", 6, 50, function() P.Step(-1) end)
  btn("Next", 60, 50, function() P.Step(1) end)
  btn("Grid", 114, 50, function() state.step = state.step == 100 and 50 or (state.step == 50 and 0 or 100); drawGrid() end)
  btn("Darken", 168, 60, function() state.dark = (state.dark == 0 and .35) or (state.dark < .5 and .65) or 0; applyDark() end)
  btn("Hide buttons", 232, 90, function() P.HideBar() end)
  btn("Close", 326, 50, function() P.Close() end)
  bar.hint = label(bar, 384, 10, "Hide buttons, then take your screenshot.\n/am5 photo brings them back.", 9, .8, .8, .8)
  bar:SetScript("OnHide", function() if root and not state.hidden then root:Hide() end end)
  if _G.UISpecialFrames then table.insert(_G.UISpecialFrames, "AzerothMentor5PhotoBar") end
end

-- ---------- reference scenes: what the game really measures, so a screenshot carries the numbers ----------
local function panel(w, h)
  local f = CreateFrame("Frame", nil, UIParent); f:SetFrameStrata("HIGH"); f:SetSize(w, h)
  local bg = f:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0, 0, 0, .85)
  extra[#extra + 1] = f; return f
end
local function plain(v) return (tostring(v):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "[icon]")) end
-- Metrics: for each game font, its file, size and the width in UI units of a few fixed strings. The renderer in my test setup draws text with these exact numbers.
function P.Metrics()
  local f = panel(900, 330); f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 40, -160); f:Show()
  local probe = f:CreateFontString(nil, "OVERLAY")
  local strs = { "Cape of the Brotherhood", "Health seen:", "0123456789", "Azeroth Mentor", "WWWWWWWWWW", "iiiiiiiiii" }
  local out = { "Font metrics (UI units). Columns: font | file size flags | line height | width of: " .. table.concat(strs, " / ") }
  for _, name in ipairs({ "GameTooltipHeaderText", "GameTooltipText", "GameTooltipTextSmall", "GameFontHighlightSmall", "GameFontNormalSmall", "GameFontHighlight", "GameFontNormal", "GameFontNormalLarge", "SystemFont_Shadow_Med1" }) do
    local o = _G[name]
    if o then
      probe:SetFontObject(o)
      local file, size, flags = probe:GetFont()
      local row = { name, "|", tostring(file):gsub("^.*\\", ""), tostring(size), tostring(flags or "") }
      probe:SetText("Ag"); row[#row + 1] = "| h=" .. ("%.1f"):format(tonumber(probe:GetStringHeight()) or 0)
      for _, t in ipairs(strs) do probe:SetText(t); row[#row + 1] = ("%.1f"):format(tonumber(probe:GetStringWidth()) or 0) end
      out[#out + 1] = table.concat(row, " ")
    end
  end
  local w, h, sc = screen()
  out[#out + 1] = ("UI %d x %d units, scale %.3f, screen %d x %d px"):format(w, h, sc, math.floor(w * sc + .5), math.floor(h * sc + .5))
  local fs = label(f, 10, 10, table.concat(out, "\n\n"), 10, 1, 1, 1); fs:SetWidth(880); fs:SetJustifyH("LEFT")
  P.metricsText = table.concat(out, "\n")
end
-- Compare: the real game tooltip beside the preview, with both measured. The numbers are printed on screen so one screenshot is the whole comparison.
local REAL = {
  unittip = function(GT) local u = (UnitExists and UnitExists("target")) and "target" or "player"; GT:SetUnit(u); return "unit " .. u end,
  items = function(GT) for _, slot in ipairs({ 16, 1, 5, 13, 3 }) do if GetInventoryItemLink and GetInventoryItemLink("player", slot) then GT:SetInventoryItem("player", slot); return "slot " .. slot end end return "no item worn" end,
}
function P.Compare(key, previewFn)
  pcall(previewFn)
  local pw = ns.Preview and ns.Preview.win
  local GT = _G.GameTooltip; local what = "?"
  if GT and REAL[key] and pw then
    GT:SetOwner(UIParent, "ANCHOR_NONE"); GT:ClearAllPoints(); GT:SetPoint("TOPRIGHT", pw, "TOPLEFT", -24, -40)
    local ok, r = pcall(REAL[key], GT); what = ok and r or ("error " .. tostring(r)); GT:Show()
  end
  local rows = {}
  if GT then
    local function fontOf(n) local fs = _G[n]; if fs and fs.GetFont then local _, sz = fs:GetFont(); return tonumber(sz) or 0 end return 0 end
    rows[#rows + 1] = ("REAL (%s): %d lines, %.1f x %.1f units, line 1 font %s, line 2 font %s"):format(what, GT:NumLines() or 0, GT:GetWidth() or 0, GT:GetHeight() or 0, fontOf("GameTooltipTextLeft1"), fontOf("GameTooltipTextLeft2"))
    for i = 1, math.min(GT:NumLines() or 0, 22) do
      local l, r = _G["GameTooltipTextLeft" .. i], _G["GameTooltipTextRight" .. i]
      local lt = l and l:GetText(); local rt = r and r:GetText()
      if type(lt) == "string" and not (ns.Api and ns.Api.IsSecret and ns.Api.IsSecret(lt)) then rows[#rows + 1] = ("  %2d  h=%.1f  w=%.1f  %s%s"):format(i, tonumber(l:GetStringHeight()) or 0, tonumber(l:GetStringWidth()) or 0, plain(lt), (type(rt) == "string" and rt ~= "") and ("   |   " .. plain(rt)) or "") end
    end
  end
  if pw then
    local b = pw.body; local n, first = 0, {}
    local pool = ns.Preview.win.pool; if pool then for _, fs in ipairs(pool.fs) do if fs:IsShown() then n = n + 1; if #first < 2 then local _, sz = fs:GetFont(); first[#first + 1] = tostring(tonumber(sz) or 0) end end end end
    rows[#rows + 1] = ("PREVIEW: %d text lines, content %.1f x %.1f units, window %.1f x %.1f, line 1 font %s, line 2 font %s"):format(n, pw.maxW or 0, pw.maxH or 0, pw:GetWidth() or 0, pw:GetHeight() or 0, first[1] or "?", first[2] or "?")
  end
  local f = panel(1000, 20 + 14 * #rows); f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 40, 430); f:Show()
  local fs = label(f, 8, 8, table.concat(rows, "\n"), 10, 1, 1, 1); fs:SetWidth(980); fs:SetJustifyH("LEFT")
  P.compareText = table.concat(rows, "\n")
end

-- ---------- live batches: the real windows, opened a few at a time, side by side and labelled, so one screenshot shows each of them as it is ----------
-- /am5 photo live  opens batch 1;  Next / Prev (or /am5 photo next | prev) walk the batches. Each batch hides the last one's windows first.
local OPENERS = {
  { "Core: Home", function() ns.Shell.Show("home") end, solo = true }, { "Core: Pinned", function() ns.Shell.Show("pinned") end, solo = true }, { "Core: Combat", function() ns.Shell.Show("combat") end, solo = true },
  { "Core: World", function() ns.Shell.Show("world") end, solo = true }, { "Core: Gear", function() ns.Shell.Show("gear") end, solo = true }, { "Core: Professions", function() ns.Shell.Show("profs") end, solo = true },
  { "Core: Me", function() ns.Shell.Show("me") end, solo = true }, { "Core: Learn", function() ns.Shell.Show("learn") end, solo = true }, { "Core: Tools", function() ns.Shell.Show("tools") end, solo = true },
  { "Core: Settings", function() ns.Shell.Show("settings") end, solo = true },
}
for _, c in ipairs({ "look", "devtools", "new", "errors", "soon", "places", "addons", "professions", "talents", "combat", "party", "keys", "bags", "guide", "overlap", "features", "setup", "showcase", "tour", "gold", "lab", "np", "ring", "layout", "spot" }) do
  OPENERS[#OPENERS + 1] = { "/am5 " .. c, function() if SlashCmdList and SlashCmdList["AM5"] then SlashCmdList["AM5"](c) end end }
end
OPENERS[#OPENERS + 1] = { "Mentor Mail", function() if ns.Load then ns.Load("win") end if ns.MailInbox then ns.MailInbox.Open() end end }
local live = { starts = {}, k = 0 }
local function shownSet() local s = {}; for _, w in ipairs(ns.Window and ns.Window.all or {}) do if w:IsShown() then s[w] = true end end return s end
local function hideScene()
  for _, e in ipairs(extra) do e:Hide() end
  if _G.GameTooltip then GameTooltip:Hide() end
  for _, w in ipairs(ns.Window and ns.Window.all or {}) do if w:IsShown() then w:Hide() end end
end
local function fillBatch(start)
  hideScene()
  local W, H = UIParent:GetWidth(), UIParent:GetHeight()
  local x, y, shelf, maxY = 16, 150, 0, H - 30
  local names, count, i = {}, 0, start
  while i <= #OPENERS do
    local op = OPENERS[i]
    if op.solo and count > 0 then break end
    local before = shownSet()
    pcall(op[2])
    local fresh = {}
    for w in pairs(shownSet()) do if not before[w] then fresh[#fresh + 1] = w end end
    if #fresh == 0 then i = i + 1                            -- it opened nothing new (a page of the core window that is already up, or a command with no window)
    else
      table.sort(fresh, function(a, b) return (a:GetName() or "") < (b:GetName() or "") end)
      local fit = true
      for _, w in ipairs(fresh) do
        local sc = w:GetScale() or 1; local ww, hh = (w:GetWidth() or 100) * sc, (w:GetHeight() or 100) * sc
        if x + ww > W - 8 then x = 16; y = y + shelf + 16; shelf = 0 end
        if y + hh > maxY and count > 0 then fit = false; break end
        w:ClearAllPoints(); w:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x / sc, -y / sc); w:Raise()
        local lab = label(root, x, y - 11, op[1], 9, 1, 1, .5); extra[#extra + 1] = lab
        x = x + ww + 14; shelf = math.max(shelf, hh); count = count + 1
      end
      if not fit then for _, w in ipairs(fresh) do w:Hide() end break end
      names[#names + 1] = op[1]; i = i + 1
      if op.solo then break end
    end
  end
  return i, names
end
function P.LiveGo(k)
  if not root then build() end
  if not root:IsShown() then P.Open() end
  state.live = true
  if k < 1 then k = 1 end
  local start = live.starts[k]
  if not start then k = live.k + 1; start = live.starts[k] end
  if not start or start > #OPENERS then k = 1; start = 1; live.starts = { [1] = 1 } end
  local nxt, names = fillBatch(start)
  live.k = k; live.starts[k + 1] = nxt
  liveText = ("live batch %d: %s"):format(k, #names > 0 and table.concat(names, ", ") or "(nothing opened)")
  P.Header()
end
function P.Step(d)
  if state.live then P.LiveGo(live.k + d) else P.Go(idx + d) end
end
function P.Go(i)
  local sc = P.Scenes(); if #sc == 0 then return end
  idx = ((i - 1) % #sc) + 1; state.live = false
  for _, e in ipairs(extra) do e:Hide() end
  if _G.GameTooltip then GameTooltip:Hide() end
  for _, w in ipairs(ns.Window and ns.Window.all or {}) do if w:IsShown() then w:Hide() end end      -- every Mentor window of the last scene, so a screenshot shows one scene
  local ok, e = pcall(sc[idx][2]); if not ok then ns.Err("photo scene " .. tostring(sc[idx][1]), e) end
  P.Header()
end
function P.HideBar() state.hidden = true; if bar then bar:Hide() end end
function P.Open()
  build(); state.hidden = false
  root:Show(); bar:Show(); applyDark(); drawGrid()
end
function P.Close() state.hidden = false; if bar then bar:Hide() end if root then root:Hide() end end
function P.Toggle()
  if root and root:IsShown() then
    if state.hidden then state.hidden = false; bar:Show() else P.Close() end
  else P.Open() end
end
function P.Command(arg)
  arg = (arg or ""):lower()
  if arg == "check" then if ns.RenderCheck then ns.RenderCheck.Toggle() end
  elseif arg == "capture" then if ns.Capture then ns.Capture.Run() end
  elseif arg == "shots" then ns.Shots.Start()
  elseif arg == "live" then P.LiveGo(1)
  elseif arg == "next" then if not (root and root:IsShown()) then P.Open() end P.Step(1)
  elseif arg == "prev" then if not (root and root:IsShown()) then P.Open() end P.Step(-1)
  elseif tonumber(arg) then if not (root and root:IsShown()) then P.Open() end P.Go(tonumber(arg))
  elseif arg == "list" then local o = {}; for i, s in ipairs(P.Scenes()) do o[#o + 1] = i .. "  " .. s[1] end ns.TestWin.Copy(table.concat(o, "\n"))
  else P.Toggle() end
end
ns.Mark("Tools/Photo")

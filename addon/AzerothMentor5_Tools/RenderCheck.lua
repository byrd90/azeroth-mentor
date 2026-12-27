-- Render check (Dev): one window with known sizes, fonts, shapes, buttons, tab icons and bars. The same window is drawn by Claude's test renderer before it is
-- shown here; if the two screenshots look the same, a new window that looks right in the renderer will look right in the game. Open: /am5 photo check
local ns = AzerothMentorNS_Guard or AzerothMentor5NS
local RC = {}
ns.RenderCheck = RC
local W = ns.Window
local FD = "Interface\\AddOns\\AzerothMentor5\\Media\\Fonts\\"
local win

local function fs(parent, x, y, str, font, size, r, g, b, w, just)
  local t = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  if font and size then t:SetFont(font, size, "") end
  t:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y); t:SetTextColor(r or .92, g or .93, b or .96)
  if w then t:SetWidth(w); t:SetJustifyH(just or "LEFT"); t:SetWordWrap(true) else t:SetWordWrap(false) end
  t:SetText(str); return t
end
local later = {}      -- measured lines re-measured a moment after they were made (the game can report a stale width right after SetFont)
local function settle(t, lab, fmt)
  later[#later + 1] = function() if lab and lab.SetText then lab:SetText(fmt(tonumber(t:GetStringWidth()) or 0, tonumber(t:GetStringHeight()) or 0)) end end
end
local function box(parent, x, y, w, h, r, g, b, a, kind)
  local t = kind and W.RTex(parent, "ARTWORK", nil, kind) or parent:CreateTexture(nil, "ARTWORK")
  t:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y); t:SetSize(w, h); t:SetColorTexture(r, g, b, a or 1); return t
end
local function head(parent, y, str) fs(parent, 0, y, str:upper(), FD .. "Outfit-SemiBold.ttf", 11, .95, .6, .8); box(parent, 0, y + 15, 620, 1, .3, .3, .4, 1); return y + 20 end

function RC.Open()
  if not win then
    later = {}
    win = W.New({ key = "rendercheck", title = "Render check", w = 652, h = 700 })
    local b = win.body
    local y = 6
    -- 1: text in the fonts Mentor ships, and the measured width of each line (the number printed after it is what the game measured)
    y = head(b, y, "Text and measured width")
    local sample = "Cape of the Brotherhood"
    for _, sz in ipairs({ 8, 10, 11, 12, 14, 16, 20 }) do
      local t = fs(b, 0, y, sample, FD .. "NunitoSans-Regular.ttf", sz)
      local w = tonumber(t:GetStringWidth()) or 0
      local h0 = tonumber(t:GetStringHeight()) or 0
      local lab = fs(b, 250, y + 2, ("Nunito %d: width %.1f  height %.1f"):format(sz, w, h0), FD .. "NunitoSans-Regular.ttf", 10, .6, .64, .7)
      settle(t, lab, function(w2, h2) return ("Nunito %d: first %.1f x %.1f, settled %.1f x %.1f"):format(sz, w, h0, w2, h2) end)
      box(b, 450, y + 3, math.max(1, w / 2), 2, .5, .7, 1, 1)      -- a bar half as long as the measured width
      y = y + sz + 5
    end
    for _, sz in ipairs({ 12, 14, 16 }) do
      local t = fs(b, 0, y, sample, FD .. "Outfit-SemiBold.ttf", sz)
      local w0 = tonumber(t:GetStringWidth()) or 0
      local lab = fs(b, 250, y + 2, ("Outfit %d: width %.1f"):format(sz, w0), FD .. "NunitoSans-Regular.ttf", 10, .6, .64, .7)
      settle(t, lab, function(w2) return ("Outfit %d: first %.1f, settled %.1f"):format(sz, w0, w2) end)
      y = y + sz + 5
    end
    for _, sz in ipairs({ 12, 14 }) do
      local t = fs(b, 0, y, sample, "Fonts\\FRIZQT__.TTF", sz)
      local w0 = tonumber(t:GetStringWidth()) or 0
      local lab = fs(b, 250, y + 2, ("Game font %d: width %.1f"):format(sz, w0), FD .. "NunitoSans-Regular.ttf", 10, .6, .64, .7)
      settle(t, lab, function(w2) return ("Game font %d: first %.1f, settled %.1f"):format(sz, w0, w2) end)
      y = y + sz + 5
    end
    y = y + 4
    -- 2: shapes
    y = head(b, y, "Shapes and lines")
    box(b, 0, y, 20, 20, 1, .4, .4); box(b, 28, y, 40, 20, .4, 1, .4); box(b, 76, y, 80, 20, .4, .6, 1)
    box(b, 170, y, 100, 36, .105, .11, .15, 1, "card"); box(b, 280, y, 60, 24, .105, .11, .15, 1, "card"); box(b, 350, y, 24, 24, .105, .11, .15, 1, "card")
    box(b, 390, y + 2, 100, 1, 1, 1, 1); box(b, 390, y + 8, 100, 2, 1, 1, 1); box(b, 390, y + 16, 100, 3, 1, 1, 1)
    fs(b, 500, y, "1, 2, 3 px lines", FD .. "NunitoSans-Regular.ttf", 10, .6, .64, .7)
    y = y + 44
    -- 3: buttons and tabs with pictures
    y = head(b, y, "Buttons and tabs with icons")
    local bx = 0
    for _, e in ipairs({ { "Copy", 60 }, { "Target", 90 }, { "Sort: Peak", 120 }, { "A longer button label", 120 } }) do
      local btn = W.Button(b, e[1], function() end, e[2], 22); btn:SetPoint("TOPLEFT", b, "TOPLEFT", bx, -y); bx = bx + e[2] + 6
    end
    y = y + 30
    bx = 0
    for i, e in ipairs({ { "Summary", "INV_Misc_Note_06" }, { "Details", "INV_Misc_Map_01" }, { "PvP", "INV_BannerPVP_01" }, { "Skills", "INV_Misc_Gear_01" }, { "Dungeons", "INV_Misc_Key_03" }, { "Compare", "Ability_DualWield" } }) do
      local tw = math.max(64, #e[1] * 7 + 18) + 22
      local tb = W.Button(b, e[1], function() end, tw, 20); tb:SetPoint("TOPLEFT", b, "TOPLEFT", bx, -y); bx = bx + tw + 4
      tb.noIcon = true; tb.alignLeft = 24
      tb.ic = tb:CreateTexture(nil, "OVERLAY"); tb.ic:SetSize(14, 14); tb.ic:SetPoint("LEFT", 6, 0); tb.ic:SetTexture("Interface\\Icons\\" .. e[2]); tb.ic:SetTexCoord(.08, .92, .08, .92)
      if tb.place then pcall(tb.place, tb) end
      if i == 1 and tb.SetSelected then tb:SetSelected(true) end
    end
    y = y + 30
    -- 4: wrapping, alignment, colour codes
    y = head(b, y, "Wrapping, alignment and colours")
    local long = "Gold acquired is gross recorded income, not profit or current wealth. This line wraps inside a box 180 wide."
    box(b, 0, y, 180, 60, .08, .08, .11, 1)
    fs(b, 0, y, long, FD .. "NunitoSans-Regular.ttf", 11, .9, .9, .95, 180, "LEFT")
    box(b, 190, y, 180, 60, .08, .08, .11, 1)
    fs(b, 190, y, long, FD .. "NunitoSans-Regular.ttf", 11, .9, .9, .95, 180, "CENTER")
    box(b, 380, y, 180, 60, .08, .08, .11, 1)
    fs(b, 380, y, long, FD .. "NunitoSans-Regular.ttf", 11, .9, .9, .95, 180, "RIGHT")
    y = y + 68
    fs(b, 0, y, "Carried  |cffffd17a412|rg |cffcbd5e18|rs |cffcb99773|rc     |cff66ff66green|r  |cffff6666red|r  |cff66aaffblue|r  |cffbb88ffpurple|r  |cffaaaaaagrey|r", FD .. "NunitoSans-Regular.ttf", 11)
    y = y + 22
    -- 5: bars
    y = head(b, y, "Bars")
    for i, p in ipairs({ 0, .25, .5, 1 }) do
      box(b, (i - 1) * 120, y, 100, 6, 1, 1, 1, .1); box(b, (i - 1) * 120, y, math.max(1, 100 * p), 6, .5, .7, 1, 1)
      fs(b, (i - 1) * 120, y + 9, ("%d%%"):format(p * 100), FD .. "NunitoSans-Regular.ttf", 10, .6, .64, .7)
    end
    y = y + 30
    -- 6: pictures: the add-on's own atlas and the game's icons
    y = head(b, y, "Pictures")
    local at = b:CreateTexture(nil, "ARTWORK"); at:SetPoint("TOPLEFT", b, "TOPLEFT", 0, -y); at:SetSize(64, 64); at:SetTexture("Interface\\AddOns\\AzerothMentor5_UI\\glyphs"); at:SetVertexColor(1, 1, 1, 1)
    local bx2 = 80
    for _, sz in ipairs({ 16, 24, 32, 48 }) do
      local ic = b:CreateTexture(nil, "ARTWORK"); ic:SetPoint("TOPLEFT", b, "TOPLEFT", bx2, -y); ic:SetSize(sz, sz); ic:SetTexture("Interface\\Icons\\INV_Misc_Note_06"); ic:SetTexCoord(.08, .92, .08, .92); bx2 = bx2 + sz + 10
    end
    fs(b, 330, y, "Left: the add-on's picture sheet.\nRight: game icons at 16, 24, 32, 48.", FD .. "NunitoSans-Regular.ttf", 10, .6, .64, .7, 260)
  end
  win:Show()
  if ns.Sched and ns.Sched.After then for _, d in ipairs({ 0.6, 2 }) do ns.Sched.After(d, function() for _, f in ipairs(later) do pcall(f) end end) end end
end
function RC.Toggle() if win and win:IsShown() then win:Hide() else RC.Open() end end

-- 5.0.430 Feedback: a "what's wrong / improvement" box attached to any window (Dev/Debug only).
-- Log writes the note with the window name and version to AzerothMentor5DB.feedback; Shot hides the box and takes a game screenshot; Copy all opens every note as text.
local ns = AzerothMentor5NS
local F = {}
ns.Feedback = F
local W = ns.Window
local box

local function list() AzerothMentor5DB = AzerothMentor5DB or {}; AzerothMentor5DB.feedback = AzerothMentor5DB.feedback or {}; return AzerothMentor5DB.feedback end
local function add(win, text, shot)
  local t = list()
  t[#t + 1] = { t = (_G.date and date("%Y-%m-%d %H:%M")) or "", ver = tostring(ns.version), win = win or "?", text = text or "", shot = shot and true or nil }
  while #t > 300 do table.remove(t, 1) end
end
function F.Report()
  local L = { "# Feedback notes (" .. #list() .. ")" }
  for _, e in ipairs(list()) do L[#L + 1] = ("[%s] %s  %s%s: %s"):format(e.t or "", e.ver or "", e.win or "?", e.shot and " (screenshot taken)" or "", e.text ~= "" and e.text or "-") end
  if #L == 1 then L[2] = "(no notes yet)" end
  return table.concat(L, "\n")
end
local function build()
  box = CreateFrame("Frame", "AM5FeedbackBox", UIParent)
  box:SetSize(320, 120); box:SetFrameStrata("FULLSCREEN_DIALOG"); box:EnableMouse(true); box:SetClampedToScreen(true)
  box.bg = box:CreateTexture(nil, "BACKGROUND"); box.bg:SetAllPoints(); box.bg:SetColorTexture(.07, .07, .1, .97)
  box.title = box:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); box.title:SetPoint("TOPLEFT", 8, -6)
  box.eb = CreateFrame("EditBox", nil, box); box.eb:SetMultiLine(true); box.eb:SetAutoFocus(false); box.eb:SetFontObject("GameFontHighlightSmall")
  box.eb:SetPoint("TOPLEFT", 8, -22); box.eb:SetSize(304, 56); box.eb:SetMaxLetters(600)
  box.ebg = box:CreateTexture(nil, "BORDER"); box.ebg:SetPoint("TOPLEFT", 6, -20); box.ebg:SetSize(308, 60); box.ebg:SetColorTexture(0, 0, 0, .6)
  box.eb:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
  box.log = W.Button(box, "Log", function()
    local txt = box.eb:GetText() or ""
    add(box.win, txt); box.eb:SetText(""); if ns.Say then ns.Say("Note saved.") end
  end, 60, 20); box.log:SetPoint("BOTTOMLEFT", 8, 8)
  box.shot = W.Button(box, "Shot", function()
    local txt = box.eb:GetText() or ""
    add(box.win, txt, true); box.eb:SetText(""); box:Hide()
    if ns.Sched and ns.Sched.After and _G.Screenshot then ns.Sched.After(.3, function() pcall(_G.Screenshot); if ns.Say then ns.Say("Screenshot taken (Screenshots folder).") end end) end
  end, 60, 20); box.shot:SetPoint("LEFT", box.log, "RIGHT", 4, 0)
  box.copy = W.Button(box, "Copy all", function() if ns.TestWin and ns.TestWin.Copy then ns.TestWin.Copy(F.Report()) end end, 70, 20); box.copy:SetPoint("LEFT", box.shot, "RIGHT", 4, 0)
  box.x = W.Button(box, "x", function() box:Hide() end, 22, 20); box.x:SetPoint("BOTTOMRIGHT", -8, 8)
  W.Tip(box.log, "Log", "Saves this note with the window name and version. Copy all shows every note as text.", "ANCHOR_TOP")
  W.Tip(box.shot, "Shot", "Saves the note, hides this box and takes a game screenshot.", "ANCHOR_TOP")
end
-- open the box under (or over) a window
function F.Open(win, key, title)
  if not box then build() end
  box.win = tostring(title or key or "?")
  box.title:SetText("What is wrong or could be better here?  |cff9aa0b0" .. box.win .. "|r")
  box:ClearAllPoints()
  local b = win and tonumber(win:GetBottom()) or nil
  if win and b and b > 130 then box:SetPoint("TOP", win, "BOTTOM", 0, -2) elseif win then box:SetPoint("BOTTOM", win, "TOP", 0, 2) else box:SetPoint("CENTER") end
  box:Show(); box:Raise(); box.eb:SetFocus()
end

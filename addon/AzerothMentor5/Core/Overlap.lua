-- Core/Overlap: another addon already does what a Mentor feature does (Fishing: Master Craft, FishingBuddy ...). Once per feature, a small window says so, opens Mentor's own
-- example so the player can see how it works and looks, and asks: use Mentor's, use the other addon's, or decide later. Nothing runs until the player has answered or the example is closed.
-- The answer is saved account-wide (AzerothMentor5DB.overlap[key] = "mentor" | "other"); /am5 overlap asks again. Uses the module's own Detect switch, so the feature page shows the same choice.
local _, ns = ...
local O = {}
ns.Overlap = O
local M, W = ns.Modules, ns.Window
local later, queue, win, shown = {}, {}, nil, nil

local function store() local d = AzerothMentor5DB; if not d then return {} end d.overlap = d.overlap or {}; return d.overlap end
-- features that wait for an answer: relevant to this character, switched on, a detect list, the other addon loaded and Detect still on
local function waiting(key)
  local d = M.Get(key); if not d or not d.detect or d.status == "soon" or d.hidden or d.devOnly then return nil end
  if store()[key] or later[key] then return nil end
  if not M.Relevant(key) or not M.Enabled(key) or not M.DetectOn(key) then return nil end
  return M.Other(key)
end
-- hide what the example opened (windows and cards are AM5Win_* frames); best effort
local function visibleSet() local s = {}; for k, v in pairs(_G) do if type(k) == "string" and k:sub(1, 6) == "AM5Win" and type(v) == "table" and v.IsShown and v:IsShown() then s[k] = true end end return s end
local function closeExample() if shown and shown.new then for k in pairs(shown.new) do local f = _G[k]; if f and f.Hide and (not win or f ~= win) then pcall(f.Hide, f) end end end if shown then shown.new = nil end end
local function openExample(key)
  local d = M.Get(key); if not d or not d.preview then return false end
  if ns.Api.InCombat() then return false end
  closeExample()
  local before = visibleSet()
  M.Load(key, true)
  local ok = pcall(d.preview)
  local new = {}; for k in pairs(visibleSet()) do if not before[k] and k ~= "AM5Win_overlap" then new[k] = true end end
  shown = shown or {}; shown.new = new
  if win then win:Show(); win:Raise() end
  return ok
end

local function nextKey() for _, key in ipairs(M.list) do if waiting(key) then return key end end end
local function answer(key, what)
  closeExample()
  if what == "mentor" then store()[key] = "mentor"; M.SetDetect(key, false)
  elseif what == "other" then store()[key] = "other"; M.SetDetect(key, true)
  else later[key] = true end
  if ns.OnFeatureChange then pcall(ns.OnFeatureChange) end
  O.Show()
end

local function build()
  win = W.New({ key = "overlap", title = "Overlap", w = 400, h = 172 })
  win:SetFrameStrata("FULLSCREEN_DIALOG")
  local b = win.body
  win.ico = b:CreateTexture(nil, "ARTWORK"); win.ico:SetSize(30, 30); win.ico:SetPoint("TOPLEFT", 0, 0)
  win.h1 = W.text(b, "GameFontNormalLarge", "text"); win.h1:SetPoint("TOPLEFT", win.ico, "TOPRIGHT", 8, -1); win.h1:SetWidth(330); win.h1:SetJustifyH("LEFT")
  win.h2 = W.text(b, "GameFontHighlightSmall", "dim"); win.h2:SetPoint("TOPLEFT", win.ico, "BOTTOMLEFT", 0, -8); win.h2:SetWidth(372); win.h2:SetJustifyH("LEFT")
  win.ex = W.Button(b, "Show example", function() if win.ask then openExample(win.ask) end end, 110, 22); win.ex:SetPoint("BOTTOMLEFT", 0, 36)
  W.Tip(win.ex, "Example", "Opens Mentor's own version of this on your screen so you can see how it works and looks. It closes when you choose.")
  win.use = W.Button(b, "Use Mentor", function() if win.ask then answer(win.ask, "mentor") end end, 110, 24); win.use:SetPoint("BOTTOMLEFT", 0, 4)
  win.oth = W.Button(b, "Use other", function() if win.ask then answer(win.ask, "other") end end, 150, 24); win.oth:SetPoint("LEFT", win.use, "RIGHT", 6, 0)
  win.lat = W.Button(b, "Later", function() if win.ask then answer(win.ask, "later") end end, 70, 24); win.lat:SetPoint("LEFT", win.oth, "RIGHT", 6, 0)
  W.Tip(win.use, "Use Mentor", "Mentor's version of this feature runs. Turn the same feature off in the other addon so they do not double up.")
  W.Tip(win.oth, "Use the other addon", "Mentor stays out of the way for this feature and the other addon keeps doing it. You can switch back on the feature's page (Detect).")
  W.Tip(win.lat, "Later", "Ask again next time you log in. Until you choose, Mentor leaves this feature to the other addon.")
  win.close:SetScript("OnClick", function() if win.ask then answer(win.ask, "later") else win:Hide() end end)
end

function O.Show()
  local key = nextKey()
  if not key then if win then win:Hide() end return end
  if ns.Api.InCombat() then ns.Sched.After(20, O.Show); return end
  local nw = _G.AM5Win_notes; if nw and nw:IsShown() then      -- 5.0.699: one window at a time: this one comes when What's new is closed
    if not O.wait then O.wait = true; nw:HookScript("OnHide", function() if O.due then O.due = nil; ns.Sched.After(.6, O.Show) end end) end
    O.due = true; return
  end
  if not win then build() end
  local d, other = M.Get(key), waiting(key)
  win.ask = key
  win.ico:SetTexture(d.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
  win.h1:SetText(d.label .. " + " .. other)
  win.h2:SetText(other .. " already does this. Mentor's example is open so you can compare, then choose.")
  win.oth:SetLabel("Use " .. (#other > 14 and other:sub(1, 13) .. "." or other))
  if d.preview then win.ex:Show() else win.ex:Hide() end
  win:ClearAllPoints(); win:SetPoint("TOP", UIParent, "TOP", 0, -90); win:Show(); win:Raise()
  if d.preview then ns.Sched.After(0.3, function() if win.ask == key and win:IsShown() then openExample(key) end end) end
end

-- /am5 overlap: forget the answers and ask again
function O.Reset() wipe(store()); wipe(later); closeExample(); O.Show() end
function O.Status() local L = {}; for _, key in ipairs(M.list) do local d = M.Get(key); if d and d.detect then local o = M.Other(key); local a = store()[key]; if o or a then L[#L + 1] = ("%s: other addon %s, answer %s"):format(key, tostring(o), tostring(a or (waiting(key) and "waiting" or "none"))) end end end return #L > 0 and table.concat(L, "\n") or "no other addon overlaps a Mentor feature" end

ns.Ev.Login("overlap", function()
  local m = AzerothMentor5DB and AzerothMentor5DB.m; local su = m and m.setup
  local first = M.IsOn("setup") and not (type(su) == "table" and (su.done or su.offered))      -- the Welcome card goes first; this window follows on a later login
  if not first then ns.Sched.After(10, O.Show) end
end)
ns.Mark("Core/Overlap")

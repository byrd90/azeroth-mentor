-- Reminders: things you pressed "Remind me later" on wait here until you press Done. One window, one card at login while the list is not empty,
-- and a "Reminders (N)" row at the bottom of the main menu. Nothing runs between logins; it only loads when there is something in the list or you open it.
-- Other parts add to it with ns.Remind.Add(id, title, text, openKey); openKey says what Open does (OPEN below).
local ns = AzerothMentor5NS
local R = {}; ns.Remind = R
local S, W = ns.Settings, ns.Window
local I = "Interface\\Icons\\"

local function list() AzerothMentor5DB = AzerothMentor5DB or {}; local d = AzerothMentor5DB; d.remind = d.remind or {}; return d.remind end
function R.Count() local d = AzerothMentor5DB and AzerothMentor5DB.remind; return d and #d or 0 end

local OPEN = {
  resetcard = function()      -- the "An update reset some settings" card (Tools folder); with nothing left to show the reminder is dropped
    local lg = AzerothMentor5DB and AzerothMentor5DB.resetLog
    if type(lg) ~= "table" or #lg == 0 then R.Done("resetcard"); return end
    if ns.Load("tools") and ns.Defaults then ns.Defaults.ShowResetCard() end
  end,
}

function R.Add(id, title, text, openKey)
  local l = list()
  for _, x in ipairs(l) do if x.id == id then x.title, x.text, x.open = title, text, openKey; R.Refresh(); return x end end
  local x = { id = id, title = title, text = text, open = openKey, added = _G.time and _G.time() or 0 }
  l[#l + 1] = x; R.Refresh(); return x
end
function R.Done(id)
  local l = list()
  for i = #l, 1, -1 do if l[i].id == id then table.remove(l, i) end end
  R.Refresh()
end
function R.Go(x) local f = x and OPEN[x.open]; if f then ns.Try("reminder " .. tostring(x.id), f) end end

-- the card at login (right-click snoozes it like every card)
function R.Card(force)
  local n = R.Count()
  if not (ns.Modules.IsOn("remind") and S.Get("remind", "card") ~= false) or n == 0 then ns.Dock.Hide("remind"); return end
  local rows = {}
  for i, x in ipairs(list()) do if i <= 4 then rows[#rows + 1] = { type = "item", text = tostring(x.title) } end end
  if n > 4 then rows[#rows + 1] = { type = "item", text = "... and " .. (n - 4) .. " more" } end
  ns.Dock.Show("remind", { force = force, title = "Reminders", icon = I .. "INV_Misc_PocketWatch_01", w = 320, rows = rows, badge = tostring(n),
    lineTypes = { { key = "item", label = "Each reminder" } },
    tip = "Things you pressed Remind me later on. Open Reminders to deal with them. Right-click to snooze.",
    buttons = { { "Open Reminders", function() R.Open() end } } })
end
function R.OnLogin() R.Card(false) end

-- ---------- the window ----------
local ROWS = 6
function R.Paint()
  local f = R.win; if not (f and f:IsShown()) then return end
  local l = list()
  f.empty:SetShown(#l == 0)
  for i = 1, ROWS do
    local r, x = f.rows[i], l[i]
    if x then
      W.Dress(r, { i = i, edge = { 1, .78, .3 } }); r.t:SetText(tostring(x.title)); r.s:SetText(tostring(x.text or "")); r.id = x.id
      r.open:SetScript("OnClick", function() R.Go(x) end); r.done:SetScript("OnClick", function() R.Done(x.id) end)
      r:Show()
    else r:Hide() end
  end
  f.more:SetText(#l > ROWS and ("... and " .. (#l - ROWS) .. " more. Press Done on these first.") or "")
end
function R.Open()
  local f = R.win
  if not f then
    f = W.New({ key = "reminders", title = "Reminders", w = 420, h = 372 })
    f.rows = {}
    f.empty = W.text(f.body, "GameFontHighlightSmall", "dim"); f.empty:SetPoint("TOPLEFT", 0, 0); f.empty:SetText("Nothing to remind you of.")
    for i = 1, ROWS do
      local r = CreateFrame("Frame", nil, f.body); r:SetHeight(50); r:SetPoint("TOPLEFT", 0, -(i - 1) * 54); r:SetPoint("TOPRIGHT", 0, -(i - 1) * 54)
      r.bg = W.fill(r, "BACKGROUND", "inset"); r.bg:SetAllPoints()
      r.t = W.text(r, "GameFontNormalSmall", "text"); r.t:SetPoint("TOPLEFT", 8, -6); r.t:SetPoint("RIGHT", r, "RIGHT", -150, 0); r.t:SetJustifyH("LEFT"); r.t:SetWordWrap(false)
      r.s = W.text(r, "GameFontHighlightSmall", "dim"); r.s:SetPoint("TOPLEFT", 8, -22); r.s:SetPoint("RIGHT", r, "RIGHT", -150, 0); r.s:SetJustifyH("LEFT"); r.s:SetHeight(24); if r.s.SetWordWrap then r.s:SetWordWrap(true) end
      r.open = W.Button(r, "Open", nil, 64, 20); r.open:SetPoint("RIGHT", -76, 0)
      r.done = W.Button(r, "Done", nil, 64, 20); r.done:SetPoint("RIGHT", -6, 0)
      W.Tip(r.open, "Open", "Opens the thing this reminder is about.", "ANCHOR_TOP"); W.Tip(r.done, "Done", "Removes this reminder. It will not come back.", "ANCHOR_TOP")
      f.rows[i] = r
    end
    f.more = W.text(f.body, "GameFontHighlightSmall", "dim"); f.more:SetPoint("BOTTOMLEFT", 0, 0)
    f.OnApply = function() end
    R.win = f
  end
  f:Show(); f:Raise(); R.Paint()
end
function R.Refresh()
  if ns.Dock and ns.Modules.IsOn("remind") then R.Card(false) end
  R.Paint()
  local sh = ns.Shell; if sh and sh.win and sh.win:IsShown() and sh.Layout then pcall(sh.Layout) end      -- the count on the menu row
end
function R.Report() return ("Reminders: %d waiting (%s); card setting %s"):format(R.Count(), (function() local t = {}; for _, x in ipairs(list()) do t[#t + 1] = tostring(x.id) end return table.concat(t, ", ") end)(), tostring(S.Get("remind", "card") ~= false)) end

S.Define("remind", { { key = "card", default = true, kind = "check", label = "Login card", tip = "Show a card at login while I have reminders. One card at login while something is waiting in Reminders. Right-click it to snooze. While off nothing is shown, but the list is kept.", tab = "Reminders" } })
ns.Mark("Helpers/Reminders")

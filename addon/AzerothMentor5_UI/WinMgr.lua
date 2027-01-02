-- WinMgr: every window and card's options (title bar, background, border, size, opacity, minimal, lock) and its reset, in the menu.
-- The corner cogwheel on a window is the quick way; this is the way that always works, even when a window's title bar is off.
-- It edits the saved settings (AzerothMentor5DB.ui) and re-applies the window if it exists.
local ns = AzerothMentor5NS
local M = {}
ns.WinMgr = M
local W = ns.Window

local function keys()
  local out, seen = {}, {}
  for k, v in pairs((AzerothMentor5DB and AzerothMentor5DB.ui) or {}) do if type(v) == "table" and k ~= "spot" and not seen[k] and not tostring(k):find("|", 1, true) then seen[k] = true; out[#out + 1] = k end end
  for _, f in ipairs(W.all or {}) do if f.key and not seen[f.key] then seen[f.key] = true; out[#out + 1] = f.key end end
  table.sort(out)
  return out
end
local function frame(key) return _G["AM5Win_" .. key] end
local function title(key)
  local f = frame(key); local t = f and f.title and f.title.GetText and f.title:GetText()
  if type(t) == "string" and t ~= "" then return t end
  return (key:gsub("^card_", "Card: "):gsub("_", " "))
end
local function apply(key) local f = frame(key); if f and f.Apply then pcall(f.Apply, f) end end

function M.Draw()
  local f = M.win; if not f then return end
  local ks = keys()
  if #ks == 0 then f.v:Begin(f.w); f.v:Text("No window has saved any options yet. Change one with its cogwheel and it shows here.", true); f.sc.child:SetHeight(f.v:End() + 8); return end
  local i = 1; for n, k in ipairs(ks) do if k == f.cur then i = n end end
  f.cur = ks[i]
  local key = f.cur
  local c = W.cfg(key)
  local big = W.Big(key)
  local v = f.v:Begin(f.w)
  local function again() apply(key); M.Draw() end
  v:Columns(2)
  v:Button("< Previous", function() f.cur = ks[(i - 2) % #ks + 1]; M.Draw() end, "The window before this one.")
  v:Button("Next >", function() f.cur = ks[i % #ks + 1]; M.Draw() end, "The next window.")
  v:Heading(("%s  (%d of %d)"):format(title(key), i, #ks))
  v:Columns(2)
  v:Slider("Size %", math.floor((c.scale or 1) * 100 + .5), 30, 400, 5, function(x) c.scale = x / 100; if x == 100 then c.scale = nil end again() end, "How big the window is.")
  v:Slider("Opacity %", math.floor((c.alpha or 1) * 100 + .5), 30, 100, 5, function(x) c.alpha = x / 100; if x == 100 then c.alpha = nil end again() end, "How see-through the window is.")
  v:Check("Lock position", c.locked, function(x) c.locked = x or nil; again() end, "A locked window can not be dragged.")
  v:Check("Collapsed", c.collapsed, function(x) c.collapsed = x or nil; again() end, "Only the title shows.")
  if not big then
    v:Check("Title bar", not c.notitle, function(x) c.notitle = (not x) or nil; again() end, "The bar with the title and the cogwheel. With it off, the window shows a small cogwheel in its corner, and a right-click opens its options.")
    v:Check("Minimal", c.mini, function(x) c.mini = x or nil; again() end, "Icons and titles only.")
    v:Check("Icons / titles only", c.icons, function(x) c.icons = x or nil; again() end, "Hides the long text.")
  end
  v:Check("Background", not c.nobg, function(x) c.nobg = (not x) or nil; again() end, "The window's fill.")
  v:Check("Border", not c.noborder, function(x) c.noborder = (not x) or nil; again() end, "The window's outline.")
  v:Check("Auto-fit width", c.autofit ~= false, function(x) c.autofit = (not x) and false or nil; again() end, "Fits the width to what the window shows.")
  v:Check("Close with Esc", W.EscClosed(frame(key) or { key = key }), function(x) c.noesc = (not x); local fr = frame(key); if fr then W.EscSync(fr) end again() end, "Pressing Esc closes this window.")
  v:Columns(2)
  v:Button(f.sure == key and "Sure? Reset" or "Reset this window", function()
    if f.sure == key then f.sure = nil; W.ResetConfig(key); local fr = frame(key); if fr then fr.am5moved = nil; W.EscSync(fr) end again() else f.sure = key; M.Draw() end
  end, "Puts this window's size, opacity, look and position back to the default. Click twice.")
  v:Button(f.sureAll and "Sure? Reset all" or "Reset all windows", function()
    if f.sureAll then f.sureAll = nil; for _, k in ipairs(ks) do W.ResetConfig(k); apply(k) end M.Draw() else f.sureAll = true; M.Draw() end
  end, "Puts every window and card back to its default. Click twice.")
  local vh = v:End() + 8; f.sc.child:SetHeight(vh); f.fullH = math.min(560, vh + 50); f:Apply()
end

function M.Show(start)
  local f = M.win
  if not f then
    f = W.New({ key = "winmgr", title = "Windows", w = 520, h = 430 })
    f.w = 480
    f.sc = CreateFrame("ScrollFrame", "AM5WinMgrScroll", f.body, "UIPanelScrollFrameTemplate")
    f.sc:SetPoint("TOPLEFT", 0, 0); f.sc:SetPoint("BOTTOMRIGHT", -24, 0); W.SkinScroll(f.sc)
    f.sc.child = CreateFrame("Frame", nil, f.sc); f.sc.child:SetSize(f.w, 10); f.sc:SetScrollChild(f.sc.child)
    f.v = ns.View.New(f.sc.child, f.w)
    f:HookScript("OnShow", function() M.Draw() end)
    M.win = f
  end
  if start then for _, k in ipairs(keys()) do if k == start or k == "card_" .. tostring(start) or k:find(tostring(start), 1, true) then f.cur = k; break end end end
  f:Show(); f:Raise(); M.Draw()
end
function M.ResetAll() for _, k in ipairs(keys()) do W.ResetConfig(k); apply(k) end end
ns.Mark("UI/WinMgr")

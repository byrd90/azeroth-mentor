-- Tooltip at the cursor (ported from the 4.6 TipCursor): the game's tooltips next to the mouse instead of in the corner.
-- Off by default. Nothing is hooked until a spot other than "game's own" is chosen; then it is one small function per tooltip.
local ns = AzerothMentor5NS
local T = {}
ns.TipCursor = T
local S, A = ns.Settings, ns.Api
local MODES = { cursor = "ANCHOR_CURSOR", right = "ANCHOR_CURSOR_RIGHT", left = "ANCHOR_CURSOR_LEFT" }
local function get(k) return S.Get("tipcursor", k) end
local hooked
local function parentOf(f) return f:GetParent() end
local function inside(tt, f)      -- the tooltip's own parts (its health bar, Mentor's bar) cannot be its owner: the game refuses to anchor it to its own child
  for _ = 1, 12 do
    if type(f) ~= "table" then return false end
    if f == tt then return true end
    local ok, p = pcall(parentOf, f)      -- a few owners (the world cursor, protected frames) have no readable parent
    if not ok then return false end
    f = p
  end
  return false
end
local BARS = { "^PetAction", "^PetActionButton", "StatusTracking", "ExpBar", "XPBar", "ReputationBar", "^Stance", "^Shapeshift", "^Possess" }
local function ownBar(parent)
  local nm = parent and parent.GetName and A.Safe(parent.GetName, parent)
  if parent and parent.GetObjectType and A.Safe(parent.GetObjectType, parent) == "StatusBar" then return true end
  if type(nm) == "string" then for _, p in ipairs(BARS) do if nm:find(p) then return true end end end
  return false
end
local function onAnchor(tt, parent)
  local pt = MODES[get("mode")]
  if not pt or tt ~= _G.GameTooltip or not ns.Modules.IsOn("tipcursor") then return end
  if inside(tt, parent) then return end
  if not get("all") and parent ~= _G.UIParent and not ownBar(parent) then return end   -- by default only tooltips over things in the world (creatures, objects)
  if not pcall(tt.SetOwner, tt, parent, pt, tonumber(get("x")) or 0, tonumber(get("y")) or 0) then pcall(tt.SetOwner, tt, parent, "ANCHOR_CURSOR") end
end
-- the pet bar, status bars (XP, reputation) and stance bars set their own owner and do not go through the default anchor: they follow the mouse too
local moving
local function onOwner(tt, parent, anchor)
  if moving or tt ~= _G.GameTooltip then return end
  if inside(tt, parent) then return end
  local pt = MODES[get("mode")]; if not pt or not ns.Modules.IsOn("tipcursor") then return end
  if type(anchor) == "string" and anchor:find("^ANCHOR_CURSOR") then return end
  -- 5.0.617: ANCHOR_NONE means the caller is about to place the tooltip itself (the game's default-anchor function does exactly this, then calls SetPoint).
  -- Changing the owner in the middle of that made the game's own SetPoint fail on a UI pack's pet bar ("anchor family connection", 196 times in a day).
  -- Leave it alone here; the default-anchor hook above moves it to the mouse once the game has finished.
  if anchor == "ANCHOR_NONE" then return end
  local own = ownBar(parent)
  if not (own or (get("all") and parent ~= _G.UIParent)) then return end
  moving = true
  if not pcall(tt.SetOwner, tt, parent, pt, tonumber(get("x")) or 0, tonumber(get("y")) or 0) then pcall(tt.SetOwner, tt, parent, "ANCHOR_CURSOR") end
  moving = nil
end
function T.Apply()
  if hooked or not MODES[get("mode")] then return end
  if _G.hooksecurefunc and _G.GameTooltip_SetDefaultAnchor then hooked = true; hooksecurefunc("GameTooltip_SetDefaultAnchor", onAnchor) end
  if _G.hooksecurefunc and _G.GameTooltip and _G.GameTooltip.SetOwner then hooksecurefunc(_G.GameTooltip, "SetOwner", onOwner) end
end
function T.OnLogin() T.Apply() end
function T.Status() return ("tooltip at cursor: mode %s, all tooltips %s, hooked %s"):format(tostring(get("mode")), tostring(get("all") == true), hooked and "yes" or "no") end
function T.Preview()
  ns.Preview.Show("tipcursor", "Where tooltips appear", function(p)
    local mode = MODES[get("mode")] and get("mode") or "default"
    p:Box(0, 0, 300, 100, .05, .06, .08, .9)
    local cx, cy = 150, 40
    p:Text(cx - 5, cy - 10, "+", 1, 1, 1, 20); p:Text(cx - 24, cy + 8, "your mouse", .6, .65, .7, 80)
    local w, bx, by = 130, 0, 0
    if mode == "cursor" then bx, by = cx + 12, cy - 36 elseif mode == "right" then bx, by = cx + 16, cy - 20
    elseif mode == "left" then bx, by = cx - 16 - w, cy - 20 else bx, by = 164, 60 end
    p:Box(bx, by, w, 36, .02, .02, .04, .95)
    p:Text(bx + 8, by + 4, "Gryndal", 1, .82, 0, w - 12)
    p:Text(bx + 8, by + 19, mode == "default" and "game's own spot" or "next to the mouse", .8, .8, .85, w - 12)
  end)
end
S.Define("tipcursor", {
  { key = "mode", default = "default", kind = "choice", choices = { { "default", "Game's own spot (corner)" }, { "cursor", "At the mouse" }, { "right", "Right of the mouse" }, { "left", "Left of the mouse" } }, label = "Position", tip = "Where tooltips appear. Pick a spot next to your mouse instead of the corner. It follows where you point.", tab = "Where", preview = true },
  { key = "all", default = false, kind = "check", label = "Everywhere", tip = "Also move tooltips over windows and buttons. Off: only tooltips over things in the world (creatures, NPCs, objects), the pet bar and the XP bar move. On: the game's other tooltips move too.", tab = "Where" },
  { key = "x", default = 0, kind = "slider", min = -60, max = 60, step = 5, label = "Left / right", tip = "Pixels from the mouse.", tab = "Where", preview = true },
  { key = "y", default = 0, kind = "slider", min = -60, max = 60, step = 5, label = "Up / down", tip = "Pixels from the mouse.", tab = "Where", preview = true },
})
S.OnChange("tipcursor", "tipcursor", function() T.Apply() end)
ns.Mark("Helpers/TipCursor")

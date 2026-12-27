-- NextPress minimap button (ported from the 4.6 NextPress Minimap.lua). Drag to move it round the minimap.
-- Left-click: rotation editor   Right-click: AoE mode   Ctrl-click: lock or unlock the icon   Shift-click: NextPress check report
local ns = AzerothMentor5NS
local NP = ns.NP
local M = {}
NP.Minimap = M
local btn

local function place()
  local a = math.rad(NP.db.minimap.angle or 215)
  local r = (Minimap:GetWidth() / 2) + 5
  btn:ClearAllPoints(); btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end
local function click(b)
  if b == "RightButton" then ns.TestWin.Copy(ns.NextPress.Toggle("aoe"))
  elseif IsShiftKeyDown() then ns.TestWin.Copy(ns.NextPress.Status())
  elseif IsControlKeyDown() then
    local v = not NP.db.display.locked; ns.Settings.Set("nextpress", "locked", v)
    if UIErrorsFrame then UIErrorsFrame:AddMessage(v and "NextPress icon locked" or "NextPress icon unlocked: drag it", 1, 1, 1) end
  else NP.Editor.Open() end
end
local function tooltip(owner)
  GameTooltip:SetOwner(owner, "ANCHOR_LEFT")
  GameTooltip:SetText("NextPress", 1, 1, 1)
  GameTooltip:AddLine(NP.FLAVOR_NAME .. "  -  " .. NP.Profiles.ActiveSpecName(), .7, .7, .7)
  GameTooltip:AddLine(" ")
  GameTooltip:AddDoubleLine("Left-click", "Rotation editor", 1, 1, 1, .6, .85, 1)
  GameTooltip:AddDoubleLine("Right-click", "AoE mode: " .. (NP.char.aoe and "on" or "off"), 1, 1, 1, .6, .85, 1)
  GameTooltip:AddDoubleLine("Ctrl-click", NP.db.display.locked and "Unlock icon" or "Lock icon", 1, 1, 1, .6, .85, 1)
  GameTooltip:AddDoubleLine("Shift-click", "NextPress check report", 1, 1, 1, .6, .85, 1)
  GameTooltip:AddDoubleLine("Drag", "Move round the minimap", 1, 1, 1, .6, .85, 1)
  GameTooltip:Show()
end

function M.Create()
  if btn or not Minimap then return end
  btn = CreateFrame("Button", "AM5NextPressMinimapButton", Minimap)
  btn:SetSize(31, 31); btn:SetFrameStrata("MEDIUM"); btn:SetFrameLevel(8)
  btn:RegisterForClicks("AnyUp"); btn:RegisterForDrag("LeftButton")
  btn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  local icon = btn:CreateTexture(nil, "BACKGROUND"); icon:SetSize(20, 20); icon:SetPoint("CENTER", 0, 1)
  icon:SetTexture("Interface\\Icons\\Ability_Marksmanship"); icon:SetTexCoord(.08, .92, .08, .92)
  local border = btn:CreateTexture(nil, "OVERLAY"); border:SetSize(53, 53); border:SetPoint("TOPLEFT")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  btn:SetScript("OnClick", function(_, b) click(b) end)
  btn:SetScript("OnEnter", tooltip)
  btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
  -- the follow-the-cursor handler exists only while the button is being dragged
  btn:SetScript("OnDragStart", function(self)
    self:SetScript("OnUpdate", function()
      local mx, my = Minimap:GetCenter(); local s = Minimap:GetEffectiveScale()
      local cx, cy = GetCursorPosition(); cx, cy = cx / s, cy / s
      NP.db.minimap.angle = math.deg(math.atan2(cy - my, cx - mx)) % 360
      place()
    end)
  end)
  btn:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  M.Refresh()
end
function M.Refresh()
  if not btn then return end
  btn:SetShown(not NP.db.minimap.hide); place()
end
ns.Mark("NextPress/Minimap")

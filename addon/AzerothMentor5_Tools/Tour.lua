-- Tour (ported from the 4.6 Tour): a few short stops over the Mentor window. Each stop dims the window, draws a bright box around one part and explains it in a bubble with Back / Next /
-- End tour. Closing the window (Esc) ends the tour. It only shows things; it never clicks or changes anything. Open it from the end of Setup or /am5 tour.
-- Differs from 4.6: the stops are the 5.0 window (menu of areas, the page, module On/Off and the dock), not the 4.6 squares and search.
local ns = AzerothMentor5NS
local Tour = {}
ns.Tour = Tour
local W, M = ns.Window, ns.Modules
local STOPS = {
  { title = "The menu", text = "Every part of Mentor is in this list. Click an area to see its modules.", page = "home", target = function(f) return f.nav end, side = "right" },
  { title = "Modules", text = "Each area lists its modules with their state. Click one for its page: On/Off, what it does, its options, a preview and its test marks.", page = "combat", target = function(f) return f.page end, side = "center" },
  { title = "Other addons", text = "When another addon (Polestar, Auctionator, ...) already does a module's job, Mentor steps aside. The Detect button on the module's page turns that off.", page = "combat", target = function(f) return f.page end, side = "center" },
  { title = "The dock", text = "Cards and icons that Mentor puts on screen sit on the dock. Right-click any of them to snooze it, and use the small cog for its own options.", target = function() return ns.Dock and ns.Dock.frame or nil end, side = "center" },
  { title = "That's it!", text = "Type /am5 setup to go through Mentor again, /am5 tour to see this again, and /am5 test to mark what works.", page = "home", side = "center" },
}
Tour.STOPS = STOPS
local O
local function root() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; AzerothMentor5DB.m.setup = AzerothMentor5DB.m.setup or { step = 1, draft = {} }; return AzerothMentor5DB.m.setup end
local function build(f)
  if O and O:GetParent() == f then return O end
  O = CreateFrame("Frame", nil, f); O:SetFrameStrata("FULLSCREEN_DIALOG"); O:SetAllPoints(f); O:SetFrameLevel((f:GetFrameLevel() or 1) + 40); O:EnableMouse(true)      -- 5.0.462: its own strata, so the page tiles can never draw over the dim and the bubble
  O.dim = O:CreateTexture(nil, "BACKGROUND"); O.dim:SetAllPoints(); O.dim:SetColorTexture(0, 0, 0, .45)
  O.hl = CreateFrame("Frame", nil, O); O.hl.e = {}
  for i = 1, 4 do O.hl.e[i] = O.hl:CreateTexture(nil, "OVERLAY"); O.hl.e[i]:SetColorTexture(1, .82, .3, 1) end
  O.hl.e[1]:SetPoint("TOPLEFT"); O.hl.e[1]:SetPoint("TOPRIGHT"); O.hl.e[1]:SetHeight(3)
  O.hl.e[2]:SetPoint("BOTTOMLEFT"); O.hl.e[2]:SetPoint("BOTTOMRIGHT"); O.hl.e[2]:SetHeight(3)
  O.hl.e[3]:SetPoint("TOPLEFT"); O.hl.e[3]:SetPoint("BOTTOMLEFT"); O.hl.e[3]:SetWidth(3)
  O.hl.e[4]:SetPoint("TOPRIGHT"); O.hl.e[4]:SetPoint("BOTTOMRIGHT"); O.hl.e[4]:SetWidth(3)
  local b = CreateFrame("Frame", nil, O); O.bubble = b
  b:SetSize(320, 150); b:SetFrameLevel(O:GetFrameLevel() + 5); b:EnableMouse(true)
  b.bg = W.fill(b, "BACKGROUND", "panel"); b.bg:SetAllPoints()
  b.count = W.text(b, "GameFontDisableSmall", "text"); b.count:SetPoint("TOPRIGHT", -12, -12)
  b.title = W.text(b, "GameFontNormalLarge", "text"); b.title:SetPoint("TOPLEFT", 16, -12); b.title:SetWidth(220); b.title:SetJustifyH("LEFT")
  b.text = W.text(b, "GameFontHighlight", "text"); b.text:SetPoint("TOPLEFT", 16, -40); b.text:SetWidth(288); b.text:SetJustifyH("LEFT")
  b.next = W.Button(b, "Next", function() Tour.Next(1) end, 80, 24); b.next:SetPoint("BOTTOMRIGHT", -12, 12)
  b.back = W.Button(b, "Back", function() Tour.Next(-1) end, 70, 24); b.back:SetPoint("RIGHT", b.next, "LEFT", -6, 0)
  b.stop = W.Button(b, "End tour", function() Tour.Stop() end, 80, 24); b.stop:SetPoint("BOTTOMLEFT", 16, 12)
  O:SetScript("OnHide", function() if Tour.on then Tour.Stop() end end)
  return O
end
local function place(stop, f)
  local b, hl = O.bubble, O.hl
  local tgt = stop.target and stop.target(f) or nil
  b:ClearAllPoints()
  if tgt and tgt.IsShown and tgt:IsShown() then
    hl:ClearAllPoints(); hl:SetPoint("TOPLEFT", tgt, "TOPLEFT", -4, 4); hl:SetPoint("BOTTOMRIGHT", tgt, "BOTTOMRIGHT", 4, -4); hl:Show()
    if stop.side == "right" then b:SetPoint("TOPLEFT", tgt, "TOPRIGHT", 18, 0) else b:SetPoint("CENTER", f, "CENTER", 0, 0) end
  else hl:Hide(); b:SetPoint("CENTER", f, "CENTER", 0, 0) end
  -- the bubble never leaves the screen
  local r, l, t, bt = b:GetRight(), b:GetLeft(), b:GetTop(), b:GetBottom()
  local sw, sh = UIParent:GetWidth() or 0, UIParent:GetHeight() or 0
  if r and l and t and bt and (r > sw or l < 0 or t > sh or bt < 0) then b:ClearAllPoints(); b:SetPoint("CENTER", UIParent, "CENTER", 0, 0) end
end
function Tour.Show(i)
  local stop = STOPS[i]; if not stop then return Tour.Stop(true) end
  Tour.i = i
  ns.Shell.Show(stop.page)
  local f = ns.Shell.win; if not f then return end
  build(f); Tour.on = true; O:Show()
  local b = O.bubble
  b.title:SetText(stop.title); b.text:SetText(stop.text); b.count:SetText(i .. " / " .. #STOPS)
  local h = b.text:GetStringHeight(); if type(h) ~= "number" or h < 14 then h = 40 end
  b:SetHeight(math.max(120, 40 + h + 56))
  b.back:SetShown(i > 1); b.next:SetLabel(i < #STOPS and "Next" or "Done")
  place(stop, f)
end
function Tour.Start() if not M.IsOn("tour") then return end Tour.Show(1) end
function Tour.Next(d) local i = (Tour.i or 1) + (d or 1); if i > #STOPS then return Tour.Stop(true) end Tour.Show(math.max(1, i)) end
function Tour.Stop(finished)
  Tour.on = nil; if O then O:Hide() end
  local r = root(); r.tourDone = true; if finished then r.tourAt = _G.time and _G.time() or 0 end
end
function Tour.IsOn() return Tour.on == true end
function Tour.Report() local r = root(); return ("Tour | module %s | %d stops | running %s | finished before %s"):format(M.StatusText("tour"), #STOPS, tostring(Tour.on == true), tostring(r.tourDone == true)) end
function Tour.Preview() ns.Preview.Show("tour", "Tour preview", function(p) p:Box(0, 0, 300, 60, .09, .09, .12, .96); p:Text(8, 6, "The menu   1 / 5", 1, .82, .3); p:Text(8, 26, "Every part of Mentor is in this list.", .9, .9, .9) end) end
ns.Mark("Tools/Tour")

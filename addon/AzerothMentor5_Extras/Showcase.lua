-- Feature showcase: a window that shows one Mentor feature at a time. At the top a row of feature icons picks one; below it the feature's name with its On/Off
-- switch, what it does (the feature's own list), why that helps, and every option the feature has (the same rows as its Settings page, drawn live).
-- Previous / Next page through them. It can pop up once a day (off until you switch it on); it never runs anything while closed.
local ns = AzerothMentor5NS
local SC = {}
ns.Showcase = SC
local W, M, S = ns.Window, ns.Modules, ns.Settings
local I = "Interface\\Icons\\"
-- module key, why it helps (what it does comes from the module's own feature list)
local LIST = {
  { "nextpress", "Shows the next spell to press, so you spend less time hunting the action bars and more time playing." },
  { "lab", "Finds which of your spells really earn their place by testing them on and off in real fights, so your rotation rests on your own numbers." },
  { "items", "Keeps your bags tidy: it says what to sell, keep or make room for, so you stop carrying junk." },
  { "gear", "Tells you in tooltips and on loot rolls when something beats what you wear, so you never vendor an upgrade or pass on one." },
  { "vendor", "Shows what you actually need to buy the moment a vendor opens: food, ammo, reagents and quest items." },
  { "trainer", "Says what to learn now and what to save for, so you never forget a spell or overspend." },
  { "professions", "One window for every profession you have: what you can craft now, what to buy, and where to train next." },
  { "fishing", "Finds where to fish for your skill and turns casting and reeling into one key." },
  { "nameplates", "Puts icons over NPCs (repair, trainers, vendors, flight, inn) and quest marks, so the right person is easy to spot." },
  { "combattext", "The game's own floating numbers, restyled the way you like." },
  { "checks", "A before-you-go card and ready bar so you do not leave town without supplies or with something forgotten." },
  { "addons", "Turn addons on and off, save sets, and see which ones use the most memory and CPU." },
  { "keys", "Suggests the easiest key for each spell so your bars stay fast to reach and consistent." },
  { "party", "Shows your group at a glance, with an arrow to a member and friends online ready to invite." },
  { "qol", "Small chores done for you, each with its own switch: sell junk, repair, accept invites and quests." },
  { "mobwhy", "Adds a line to enemy tooltips: is it worth killing for your level, and what it has dropped for you." },
  { "talents", "Shows your build as an ordered list: what is done, what is next, what comes later." },
}
local function items() local l = {}; for _, e in ipairs(LIST) do local d = M.Get(e[1]); if d and M.Status(e[1]) ~= "notrelevant" then l[#l + 1] = { key = e[1], d = d, why = e[2] } end end return l end
SC.items = items
local function st() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local t = AzerothMentor5DB.m.showcase; if type(t) ~= "table" then t = {}; AzerothMentor5DB.m.showcase = t end return t end
local win
local function show(i)
  local f, l = win, items(); if #l == 0 then return end
  i = math.max(1, math.min(#l, i)); st().at = i; f.at = i
  local e = l[i]; local d = e.d
  pcall(ns.Load, "ui")
  f.ico:SetTexture(d.icon or (I .. "INV_Misc_QuestionMark")); f.name:SetText(d.label or e.key)
  local on = M.Enabled(e.key)
  f.sw:SetLabel(on and "On" or "Off"); f.sw:SetSelected(on)
  local feats = {}; for n, t in ipairs(d.features or {}) do if n <= 6 then feats[#feats + 1] = "- " .. t end end
  f.what:SetText("|cffffd070What it does|r\n" .. (#feats > 0 and table.concat(feats, "\n") or "See its page."))
  f.why:SetText("|cffffd070Why it helps|r\n" .. e.why)
  f.pos:SetText(i .. " / " .. #l)
  for n, b in ipairs(f.strip) do b:SetShown(l[n] ~= nil); if l[n] then b.tex:SetTexture(l[n].d.icon or (I .. "INV_Misc_QuestionMark")); b:SetSelected(n == i); b.tipTitle = l[n].d.label end end
  pcall(M.Load, e.key)
  local list = S.List and S.List(e.key) or {}
  local sp = f.sp
  if #list > 0 and ns.SettingsUI then
    f.optHd:SetText("Options"); f.none:Hide()
    sp:SetHeight((tonumber(ns.SettingsUI.Draw(sp, e.key, (tonumber(f.scroll:GetWidth()) or 480) - 12, function() end)) or 20) + 8)
  else
    f.optHd:SetText("Options"); f.none:Show(); sp:SetHeight(20)
    if sp.sui then for _, b in ipairs(sp.sui.tabs) do b:Hide() end sp.sui.v:Begin(10) end
  end
  f.scroll:SetVerticalScroll(0)
  if ns.Shell and ns.Shell.ScrollBar then ns.Shell.ScrollBar(f.scroll, sp) end
end
local function build()
  local f = W.New({ key = "showcase", title = "Feature showcase", w = 560, h = 640 }); win = f
  local b = f.body
  f.strip = {}
  for n = 1, #LIST do
    local btn = W.Button(b, "", function() show(n) end, 30, 30); btn.noIcon = true
    btn.tex = btn:CreateTexture(nil, "ARTWORK"); btn.tex:SetPoint("TOPLEFT", 3, -3); btn.tex:SetPoint("BOTTOMRIGHT", -3, 3); btn.tex:SetTexCoord(.08, .92, .08, .92)
    btn:SetPoint("TOPLEFT", (n - 1) * 31, 0); f.strip[n] = btn
    W.Tip(btn, "Feature", "Show this feature.", "ANCHOR_BOTTOM")
    btn:HookScript("OnEnter", function(s) if s.tipTitle and GameTooltip:IsShown() then GameTooltip:SetText(s.tipTitle, 1, 1, 1); GameTooltip:AddLine("Show this feature.", .8, .8, .8); GameTooltip:Show() end end)
  end
  f.ico = b:CreateTexture(nil, "ARTWORK"); f.ico:SetSize(40, 40); f.ico:SetPoint("TOPLEFT", 0, -42); f.ico:SetTexCoord(.08, .92, .08, .92)
  f.name = W.text(b, "GameFontNormalLarge", "text"); f.name:SetPoint("LEFT", f.ico, "RIGHT", 10, 0)
  f.sw = W.Button(b, "On", function() local l = items(); local e = l[f.at or 1]; if e then M.SetEnabled(e.key, not M.Enabled(e.key)); show(f.at) end end, 70, 24); f.sw.noIcon = true; f.sw:SetPoint("TOPRIGHT", 0, -50)
  W.Tip(f.sw, "Turn it off or on", "Switches this feature off or on. Off means it does nothing and loads nothing.", "ANCHOR_LEFT")
  f.what = W.text(b, "GameFontHighlightSmall", "text"); f.what:SetPoint("TOPLEFT", 0, -94); f.what:SetWidth(520); f.what:SetJustifyH("LEFT")
  f.why = W.text(b, "GameFontHighlightSmall", "text"); f.why:SetPoint("TOPLEFT", f.what, "BOTTOMLEFT", 0, -10); f.why:SetWidth(520); f.why:SetJustifyH("LEFT")
  f.optHd = W.text(b, "GameFontNormal", "accent"); f.optHd:SetPoint("TOPLEFT", f.why, "BOTTOMLEFT", 0, -12)
  f.scroll = CreateFrame("ScrollFrame", nil, b); f.scroll:EnableMouseWheel(true)
  f.scroll:SetPoint("TOPLEFT", f.optHd, "BOTTOMLEFT", 0, -6); f.scroll:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -10, 36)
  f.sp = CreateFrame("Frame", nil, f.scroll); f.sp:SetSize(500, 10); f.scroll:SetScrollChild(f.sp)
  f.scroll:SetScript("OnMouseWheel", function(sc, dl) local mx = math.max(0, (f.sp:GetHeight() or 0) - (sc:GetHeight() or 0)); sc:SetVerticalScroll(math.max(0, math.min(mx, (sc:GetVerticalScroll() or 0) - dl * 30))) end)
  f.none = W.text(b, "GameFontHighlightSmall", "dim"); f.none:SetPoint("TOPLEFT", f.optHd, "BOTTOMLEFT", 0, -8); f.none:SetText("This feature has no options of its own."); f.none:Hide()
  f.prev = W.Button(b, "Previous", function() show(((f.at or 1) - 2) % math.max(1, #items()) + 1) end, 84, 24); f.prev:SetPoint("BOTTOMLEFT", 0, 4); f.prev.noIcon = true
  f.pos = W.text(b, "GameFontHighlightSmall", "dim"); f.pos:SetPoint("LEFT", f.prev, "RIGHT", 10, 0)
  f.nextb = W.Button(b, "Next", function() show((f.at or 1) % math.max(1, #items()) + 1) end, 84, 24); f.nextb:SetPoint("LEFT", f.prev, "RIGHT", 60, 0); f.nextb.noIcon = true
  f.page = W.Button(b, "Open its page", function() local e = items()[f.at or 1]; if e and ns.Load("ui") then ns.Shell.OpenModule(e.key) end end, 120, 24); f.page:SetPoint("BOTTOMRIGHT", 0, 4)
  W.Tip(f.page, "Its own page", "Opens the feature's page in the Mentor window: preview, test marks and everything here.", "ANCHOR_TOP")
  f.pop = W.Button(b, "", function() local on = S.Get("showcase", "popup"); S.Set("showcase", "popup", not on); show(f.at) end, 150, 24); f.pop:SetPoint("RIGHT", f.page, "LEFT", -6, 0); f.pop.noIcon = true
  W.Tip(f.pop, "Pop up once a day", "Opens this showcase by itself once a day, a minute after login, on a feature you have not seen yet. Off by default.", "ANCHOR_TOP")
  f:HookScript("OnShow", function() local p = S.Get("showcase", "popup"); f.pop:SetLabel(p and "Daily pop-up: On" or "Daily pop-up: Off"); f.pop:SetSelected(p) end)
  return f
end
function SC.Open(key)
  if not ns.Load("ui") then return end
  if not win then build() end
  local l = items(); local at = st().at or 1
  if key then for n, e in ipairs(l) do if e.key == key then at = n end end end
  win:Show(); win:Raise(); show(at)
  local p = S.Get("showcase", "popup"); win.pop:SetLabel(p and "Daily pop-up: On" or "Daily pop-up: Off"); win.pop:SetSelected(p)
end
function SC.Report() local l = items(); local t = { "Feature showcase: " .. #l .. " features" }; for _, e in ipairs(l) do t[#t + 1] = (M.Enabled(e.key) and "on  " or "off ") .. e.key .. "  options: " .. #(S.List and S.List(e.key) or {}) end return table.concat(t, "\n") end
S.Define("showcase", { { key = "popup", default = false, kind = "check", label = "Daily", tip = "Pop up the showcase once a day. A minute after login the Feature showcase opens on a feature you have not seen yet. At most once a day. Off by default." } })
ns.Ev.Login("showcase", function()
  ns.Sched.After(60, function()
    if not M.IsOn("showcase") or not S.Get("showcase", "popup") or ns.Api.InCombat() then return end
    local h = st(); local day = math.floor((_G.time and _G.time() or 0) / 86400); if h.day == day then return end
    h.day = day; h.seen = type(h.seen) == "table" and h.seen or {}
    local l = items(); for n, e in ipairs(l) do if not h.seen[e.key] then h.seen[e.key] = day; h.at = n; SC.Open(); return end end
    h.seen = {}
  end)
end)
ns.Mark("Extras/Showcase")

-- Talent marks (ported from the 4.6 TalentOverlay): on the game's own talent window, a coloured border and a number on each talent of the build you picked,
-- a pulsing gold TAKE on the one to take now, and a dark veil over talents that are not in the build.
-- The game's talent window differs between versions, so talents are found by their icon (and by name when the frame carries one).
-- Everything Mentor draws lives in its own frames under UIParent and is only anchored over the game's buttons. Nothing is parented to the game's (protected)
-- talent frames, so Mentor cannot get in the way of spending points or Apply Changes. No timer runs: it paints when the window opens, when a point is spent or a spec
-- changes, and when you hover a talent. Closing the window hides everything.
local ns = AzerothMentor5NS
local function regions(f) if not f or (f.IsForbidden and f:IsForbidden()) then return {} end local t = { pcall(f.GetRegions, f) }; if not t[1] then return {} end table.remove(t, 1); return t end      -- 5.0.744: some of the game's own pieces may not be read
local O = {}
ns.TalentMarks = O
local T, S, A = ns.Talents, ns.Settings, ns.Api
local FRAMES = { "PlayerTalentFrame", "TalentFrame", "ClassTalentFrame", "PlayerSpellsFrame", "TalentViewerFrame" }
local badges, hooked, veils = {}, {}, setmetatable({}, { __mode = "k" })
local nameOf = setmetatable({}, { __mode = "k" })
local COLORS = { next = { 1, .82, 0 }, later = { .55, .6, .72 }, done = { .45, .62, .45 }, locked = { .76, .47, .47 } }
O.COLORS = COLORS
local function on() return S.Get("talents", "marks") ~= false end
local function dimOn() return S.Get("talents", "dim") ~= false end

local function iconKey(tex)
  if tex == nil then return nil end
  if type(tex) == "number" then return tex end
  if type(tex) == "string" then return (tex:lower():match("([^\\/]+)$") or tex:lower()) end
end
local function nameFromFrame(f)
  local c = { f.name, f.talentName, f.spellName }
  if type(f.talentInfo) == "table" then c[#c + 1] = f.talentInfo.name end
  if type(f.info) == "table" then c[#c + 1] = f.info.name end
  if type(f.talent) == "table" then c[#c + 1] = f.talent.name end
  local sid = f.spellID or f.spellId or (type(f.talentInfo) == "table" and f.talentInfo.spellID)
  if tonumber(sid) then
    local nm = _G.C_Spell and _G.C_Spell.GetSpellName and A.Safe(_G.C_Spell.GetSpellName, sid)
    if not nm and ns.Api.Old.GetSpellInfo then nm = A.Safe(ns.Api.Old.GetSpellInfo, sid) end
    c[#c + 1] = nm
  end
  for _, v in ipairs(c) do if type(v) == "string" and v ~= "" and not A.IsSecret(v) then return v end end
  -- WoW Forever's talent buttons are named after the talent itself (a button called "Reverence")
  local gn = f.GetName and f:GetName(); if type(gn) == "string" and gn ~= "" then return gn end
  return nameOf[f]
end
local function iconsOf(f)
  local out = {}
  for _, r in ipairs(regions(f)) do
    if r.GetObjectType and r:GetObjectType() == "Texture" and r.GetTexture then local k = iconKey(r:GetTexture()); if k then out[#out + 1] = k end end
  end
  for _, key in ipairs({ "icon", "Icon", "texture", "Texture" }) do
    local r = f[key]; if type(r) == "table" and r.GetTexture then local k = iconKey(r:GetTexture()); if k then out[#out + 1] = k end end
  end
  return out
end
local function walk(f, depth, fn)
  if depth > 9 or not f then return end
  local okF, forb = pcall(function() return f.IsForbidden and f:IsForbidden() end); if not okF or forb then return end      -- a protected frame is never touched (asking one can itself fail)
  if fn(f, depth) == false then return end   -- false = do not look inside this frame
  local kids = { pcall(f.GetChildren, f) }; if not kids[1] then return end
  for i = 2, #kids do walk(kids[i], depth + 1, fn) end
end
-- the game's talent window under a name we do not know (WoW Forever's is a custom one): a big shown frame that has an "Unspent Talents" text in it
local found
local function hasUnspentText(f)
  local hit = false
  walk(f, 0, function(x)
    if hit then return false end
    for _, r in ipairs(regions(x)) do
      if r.GetObjectType and r:GetObjectType() == "FontString" then
        local t = r:GetText(); if type(t) == "string" and not A.IsSecret(t) and t:find("Unspent Talent", 1, true) then hit = true; return false end
      end
    end
  end)
  return hit
end
local lastScan = -10
local function discover()
  local function vis(x) if not x or not x.IsVisible or (x.IsForbidden and x:IsForbidden()) then return false end local ok, v = pcall(x.IsVisible, x); return ok and v and true or false end   -- a protected frame is skipped, never called
  if found and vis(found) then return found end
  found = nil
  local now = _G.GetTime and _G.GetTime() or 0
  if now - lastScan < 5 then return nil end           -- the screen scan is costly: at most once every 5 seconds
  lastScan = now
  for _, c in ipairs({ UIParent:GetChildren() }) do
    local okF, forb = pcall(function() return c.IsForbidden and c:IsForbidden() end); if not okF or forb then c = nil end
    if c then
    local okS, big = pcall(function() local w, h = c:GetWidth(), c:GetHeight(); if A.IsSecret(w) or A.IsSecret(h) then return false end return (tonumber(w) or 0) > 300 and (tonumber(h) or 0) > 250 end)   -- sizes of protected frames can be secret values
    if okS and big and vis(c) and hasUnspentText(c) then found = c; break end
    end
  end
  return found
end
local function rootList()
  local out, have = {}, false
  for _, fname in ipairs(FRAMES) do local r = _G[fname]; if r and r.IsVisible and not (r.IsForbidden and r:IsForbidden()) and select(2, pcall(r.IsVisible, r)) then have = true end; out[#out + 1] = r end
  if not have then local d = discover(); if d then out[#out + 1] = d end end
  return out
end
local function spellbookish(f, root)
  local n = f.GetName and f:GetName()
  if type(n) == "string" and (n:find("SpellBook", 1, true) or n:find("Spellbook", 1, true)) then return true end
  if root and (f == root.SpellBookFrame or f == root.SpellbookFrame) then return true end
  if f == _G.SpellBookFrame then return true end
  if f.spellBank ~= nil or f.GetSpellBookItemInfo ~= nil or f.isSpellBookItem then return true end
  return false
end
local function isTalentButton(f)
  if f.nodeInfo or f.nodeID or f.entryInfo or f.entryID or f.talentInfo or f.GetNodeInfo or f.GetSpellID then return true end
  if f.spellID or f.spellId then return true end
  return false
end

-- ---------- drawing ----------
local holder, banner
local function overlayParent()
  if not holder then
    holder = CreateFrame("Frame", nil, UIParent); holder:SetAllPoints(UIParent); holder:EnableMouse(false)
    if holder.SetMouseClickEnabled then pcall(holder.SetMouseClickEnabled, holder, false) end
    if holder.SetMouseMotionEnabled then pcall(holder.SetMouseMotionEnabled, holder, false) end
  end
  return holder
end
local STRATA = { "BACKGROUND", "LOW", "MEDIUM", "HIGH", "DIALOG", "FULLSCREEN", "FULLSCREEN_DIALOG", "TOOLTIP" }
local function stackOver(o, f, add)
  local st = f.GetFrameStrata and f:GetFrameStrata() or "HIGH"
  local idx = 4; for i, n in ipairs(STRATA) do if n == st then idx = i end end
  if o.SetFrameStrata then pcall(o.SetFrameStrata, o, STRATA[math.min(idx + 1, 7)]) end
  pcall(o.SetFrameLevel, o, 100 + (tonumber(add) or 0))
end
local function noMouse(o)
  if o.EnableMouse then o:EnableMouse(false) end
  if o.SetMouseClickEnabled then pcall(o.SetMouseClickEnabled, o, false) end
  if o.SetMouseMotionEnabled then pcall(o.SetMouseMotionEnabled, o, false) end
end
local function badgeFor(f)
  local b = badges[f]; if b then return b end
  b = CreateFrame("Frame", nil, overlayParent())
  b:SetAllPoints(f); stackOver(b, f, 6); b.owner = f
  b.e = {}
  for i = 1, 4 do b.e[i] = b:CreateTexture(nil, "OVERLAY"); b.e[i]:SetColorTexture(.3, 1, .3, 1) end
  b.e[1]:SetPoint("TOPLEFT"); b.e[1]:SetPoint("TOPRIGHT"); b.e[1]:SetHeight(2)
  b.e[2]:SetPoint("BOTTOMLEFT"); b.e[2]:SetPoint("BOTTOMRIGHT"); b.e[2]:SetHeight(2)
  b.e[3]:SetPoint("TOPLEFT"); b.e[3]:SetPoint("BOTTOMLEFT"); b.e[3]:SetWidth(2)
  b.e[4]:SetPoint("TOPRIGHT"); b.e[4]:SetPoint("BOTTOMRIGHT"); b.e[4]:SetWidth(2)
  b.bg = b:CreateTexture(nil, "OVERLAY"); b.bg:SetColorTexture(0, 0, 0, .75); b.bg:SetSize(18, 14); b.bg:SetPoint("TOPLEFT", 0, 0)
  b.t = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); b.t:SetPoint("CENTER", b.bg, "CENTER"); b.t:SetTextColor(.3, 1, .3)
  -- the pick to take now: a pulsing gold glow, a thick border and a TAKE label
  b.glow = b:CreateTexture(nil, "BACKGROUND"); b.glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border"); b.glow:SetBlendMode("ADD")
  b.glow:SetPoint("TOPLEFT", -16, 16); b.glow:SetPoint("BOTTOMRIGHT", 16, -16); b.glow:SetVertexColor(1, .85, .1, .9); b.glow:Hide()
  b.take = b:CreateFontString(nil, "OVERLAY", "GameFontNormal"); b.take:SetPoint("BOTTOM", b, "TOP", 0, 3); b.take:SetText("TAKE"); b.take:SetTextColor(1, .9, .1)
  if b.take.SetShadowOffset then b.take:SetShadowOffset(1, -1) end
  b.take:Hide()
  if b.CreateAnimationGroup then
    local ok, ag = pcall(b.CreateAnimationGroup, b)
    if ok and ag then
      local ok2, a1 = pcall(ag.CreateAnimation, ag, "Alpha")
      if ok2 and a1 then a1:SetFromAlpha(1); a1:SetToAlpha(.25); a1:SetDuration(.55); a1:SetSmoothing("IN_OUT"); ag:SetLooping("BOUNCE"); b.pulse = ag end
    end
  end
  noMouse(b); badges[f] = b
  return b
end
local function showBanner(root, text)
  if not banner then
    banner = CreateFrame("Frame", nil, UIParent)
    banner:SetFrameStrata("HIGH"); banner:SetSize(360, 22)
    banner.bg = banner:CreateTexture(nil, "BACKGROUND"); banner.bg:SetAllPoints(); banner.bg:SetColorTexture(0, 0, 0, .7)
    banner.edge = banner:CreateTexture(nil, "BORDER"); banner.edge:SetPoint("BOTTOMLEFT"); banner.edge:SetPoint("BOTTOMRIGHT"); banner.edge:SetHeight(2); banner.edge:SetColorTexture(.3, 1, .3, 1)
    banner.t = banner:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); banner.t:SetPoint("CENTER"); banner.t:SetTextColor(.3, 1, .3)
  end
  banner:SetParent(overlayParent()); stackOver(banner, root, 20); noMouse(banner)
  banner:ClearAllPoints(); banner:SetPoint("TOP", root, "TOP", 0, -26)
  banner.t:SetText(text); banner:SetWidth((tonumber(banner.t:GetStringWidth()) or 340) + 24); banner:Show()
end
local function veil(f)
  local v = veils[f]
  if not v then
    v = CreateFrame("Frame", nil, overlayParent()); v:SetAllPoints(f); noMouse(v); v.owner = f
    v.t = v:CreateTexture(nil, "OVERLAY"); v.t:SetAllPoints(); v.t:SetColorTexture(0, 0, 0, .55)
    veils[f] = v
  end
  stackOver(v, f, 8); v:SetAlpha(1); v:Show()
end
function O.Hide()
  if banner then banner:Hide() end
  for _, v in pairs(veils) do v:Hide() end
  for _, b in pairs(badges) do b:Hide(); if b.pulse and b.pulse:IsPlaying() then b.pulse:Stop() end end
end

-- 5.0.336: the window can show ANOTHER player's talents (inspect): its title reads "Talents - <name>". Our build marks are for your own talents only.
local function inspecting()
  local me = A.Safe(_G.UnitName, "player")
  local hit = false
  local function textOf(x)
    for _, r in ipairs(regions(x)) do
      if r.GetObjectType and r:GetObjectType() == "FontString" then
        local t = r:GetText()
        if type(t) == "string" and not A.IsSecret(t) then
          local who = t:match("^Talents%s*%-%s*(.+)$")
          if who and who ~= me then hit = true; return true end
        end
      end
    end
  end
  for _, root in ipairs(rootList()) do
    if root and root.IsVisible and root:IsVisible() and not (root.IsForbidden and root:IsForbidden()) then
      walk(root, 7, function(x, d) if hit then return false end if textOf(x) then return false end end)      -- depth 7: only the top three levels of the window are looked at
    end
  end
  return hit
end
-- ---------- paint ----------
local memo
function O.Refresh()
  O.Hide(); O.why = nil
  if not on() then O.why = "marks are off"; return end
  if A.InCombat() then O.why = "in combat"; return end
  if inspecting() then O.why = "this window shows another player's talents"; return end
  local order, icons, bname = T.Order(); if not next(order) then O.why = "no build order"; return end
  local tok, d = T.Def(); if not d then O.why = "no class data"; return end
  local states = T.State(order)
  -- icon file -> talent name (only when unambiguous); built once per icon list
  local byIcon, dup
  if memo and memo.icons == icons then byIcon, dup = memo.byIcon, memo.dup
  else
    byIcon, dup = {}, {}
    for nm, ic in pairs(icons) do local k = iconKey(ic); if byIcon[k] then dup[k] = true else byIcon[k] = nm end end
    memo = { icons = icons, byIcon = byIcon, dup = dup }
  end
  local all = {}
  if d.forever and d.forever.talents then for _, tr in ipairs(d.forever.talents) do for _, e in ipairs(tr.t or {}) do all[e[2]] = true end end end
  for _, tr in ipairs(d.talents or {}) do for _, x in ipairs(tr.talents or {}) do all[x.name] = true end end
  local unspent = T.Unspent()
  local cands, nBadged, seen = {}, 0, {}
  for _, root in ipairs(rootList()) do
    if root and root.IsVisible and root:IsVisible() then
      if root.TalentsFrame and root.TalentsFrame.IsShown and not root.TalentsFrame:IsShown() and root.SpellBookFrame then break end   -- another tab (spellbook) is open
      walk(root, 0, function(f)
        if spellbookish(f, root) then return false end
        if not (f.GetWidth and f.IsShown) then return end
        local w = f:GetWidth() or 0
        if w < 22 or w > 80 then return end
        local nm = nameFromFrame(f)
        if not (nm and order[nm]) then
          for _, k in ipairs(iconsOf(f)) do
            local cand = type(k) == "string" and not dup[k] and (byIcon[k] or byIcon[(k:gsub("%.%w+$", ""))])
            if cand then nm = cand; break end
          end
        end
        local gnm = f.GetName and f:GetName()
        if not (nm and order[nm]) and f:IsVisible() and not seen[f] and ((nm and all[nm]) or (type(gnm) == "string" and all[gnm]) or isTalentButton(f)) then seen[f] = true; cands[#cands + 1] = f end
        if nm and order[nm] and f:IsVisible() then
          nBadged = nBadged + 1
          local b = badgeFor(f); b.t:SetText(order[nm]); b:Show()
          local col = COLORS[states[nm] or "later"]
          for _, e in ipairs(b.e) do e:SetColorTexture(col[1], col[2], col[3], 1) end
          b.t:SetTextColor(col[1], col[2], col[3])
          local isNext = states[nm] == "next"
          local bw = isNext and 4 or 2
          b.e[1]:SetHeight(bw); b.e[2]:SetHeight(bw); b.e[3]:SetWidth(bw); b.e[4]:SetWidth(bw)
          if b.glow then if isNext then b.glow:Show() else b.glow:Hide() end end
          -- it only blinks and says TAKE while you have a point to spend; with 0 unspent it is a steady gold NEXT
          local ready = isNext and unspent > 0
          if b.take then if isNext then b.take:SetText(ready and "TAKE" or "NEXT"); b.take:Show() else b.take:Hide() end end
          if b.pulse then if ready then if not b.pulse:IsPlaying() then b.pulse:Play() end elseif b.pulse:IsPlaying() then b.pulse:Stop(); b:SetAlpha(1) end end
          if not (banner and banner:IsShown()) then showBanner(root, "Azeroth Mentor build" .. (bname and (": " .. bname) or "") .. "  -  GOLD glow = take this one now, grey-blue = later picks") end
        end
      end)
    end
  end
  -- the game's window can close without our hook hearing about it (a parent hides it): while marks are up, look once a second and drop them when no talent window is visible
  if nBadged > 0 then ns.Sched.Every("talentmarks", 1, function() local any = false; for _, r in ipairs(rootList()) do if r and r.IsVisible and not (r.IsForbidden and r:IsForbidden()) and select(2, pcall(r.IsVisible, r)) then any = true end end; if not any then O.Hide(); ns.Sched.Stop("talentmarks") end end, function() return next(badges) ~= nil end) end
  O.dimCount = 0
  if dimOn() and nBadged >= 2 then
    for _, f in ipairs(cands) do veil(f); O.dimCount = O.dimCount + 1 end
    if banner and banner.t and O.dimCount > 0 then local t = banner.t:GetText() or ""; if not t:find("dimmed", 1, true) then banner.t:SetText(t .. "  (" .. O.dimCount .. " dimmed)"); banner:SetWidth((tonumber(banner.t:GetStringWidth()) or 340) + 24) end end
  end
  O.last = { badged = nBadged, candidates = #cands, dimmed = O.dimCount, treeNames = (function() local n = 0; for _ in pairs(all) do n = n + 1 end return n end)(), buildNames = (function() local n = 0; for _ in pairs(order) do n = n + 1 end return n end)() }
end

-- 5.0.712: points you click before Apply Changes: repaint right after the click (and once more, for a slow answer), so NEXT moves on while the mouse stays on the talent
function O.Soon()
  if not on() then return end
  ns.Ev.Coalesce("talentclick", .05, O.Refresh); ns.Sched.After(.35, function() ns.Ev.Coalesce("talentclick", .05, O.Refresh) end)
end
-- remember a talent's name when it is hovered (for frames that carry no name of their own) and add the build line to its tooltip
local function learnHover(f)
  if hooked[f] or not f.HookScript then return end
  hooked[f] = true
  f:HookScript("OnMouseUp", function() O.Soon() end)      -- a point put in or taken out is not applied yet, and the game tells nobody at once: the marks move on with the click
  f:HookScript("OnEnter", function(s)
    local l = _G.GameTooltipTextLeft1; local nm = l and l.GetText and l:GetText()
    if A.IsSecret(nm) then return end
    if type(nm) == "string" and nm ~= "" and nameOf[s] ~= nm then nameOf[s] = nm; ns.Ev.Coalesce("talentmarks", .2, O.Refresh) end
    local gn = s.GetName and s:GetName()
    local key = (type(gn) == "string" and gn ~= "" and gn) or nm
    local order, _, bname = T.Order()
    if on() and key and order[key] and GameTooltip and GameTooltip.AddLine and not inspecting() then
      local st = T.State(order)[key]
      GameTooltip:AddLine(" ")
      local c = COLORS[st or "later"]
      GameTooltip:AddLine("Azeroth Mentor: pick #" .. order[key] .. (bname and (" in " .. bname) or "") .. (st == "next" and "  (take this next)" or st == "done" and "  (done)" or st == "locked" and "  (locked: the game will not let you take it yet)" or ""), c[1], c[2], c[3])
      GameTooltip:Show()
    end
  end)
end
-- the window's frames: paint when it opens, hide when it closes, and learn the hover names once per open
local function attach()
  for _, root in ipairs(rootList()) do
    if root and root.HookScript and not hooked[root] then
      hooked[root] = true
      root:HookScript("OnShow", function() ns.Sched.After(.2, O.Refresh); ns.Sched.After(1, O.Refresh); ns.Sched.After(3, O.Refresh) end)   -- the grid can fill in after the window opens
      root:HookScript("OnHide", O.Hide)
    end
    if root and root.IsShown and root:IsShown() then
      walk(root, 0, function(f) if f.GetWidth and (f:GetWidth() or 0) >= 22 and (f:GetWidth() or 0) <= 80 then learnHover(f) end end)
      ns.Sched.After(.2, O.Refresh); ns.Sched.After(1, O.Refresh); ns.Sched.After(3, O.Refresh)
    end
  end
end
-- called by the module when one of the game's talent-window toggles runs (Core/Modules hooks), and when points or the spec change
function O.OnHook() if on() and not A.InCombat() then ns.Sched.After(.3, attach) end end
local started
function O.Start()
  if started then return end
  started = true
  for _, e in ipairs({ "CHARACTER_POINTS_CHANGED", "PLAYER_TALENT_UPDATE", "ACTIVE_TALENT_GROUP_CHANGED", "TRAIT_CONFIG_UPDATED" }) do
    ns.Ev.On(e, "talentmarks", function() if on() then ns.Ev.Coalesce("talentmarks", .5, O.Refresh) end end)
  end
  for _, e in ipairs({ "TRAIT_NODE_CHANGED", "TRAIT_NODE_CHANGED_PARTIAL", "TRAIT_TREE_CURRENCY_INFO_UPDATED", "PREVIEW_TALENT_POINTS_CHANGED", "PREVIEW_TALENT_PRIMARY_TREE_CHANGED" }) do      -- the game's own word that an unapplied point moved
    ns.Ev.On(e, "talentmarks", function() if on() then local v = false; for _, x in ipairs(rootList()) do if x and x.IsVisible and select(2, pcall(x.IsVisible, x)) == true then v = true end end if v then O.Soon() end end end)
  end
  S.OnChange("talents", "talentmarks", function() O.Refresh() end)
  attach()
end
function O.Status()
  local roots = {}
  for _, fname in ipairs(FRAMES) do local r = _G[fname]; roots[#roots + 1] = fname .. "=" .. ((r and r.IsShown and r:IsShown()) and "shown" or (r and "hidden" or "nil")) end
  local l = O.last
  if found and found.IsShown and found:IsShown() then roots[#roots + 1] = "found by its text=" .. (found.GetName and found:GetName() or "unnamed") end
  return ("talent marks: %s, dim %s | %s | %s"):format(on() and "on" or "off", dimOn() and "on" or "off", table.concat(roots, ", "),
    O.why and ("stopped: " .. O.why) or l and ("last paint: badged %d, candidates %d, dimmed %d, tree names %d, build names %d"):format(l.badged, l.candidates, l.dimmed, l.treeNames, l.buildNames) or "not painted yet (open the game's talent window)")
end
ns.Mark("Class/TalentMarks")

-- Core/Tips: ONE tooltip hook per kind (item, unit, spell); modules add lines through providers, and Tips skips what another addon already shows.
--   ns.Tips.Add("item", owner, function(tt, data, out) ns.Tips.Line(out, "Upgrade +12%", nil, .3, 1, .4) end, prio)   called by the module body when it loads
--   ns.Tips.Want("item", moduleKey)   called at login by Modules for every module that provides a kind (installs the hook, nothing else)
--   ns.Tips.Shows("upgrade", tt)      true when the tooltip already has a line with that word (another addon said it), so the module does not repeat it
-- A module body is loaded the first time a tooltip of its kind is shown (Modules.Load), so it costs nothing until then.
local _, ns = ...
local T = {}
ns.Tips = T

local providers = { item = {}, unit = {}, spell = {}, object = {}, aura = {} }
local wanted = { item = {}, unit = {}, spell = {}, object = {}, aura = {} }
local hooked = {}

function T.Add(kind, owner, fn, prio)
  local l = providers[kind]; if not l then return end
  for i = #l, 1, -1 do if l[i].owner == owner then table.remove(l, i) end end
  l[#l + 1] = { owner = owner, fn = fn, prio = prio or 50 }
  table.sort(l, function(a, b) return a.prio < b.prio end)
end
function T.Remove(owner) for _, l in pairs(providers) do for i = #l, 1, -1 do if l[i].owner == owner then table.remove(l, i) end end end end

function T.Line(out, left, right, r, g, b) out[#out + 1] = { left = left, right = right, r = r or 1, g = g or 1, b = b or 1 } end
-- fine print: a hint line (for example "Hold Shift for the reason") drawn in a small font so it does not compete with the real lines
function T.Small(out, left, r, g, b) out[#out + 1] = { left = left, r = r or .5, g = g or .5, b = b or .55, small = true } end
local function unsmall(tt)
  local list = tt and tt.am5small; if not list then return end
  tt.am5small = nil
  local f, sz, o; if _G.GameTooltipText then f, sz, o = _G.GameTooltipText:GetFont() end
  if not f then return end
  for _, fs in ipairs(list) do pcall(fs.SetFont, fs, f, sz, o) end
end

-- the words already on the tooltip (left and right text, lower case, colour codes removed)
local function text(tt)
  local t = {}
  local name = tt.GetName and tt:GetName()
  local n = tonumber(ns.Api.Safe(tt.NumLines, tt)) or 0
  for i = 1, n do
    for _, side in ipairs({ "TextLeft", "TextRight" }) do
      local fs = name and _G[name .. side .. i]
      local s = fs and fs.GetText and ns.Api.Safe(fs.GetText, fs)
      if type(s) == "string" then t[#t + 1] = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):lower() end
    end
  end
  return table.concat(t, "\n")
end
function T.Shows(word, tt) if not tt then return false end return text(tt):find(tostring(word):lower(), 1, true) ~= nil end

-- run for one tooltip: load the wanting modules (first use), then let each provider add lines
function T.Run(kind, tt, data)
  local want = wanted[kind]; if not want then return end
  unsmall(tt)
  if tt == _G.GameTooltip and ns.Window and ns.Window.Skin then      -- Look > Tooltips: item tooltips (Item theme) and creature, spell and object tooltips (Mob theme) get Mentor's flat themed panel instead of the game's see-through one
    local k = _G.AzerothMentor5DB and _G.AzerothMentor5DB.look or {}
    local pick = kind == "item" and k.tipI or k.tipU
    if pick ~= "game" and k.tip ~= "game" then pcall(ns.Window.Skin, tt) end
  end
  for key in pairs(want) do if ns.Modules.TipOn(key) then ns.Modules.Load(key, true) end end
  local list = providers[kind]; if not list or #list == 0 then return end
  local out = {}
  if kind == "unit" then ns.TipBusy = true end      -- the providers are running: nothing may add bar room until every line is in
  for _, p in ipairs(list) do
    local ok, e = pcall(p.fn, tt, data, out)
    if not ok then ns.Err("tooltip " .. kind .. " (" .. tostring(p.owner) .. ")", e) end
  end
  -- 5.0.299: neighbouring "Mentor:" lines of the same colour become one line (UPGRADE - wear it + Fills an empty slot)
  pcall(function()   -- 5.0.345: a secret string in a line must never break the tooltip
    local i = 1
    while i < #out do
      local a, b = out[i], out[i + 1]
      if type(a.left) == "string" and type(b.left) == "string" and not ns.Api.IsSecret(a.left) and not ns.Api.IsSecret(b.left) and not (a.right or b.right or a.small or b.small)
        and a.left:sub(1, 8) == "Mentor: " and b.left:sub(1, 8) == "Mentor: "
        and math.abs(a.r - b.r) < .02 and math.abs(a.g - b.g) < .02 and math.abs(a.b - b.b) < .02 then
        local rest = b.left:sub(9)
        if a.left:lower():find("wear it", 1, true) then rest = rest:gsub("%s*Wear it%.?$", "") end
        if rest ~= "" then
          if not a.left:find("[%.!%?]$") then a.left = a.left .. "." end
          a.left = a.left .. " " .. rest
        end
        table.remove(out, i + 1)
      else i = i + 1 end
    end
  end)
  if kind == "item" and ns.ItemTip and ns.ItemTip.AddPrices then pcall(ns.ItemTip.AddPrices, out, tt, data, true) end
  if kind == "item" and ns.ItemTip and ns.ItemTip.Trim then local okT, eT = pcall(ns.ItemTip.Trim, out, tt, data); if not okT then ns.Err("tooltip trim", eT) end; if ns.ItemTip.AddPrices then local okP, eP = pcall(ns.ItemTip.AddPrices, out, tt, data); if not okP then ns.Err("tooltip prices", eP) end end end      -- 5.0.714: Mentor's lines, fewer and calmer
  -- 5.0.633: say it once. A new line whose text is already a line of this tooltip (the game, another add-on, or Mentor on an earlier pass over the
  -- same tooltip) or of an earlier new line is dropped. Short lines (under 8 letters) are left alone.
  pcall(function()
    local have = "\n" .. text(tt) .. "\n"
    local seen, i = {}, 1
    while i <= #out do
      local l, drop = out[i], false
      if type(l.left) == "string" and not ns.Api.IsSecret(l.left) then
        local key = l.left:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("^%s+", ""):lower()
        if #key >= 8 then
          local k2 = key .. "\1" .. ((type(l.right) == "string" and not ns.Api.IsSecret(l.right)) and l.right or "")
          if seen[k2] or have:find("\n" .. key .. "\n", 1, true) then drop = true end
          seen[k2] = true
        end
      end
      if drop then table.remove(out, i) else i = i + 1 end
    end
  end)
  local free = out.free; out.free = nil
  if free and out[1] and not out[1].right and free.SetText then      -- a spare empty row on the tooltip takes the first new line instead of a new row
    local l = table.remove(out, 1)
    local _, sz0 = free:GetFont()      -- a row that was made tiny on an earlier redraw gets its normal size back
    if _G.GameTooltipText and (tonumber(sz0) or 12) < 6 then local f1, s1, o1 = _G.GameTooltipText:GetFont(); if f1 then pcall(free.SetFont, free, f1, s1, o1) end end
    pcall(free.SetText, free, l.left); pcall(free.SetTextColor, free, l.r, l.g, l.b)
  elseif free and free.GetFont then      -- nothing to put there: the empty row is made tiny
    local f0, _, fo = free:GetFont(); if f0 then pcall(free.SetFont, free, f0, 1, fo); tt.am5font = true end
  end
  if #out > 0 or free then
    for _, l in ipairs(out) do
      if l.right then tt:AddDoubleLine(l.left, l.right, l.r, l.g, l.b, l.r, l.g, l.b) else
        tt:AddLine(l.left, l.r, l.g, l.b, true)
        if l.small and tt.GetName and tt.NumLines then
          local fs = _G[tt:GetName() .. "TextLeft" .. tostring(tt:NumLines())]
          local f, sz, o = fs and fs.GetFont and fs:GetFont()
          if f then pcall(fs.SetFont, fs, f, math.max(8, math.floor((tonumber(sz) or 12) * 0.75)), o); tt.am5small = tt.am5small or {}; tt.am5small[#tt.am5small + 1] = fs; fs.am5fine = true end      -- am5fine: stays fine print for as long as this tooltip shows (5.0.630)
        end
      end
    end
    -- 5.0.559: the lines Mentor just added had the game's plain font while the lines above them had been given Mentor's tooltip font, so one tooltip showed two sizes.
    -- The tooltip's font pass runs again over the new lines, then the fine-print lines are made small again from their new size.
    if tt == _G.GameTooltip and ns.Window and ns.Window.Skin then
      local k = _G.AzerothMentor5DB and _G.AzerothMentor5DB.look or {}
      local pick = kind == "item" and k.tipI or k.tipU
      if pick ~= "game" and k.tip ~= "game" then
        pcall(ns.Window.Skin, tt)
        local ref = _G.GameTooltipTextLeft2 and select(2, _G.GameTooltipTextLeft2:GetFont())     -- a normal body line: the fine print is three quarters of its size
        if tonumber(ref) and ref >= 8 then
          for _, fs in ipairs(tt.am5small or {}) do
            local f, _, o; if fs.GetFont then f, _, o = fs:GetFont() end
            if f then pcall(fs.SetFont, fs, f, math.max(8, math.floor(ref * 0.75)), o) end
          end
        end
      end
    end
    if tt.Show then tt:Show() end
  end
  if kind == "unit" then ns.TipBusy = nil; if ns.UnitTipPost then ns.UnitTipPost() end end
end

-- the lines the providers would add, without a tooltip (used by the live previews)
function T.Collect(kind, data)
  local out = {}
  for _, p in ipairs(providers[kind] or {}) do local ok, e = pcall(p.fn, nil, data, out); if not ok then ns.Err("tooltip preview (" .. tostring(p.owner) .. ")", e) end end
  return out
end

-- 5.0.706: the "Equipped" tooltips beside an item look like the main one: the same panel, the item's picture and stripe, short stat lines, and the word Equipped on a tab of the same panel.
-- (They were only styled when they showed, and the game fills them again and again while they are up, before the main one has its panel.)
local function tab(tt)
  local h = tt.CompareHeader; if type(h) ~= "table" or not h.GetRegions then return end
  if not h.am5bg then
    for _, r in ipairs({ h:GetRegions() }) do if r.GetObjectType and r:GetObjectType() == "Texture" then r:SetAlpha(0) end end
    h.am5e = ns.Window.RTex(h, "BACKGROUND", -8, "tip", { plus = 1 }); h.am5e:SetAllPoints(); h.am5bg = ns.Window.RTex(h, "BACKGROUND", -7, "tip"); h.am5bg:SetPoint("TOPLEFT", 1, -1); h.am5bg:SetPoint("BOTTOMRIGHT", -1, 1)
    ns.Theme.Watch(h.am5bg, function(bg) local C = ns.Theme.C; local r, g, b = C("panel"); bg:SetColorTexture(r, g, b, .95); r, g, b = C(ns.Theme.Prism() and "rule" or "line"); h.am5e:SetColorTexture(r, g, b, .95) end)
  end
  local l = h.Label; if l and l.SetTextColor then l:SetTextColor(ns.Theme.C("accent")); if ns.Fonts and ns.Theme.Prism() then l.am5role = "body"; pcall(ns.Fonts.Skin, l) end end
end
local EQ = setmetatable({}, { __mode = "k" })
function T.Equipped(tt, data)
  local k = _G.AzerothMentor5DB and _G.AzerothMentor5DB.look or {}; if k.tipI == "game" or k.tip == "game" then if ns.Window.TipRestore then ns.Window.TipRestore(tt) end return end      -- the game's own look: the kept fonts go back
  local E = EQ[tt] or {}; EQ[tt] = E      -- kept beside the tooltip, not on it
  E.data = data
  local function go()
    if E.busy or not (tt.IsShown and (tonumber(tt:NumLines()) or 0) > 0) then return end
    E.busy = true
    pcall(function()
      local d = E.data
      if ns.Modules.TipOn("itemtip") then
        ns.Modules.Load("itemtip", true)
        local link = type(d) == "table" and d.hyperlink; if ns.Api.IsSecret(link) or type(link) ~= "string" then link = nil end
        if not link then local U = _G.TooltipUtil; local _, l = ns.Api.Safe(U and U.GetDisplayedItem or tt.GetItem, tt); link = l end
        if not link and type(d) == "table" and ns.Api.Num(d.id) then link = "item:" .. d.id end
        if link and ns.ItemTip and ns.ItemTip.Paint then tt.am5tipBusy = true; pcall(ns.ItemTip.Paint, tt, link); tt.am5tipBusy = nil end
      end
      pcall(ns.Window.Skin, tt); pcall(tab, tt)
      if ns.ItemTip and ns.ItemTip.Clean then ns.ItemTip.Clean(tt) end      -- the font is on: now the heights are right
      local twin = false      -- the very item you wear beside itself says nothing: see-through, until another item comes
      if ns.Settings.Get("itemtip", "same") ~= false and ns.Modules.TipOn("itemtip") then
        local G = _G.GameTooltip; local _, a = ns.Api.Safe(G.GetItem, G); local b = type(d) == "table" and d.hyperlink; if type(b) ~= "string" then local _, x = ns.Api.Safe(tt.GetItem, tt); b = x end
        twin = type(a) == "string" and type(b) == "string" and not ns.Api.IsSecret(a) and not ns.Api.IsSecret(b) and a:match("item:[%-%d:]+") == b:match("item:[%-%d:]+")
      end
      tt:SetAlpha(twin and 0 or 1)
    end)
    E.lines = tonumber(tt:NumLines()) or 0
    E.busy = nil
  end
  -- 5.0.712: while you hover a bag item the game builds this tooltip again several times a second. The lines added after Mentor's look ("If you replace this item", another addon's prices) were restyled one
  -- picture later, so the text jumped each time. The game shows the tooltip when all its lines are in: the look is applied at that moment, before anything is drawn.
  if not E.hook and _G.hooksecurefunc and tt.Show then E.hook = true; pcall(_G.hooksecurefunc, tt, "Show", function(t) if E.data and not E.busy then E.go() end end) end
  E.go = go
  go()
  if not E.wait then E.wait = true; ns.Sched.After(0, function() E.wait = nil; if tt:IsShown() and (tonumber(tt:NumLines()) or 0) ~= E.lines then go() end end) end      -- only when a line came in without the tooltip being shown again
end
local KIND = { item = "Item", unit = "Unit", spell = "Spell", object = "Object", aura = "UnitAura" }      -- object: world objects such as fishing pools, nodes and chests (the game's Object tooltip type; no older hook)
local function itemData(tt) local _, link = ns.Api.Safe(tt.GetItem, tt); return { link = link } end
local function hook(kind)
  if hooked[kind] then return end
  hooked[kind] = true
  local TDP, E = _G.TooltipDataProcessor, _G.Enum and _G.Enum.TooltipDataType
  if TDP and TDP.AddTooltipPostCall and E and E[KIND[kind]] then
    TDP.AddTooltipPostCall(E[KIND[kind]], function(tt, data) if kind == "item" and (tt == _G.ShoppingTooltip1 or tt == _G.ShoppingTooltip2) then T.Equipped(tt, data) end if tt == GameTooltip or tt == ItemRefTooltip then if kind == "object" then T.objAt = _G.GetTime and GetTime() or 0; T.objVia = "game" end T.Run(kind, tt, kind == "item" and itemData(tt) or data) end end)
  end
  -- 5.0.631: on this game a world object's tooltip (an ore vein, a herb, a chest) does not always come through the game's "Object" call, so Mentor's node
  -- lines (who in the group can mine it) never showed. When a tooltip over the world shows that is not a unit, an item or a spell and the Object call
  -- did not just run, the object lines run from here instead. Once per show.
  if kind == "object" and GameTooltip and GameTooltip.HookScript and not T.objShow then
    T.objShow = true
    GameTooltip:HookScript("OnShow", function(tt)
      local now = _G.GetTime and GetTime() or 0
      if T.objAt and now - T.objAt < 0.3 then return end
      local ow = tt.GetOwner and tt:GetOwner()
      if ow ~= _G.UIParent and ow ~= _G.WorldFrame then      -- another add-on may hold world tooltips on a frame of its own: a gathering line still says what it is
        local l2 = _G.GameTooltipTextLeft2; local s2 = l2 and l2.GetText and l2:GetText()
        if type(s2) ~= "string" or ns.Api.IsSecret(s2) or not (s2:find("Requires Mining", 1, true) or s2:find("Requires Herbalism", 1, true)) then return end
      end
      local okU, _, unit = pcall(tt.GetUnit, tt); if okU and unit then return end
      local okI, _, link = pcall(tt.GetItem, tt); if okI and link then return end
      if tt.GetSpell then local okS, sn = pcall(tt.GetSpell, tt); if okS and sn then return end end
      if (tonumber(tt:NumLines()) or 0) < 1 then return end
      T.objAt = now; T.objVia = "show"
      pcall(T.Run, "object", tt, nil)
    end)
  end
  if TDP and TDP.AddTooltipPostCall and E and E[KIND[kind]] then
  elseif kind == "item" then
    for _, tt in ipairs({ GameTooltip, ItemRefTooltip }) do if tt and tt.HookScript then tt:HookScript("OnTooltipSetItem", function(s) T.Run("item", s, itemData(s)) end) end end
  elseif kind == "unit" and GameTooltip and GameTooltip.HookScript then
    GameTooltip:HookScript("OnTooltipSetUnit", function(s) T.Run("unit", s, nil) end)
  elseif kind == "spell" and GameTooltip and GameTooltip.HookScript then
    GameTooltip:HookScript("OnTooltipSetSpell", function(s) T.Run("spell", s, nil) end)
  end
end
-- tooltips with no kind of their own (pet bar, XP bar, buttons of other addons) get the same themed panel when they show; one OnShow hook, nothing else
local clearHooked
local function hookClear() if clearHooked or not (_G.GameTooltip and _G.GameTooltip.HookScript) then return end clearHooked = true; for _, tt in ipairs({ _G.GameTooltip, _G.ItemRefTooltip }) do if tt and tt.HookScript then pcall(tt.HookScript, tt, "OnTooltipCleared", unsmall) end end end
hookClear()
local skinHooked
function T.SkinAll()
  if skinHooked or not (_G.GameTooltip and _G.GameTooltip.HookScript) then return end
  skinHooked = true
  _G.GameTooltip:HookScript("OnShow", function(tt)
    -- 5.0.506: a tooltip never leaves the screen: it is clamped, and one wider or taller than the screen (a long quest list) is scaled down to fit
    local function fitTip() pcall(function()
      tt:SetClampedToScreen(true)
      -- 5.0.539: lines another addon added after the tooltip was sized (quest lists on the map) can hang below the frame: when the last line is under the frame's bottom, ask the game to size it again
      local nm = tt.GetName and tt:GetName(); local nl = tt.NumLines and tt:NumLines() or 0
      if nm and nl > 0 then
        local fs = _G[nm .. "TextLeft" .. nl]; local fb, tb = fs and fs.GetBottom and fs:GetBottom(), tt:GetBottom()
        if fb and tb and fb < tb - 1 then tt:Show() end
      end
      local ui = _G.UIParent; local uw, uh = ui:GetWidth(), ui:GetHeight()
      if tt.am5fit then tt:SetScale((tt:GetScale() or 1) / tt.am5fit); tt.am5fit = nil end
      local r = tt:GetEffectiveScale() / ui:GetEffectiveScale()
      local fit = math.min(1, (uw - 24) / (tt:GetWidth() * r), (uh - 24) / (tt:GetHeight() * r))
      if fit < 1 then tt.am5fit = fit; tt:SetScale((tt:GetScale() or 1) * fit) end
    end) end
    fitTip(); if ns.Sched and ns.Sched.After then ns.Sched.After(0.05, function() if tt:IsShown() then fitTip() end end) end
    if not (ns.Window and ns.Window.Skin) then return end
    local k = _G.AzerothMentor5DB and _G.AzerothMentor5DB.look or {}
    if k.tipU ~= "game" and k.tip ~= "game" then pcall(ns.Window.Skin, tt) end
  end)
end
if ns.Ev and ns.Ev.On then ns.Ev.On("PLAYER_LOGIN", "tipskin", function() T.SkinAll() end) end
function T.Want(kind, key) if not wanted[kind] then return end wanted[kind][key] = true; hook(kind) end
function T.Hooked(kind) return hooked[kind] == true end
-- ---------- Tidy: text that reads as a page, tooltips that read as a card ----------
-- ns.Tidy.Page(text): a heading (first line, a short line ending in a colon, ALL CAPS) in the accent colour with space above, a numbered step with its number highlighted and a [tag] at the end in
-- blue-green, "Label: value" with the label dimmed, "- item" as a bullet, a very long line split at its sentences. A line that already has colour codes is left alone. Look > Tidy: Off returns the text as written.
-- ns.Tidy.Tip(tt): the same for a Mentor tooltip (never an item, unit or spell tooltip): the title in the accent colour, "Click: ..." hints as their own dim lines under a gap with the key word in
-- the accent colour, "name (note)" with the note dimmed, long lines split. Run once per show (OnShow), then the tooltip is resized.
local Y = {}
ns.Tidy = Y
local function hx(r, g, b) return ("|cff%02x%02x%02x"):format(math.floor(r * 255 + .5), math.floor(g * 255 + .5), math.floor(b * 255 + .5)) end
local function off() local d = _G.AzerothMentor5DB; return d and d.look and d.look.plain and true or false end
local function cols() local c = ns.Theme.AccentRGB(); local dr, dg, db = ns.Theme.C("dim"); return hx(c[1], c[2], c[3]), hx(dr, dg, db) end
local function sentences(line, max)
  if #line <= max or line:find("|c", 1, true) then return line end
  local out, cur, pos = {}, "", 1
  while pos <= #line do
    local _, e = line:find("[%.%?!]%s+", pos)
    local sen = line:sub(pos, e and (e - 1) or #line); pos = (e or #line) + 1
    if #cur > 0 and #cur + #sen + 1 > max then out[#out + 1] = cur; cur = sen else cur = (#cur > 0) and (cur .. " " .. sen) or sen end
  end
  if #cur > 0 then out[#out + 1] = cur end
  return table.concat(out, "\n")
end
function Y.Page(txt)
  txt = tostring(txt or ""); if off() then return txt end
  local ac, dim = cols(); local tag = "|cff6fd0c8"
  local out, prevBlank, n = {}, true, 0
  for line in (txt .. "\n"):gmatch("(.-)\n") do
    n = n + 1
    local plain = line:gsub("^%s+", "")
    if line:find("|c", 1, true) then
    elseif line:match("^%-%-%-") then line = dim .. line .. "|r"
    elseif line:match("^%u[%u%d %p]+$") and #line >= 5 then line = ac .. line .. "|r"
    elseif line:match("^%s*%d+%.%s") then
      local sp, num, body = line:match("^(%s*)(%d+%.)%s+(.*)$")
      local main, tg = body:match("^(.-)%s+(%[[^%]]+%])%s*$")
      if main then body = main .. "  " .. tag .. tg .. "|r" end
      line = sp .. ac .. num .. "|r  " .. sentences(body, 110)
    elseif plain:match("^%- ") then line = line:gsub("^(%s*)%- ", "%1" .. dim .. "\194\183|r ", 1)
    elseif #plain > 0 and #plain <= 60 and (plain:sub(-1) == ":" or (n == 1 and not plain:find("[%.,]"))) then
      line = ((prevBlank or n == 1) and "" or "\n") .. ac .. plain .. "|r"
    else
      local k, v = line:match("^(%s*[%a][^:%.]-):%s+(.+)$")
      if k and #k <= 30 then line = dim .. k .. ":|r " .. sentences(v, 110) else line = sentences(line, 110) end
    end
    prevBlank = plain == ""
    out[#out + 1] = line
  end
  return table.concat(out, "\n")
end
local HINT = { "^Click", "^Right%-click", "^Left%-click", "^Shift", "^Ctrl", "^Alt", "^Drag", "^Hold ", "^Double%-click", "^Mouse wheel", "^Scroll" }
local function isHint(t) for _, p in ipairs(HINT) do if t:find(p) then return true end end return false end
function Y.Tip(tt)
  if off() or not tt or tt.am5tidy then return end
  if (tt.GetItem and tt:GetItem()) or (tt.GetUnit and tt:GetUnit()) or (tt.GetSpell and tt:GetSpell()) then return end
  local nm = tt.GetName and tt:GetName(); if not nm then return end
  local ac, dim = cols(); tt.am5tidy = true
  local changed = false
  for i = 1, (tonumber(tt.NumLines and tt:NumLines()) or 0) do
    local fs = _G[nm .. "TextLeft" .. i]; local t = fs and fs.GetText and fs:GetText()
    if type(t) == "string" and t ~= "" and not t:find("|c", 1, true) and not _G[nm .. "TextRight" .. i]:IsShown() then
      local new = t
      if i == 1 then if fs.SetTextColor then fs:SetTextColor(ns.Theme.C("accent")) end
      elseif isHint(t) then
        local bits = {}
        for sen in (t .. " "):gmatch("(.-%.)%s") do local k, v = sen:match("^([^:]+):%s*(.*)$"); bits[#bits + 1] = k and (ac .. k .. "|r " .. dim .. v:gsub("%.$", "") .. "|r") or (dim .. sen:gsub("%.$", "") .. "|r") end
        if #bits == 0 then local k, v = t:match("^([^:]+):%s*(.*)$"); bits[1] = k and (ac .. k .. "|r " .. dim .. v .. "|r") or (dim .. t .. "|r") end
        new = table.concat(bits, "\n")
      else
        local name, note = t:match("^(.-[%w%]])%s*(%b())%s*$")
        if name and #name >= 3 and #note > 4 then new = name .. "  " .. dim .. note .. "|r" else new = sentences(t, 70) end
      end
      if new ~= t then fs:SetText(new); changed = true end
    end
  end
  if changed then tt:Show() end
end
ns.Mark("Core/Tips")

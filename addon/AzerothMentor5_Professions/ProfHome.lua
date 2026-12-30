-- The top and the bottom of the menu's Professions page (5.0.689, an idea from MasterCrafter Forever, laid out our own way): one line on top (5 skills, 273 points to go, 42 recipes, 1 ready) and a NEXT list
-- under the professions with what to do or get now for each one. Both read what Mentor already knows; nothing runs while the page is closed.
local ns = AzerothMentor5NS
local P, S, A, W = ns.Professions, ns.Settings, ns.Api, ns.Window
if not (P and W) then return end
local H = {}
ns.ProfHome = H
function H.On(k) return S.Get("professions", k) ~= false end
local function C(k) return ns.Theme.C(k) end
local function tipOn(b, title, lines)
  b:SetScript("OnEnter", function(x)
    if x.hot then x.hot:Show() end
    if not GameTooltip then return end
    GameTooltip:SetOwner(x, "ANCHOR_RIGHT"); GameTooltip:SetText(title)
    for _, l in ipairs(type(lines) == "function" and lines() or lines) do if type(l) == "table" then GameTooltip:AddDoubleLine(l[1], l[2], 1, 1, 1, l[3] or .8, l[4] or .82, l[5] or .88) else GameTooltip:AddLine(l, .8, .82, .88, true) end end
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function(x) if x.hot then x.hot:Hide() end if GameTooltip then GameTooltip:Hide() end end)
end
-- the four numbers: { key, value, label, tooltip lines, click }
function H.Stats(have, pick)
  local toGo, lines = 0, {}
  for _, h in ipairs(have) do local left = math.max(0, h.max - h.rank); toGo = toGo + left; lines[#lines + 1] = { h.name, ("%d/%d"):format(h.rank, h.max), left == 0 and 1 or .8, .82, left == 0 and .3 or .88 } end
  local rec, per, ready, rl = 0, {}, nil, {}
  local st = AzerothMentor5DB and AzerothMentor5DB.m and AzerothMentor5DB.m.crafts
  local mine = {}; for _, h in ipairs(have) do mine[h.name:lower()] = true end
  for prof, d in pairs(type(st) == "table" and st or {}) do if type(d) == "table" and type(d.list) == "table" and mine[tostring(prof):lower()] then rec = rec + #d.list; per[#per + 1] = { prof, tostring(#d.list) } end end
  table.sort(per, function(a, b) return a[1] < b[1] end)
  if #per > 0 and ns.Modules.IsOn("crafts") and ns.Modules.Load("crafts") and ns.Crafts then
    local ok, l = pcall(ns.Crafts.Craftable)
    if ok and type(l) == "table" then ready = 0; for _, e in ipairs(l) do if not e.missing then ready = ready + 1; if #rl < 8 then rl[#rl + 1] = { e.name, "x" .. e.n, .4, .9, .45 } end end end end
  end
  -- a row below that says Ready counts here too: the number never says 0 above a craft you can make now
  local okn, nx = pcall(H.NextRows, have); local rn = 0
  if okn and type(nx) == "table" then for _, e in ipairs(nx) do if e[3] == "Ready" then rn = rn + 1; if rn > (ready or 0) and #rl < 8 then rl[#rl + 1] = { e[2], "Ready", .4, .9, .45 } end end end end
  if rn > (ready or 0) then ready = rn end
  per[#per + 1] = #per == 0 and "Open a profession window once and Mentor counts its recipes." or "Counted when you last opened each profession window."
  if #rl == 0 then rl[1] = ready and "Nothing with what is in your bags." or "Open a profession window once and Mentor can tell." end
  lines[#lines + 1] = "Points left until each skill reaches its current cap."
  return {
    { "Skills", tostring(#have), { "Your professions, all in one overview.", "Click: open or close the overview." }, function() pick("ALL") end },
    { "Points", tostring(toGo), lines },
    { "Recipes", rec > 0 and tostring(rec) or "-", per, function() if ns.Modules.Get("profplan") and ns.ProfPlan then ns.ProfPlan.Open() end end },
    { "Ready", ready and tostring(ready) or "-", rl, function() if ns.Modules.Get("crafts") then ns.Shell.OpenModule("crafts") end end },
  }
end
function H.Top(f, w, y, have, picked, pick)      -- returns the height it used
  -- 5.0.765: the one line of numbers became a banner: all your skill points as one figure with a bar, and Skills, Recipes and Ready as chips you can click
  f.pstat = f.pstat or {}; for _, b in ipairs(f.pstat) do b:Hide() end
  if #have == 0 or not H.On("pageStats") or not (ns.PageList and ns.PageList.Hero) then if f.phero then f.phero:Hide() end return 0 end
  local hh = f.phero; if not hh then hh = CreateFrame("Frame", nil, f.page); f.phero = hh end
  hh:ClearAllPoints(); hh:SetPoint("TOPLEFT", 0, y + 2); hh:SetSize(w, 96); hh:Show()
  local st = H.Stats(have, pick); local rank, max, toGo = 0, 0, 0
  for _, h in ipairs(have) do rank = rank + (tonumber(h.rank) or 0); max = max + (tonumber(h.max) or 0); toGo = toGo + math.max(0, (tonumber(h.max) or 0) - (tonumber(h.rank) or 0)) end
  local chips = {}
  for _, e in ipairs(st) do
    if e[1] ~= "Points" and e[2] ~= "-" then
      local tip = { e[1] }; for _, l in ipairs(type(e[3]) == "table" and e[3] or {}) do tip[#tip + 1] = type(l) == "table" and (tostring(l[1]) .. "  " .. tostring(l[2])) or tostring(l) end
      chips[#chips + 1] = { e[1], e[2], e[1] == "Ready" and (tonumber(e[2]) or 0) > 0 and { .38, .85, .42 } or nil, tip, e[4] }
    end
  end
  local p = max > 0 and rank / max or 0
  ns.PageList.Hero(hh, { icon = "Interface\\Icons\\Trade_BlackSmithing", a = ("%d / %d"):format(rank, max), b = "skill points across your " .. #have .. " professions", chips = chips,
    bar = p, barl = math.floor(p * 100) .. "% of the current caps", barr = toGo .. (toGo == 1 and " point to go" or " points to go") }, w, { ns.Theme.C("accent") })
  return 104
end
-- what to do or get now: { icon, text, right, frac (nil = no bar), tip lines, key }
function H.NextRows(have, max)
  local out = {}
  for _, h in ipairs(have) do
    local cur = P.Current(h.key, h.rank, h.max)
    local what, kind = P.WhatNow(h)
    local ic = P.Icon(h.key)
    if cur and kind == "train" then
      out[#out + 1] = { ic, what, ("%d/%d"):format(h.rank, cur.at), h.rank / math.max(1, cur.at), { h.name, "This raises your skill cap." }, h.key }
    elseif cur and h.key ~= "FISHING" then
      local lack = {}
      for _, e in ipairs(P.Needs(h.key, h.rank, h.max)) do if (e.lack or 0) > 0 and not (e.bolt and e.lack > 0 and true) then lack[#lack + 1] = e end end
      if #lack == 0 then
        if kind == "craft" then out[#out + 1] = { ic, what, "Ready", nil, { h.name, "You have everything for this. Open the profession window and craft." }, h.key, true } end
      else
        for i = 1, math.min(2, #lack) do
          local e = lack[i]; local src = P.SrcText(e)
          out[#out + 1] = { e.id and ns.ProfOverlays and ns.ProfOverlays.IconOf and ns.ProfOverlays.IconOf(e.id) or ic, e.name, ("%d/%d"):format(e.have or 0, e.need), (e.have or 0) / math.max(1, e.need), { h.name .. ": " .. what, (src:gsub("^%l", string.upper)) .. "." }, h.key, nil, P.SrcShort(e) }
        end
      end
    end
  end
  while #out > (max or 8) do table.remove(out) end
  local PL = ns.ProfLegacy      -- on top: what your Legacy points change (5.0.704)
  if PL and W.LineOn("professions", "legacy") then
    local top, first = {}, nil
    for _, h in ipairs(have) do
      local o = PL.Advice(h.key, h.rank)
      if o then
        first = first or { o.rank, h.key, 0 }; first[3] = first[3] + math.max(0, o.saved or 0)
        if o.act then top[#top + 1] = { P.Icon(h.key), "Legacy: " .. o.act, o.actB, nil, { h.name, o.tip }, h.key, true } end
      end
    end
    if first then
      local r, n = first[1], first[3]
      table.insert(top, 1, { "Interface\\Icons\\INV_Hammer_20", r and ("Legacy: Working Overtime %d/5"):format(r) or "Legacy: set your points in the Planner", r and n > 0 and (r > 0 and (n .. " fewer crafts") or ("5/5: " .. n .. " fewer")) or "", nil, { "Legacy points", (r or 0) > 0 and "Counted in every craft number, cost and route here." or "Points in Working Overtime raise your skill-up chance by 4% each, so you need fewer crafts." }, first[2], (r or 0) > 0 })
      for i, e in ipairs(top) do table.insert(out, i, e) end
    end
  end
  return out
end
function H.Next(f, w, y, have, picked, pick)      -- returns the height it used
  f.pnext = f.pnext or {}
  local rows = (picked or not H.On("pageNext")) and {} or H.NextRows(have, 8)
  f.pnextH = f.pnextH or W.text(f.page, "GameFontNormalSmall", "accent"); f.pnextL = f.pnextL or f.page:CreateTexture(nil, "ARTWORK")
  f.pnextH:SetShown(#rows > 0); f.pnextL:SetShown(#rows > 0)
  for i = #rows + 1, #f.pnext do f.pnext[i]:Hide() end
  if #rows == 0 then return 0 end
  f.pnextH:ClearAllPoints(); f.pnextH:SetPoint("TOPLEFT", 0, y - 4); f.pnextH:SetText("NEXT")
  local ar, ag, ab = C("accent"); f.pnextL:SetColorTexture(ar, ag, ab, .35); f.pnextL:ClearAllPoints(); f.pnextL:SetPoint("TOPLEFT", 0, y - 19); f.pnextL:SetSize(w, 1)
  for i, e in ipairs(rows) do
    local b = f.pnext[i]
    if not b then
      b = CreateFrame("Button", nil, f.page); f.pnext[i] = b
      b.hot = b:CreateTexture(nil, "BACKGROUND"); b.hot:SetAllPoints(); b.hot:SetColorTexture(1, 1, 1, .05); b.hot:Hide()
      b.ln = b:CreateTexture(nil, "BORDER"); b.ln:SetPoint("BOTTOMLEFT"); b.ln:SetPoint("BOTTOMRIGHT"); b.ln:SetHeight(1); b.ln:SetColorTexture(1, 1, 1, .05)
      b.ic = b:CreateTexture(nil, "ARTWORK"); b.ic:SetSize(15, 15); b.ic:SetPoint("LEFT", 3, 0); b.ic:SetTexCoord(.08, .92, .08, .92)
      b.t = W.text(b, "GameFontHighlightSmall", "text"); b.t:SetPoint("LEFT", 24, 0); b.t:SetJustifyH("LEFT")
      b.r = W.text(b, "GameFontHighlightSmall", "text"); b.r:SetPoint("RIGHT", -4, 0); b.r:SetJustifyH("RIGHT")
      b.s = W.text(b, "GameFontHighlightSmall", "dim"); b.s:SetPoint("RIGHT", -128, 0); b.s:SetJustifyH("RIGHT")
      b.bb = b:CreateTexture(nil, "ARTWORK"); b.bb:SetHeight(4); b.bb:SetWidth(60); b.bb:SetPoint("RIGHT", -58, 0); b.bf = b:CreateTexture(nil, "OVERLAY"); b.bf:SetHeight(4); b.bf:SetPoint("LEFT", b.bb, "LEFT")
    end
    b:Show(); b:ClearAllPoints(); b:SetPoint("TOPLEFT", 0, y - 21 - (i - 1) * 21); b:SetSize(w, 21)
    b.ic:SetTexture(e[1]); b.t:SetText(e[2]); b.t:SetWidth(w - 24 - (e[8] and 225 or 130)); if b.t.SetWordWrap then b.t:SetWordWrap(false) end; if ns.FitText then ns.FitText(b.t, w - 24 - (e[8] and 225 or 130)) end
    b.r:SetText(e[3]); if e[7] then b.r:SetTextColor(.4, .9, .45) else b.r:SetTextColor(C("text")) end
    b.s:SetText(e[8] or "")
    if e[4] then b.bb:Show(); b.bb:SetColorTexture(C("btn")); b.bf:SetShown(e[4] > 0); b.bf:SetWidth(math.max(1, 60 * math.min(1, e[4]))); b.bf:SetColorTexture(ar, ag, ab, 1) else b.bb:Hide(); b.bf:Hide() end
    tipOn(b, e[2], { e[5][1], e[5][2], "Click: open this profession's guide." }); b:SetScript("OnClick", function() pick(e[6]) end)
  end
  return 21 + #rows * 21 + 6
end
ns.Mark("Professions/ProfHome")

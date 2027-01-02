-- Lab/Charts (5.0): the pictures of the Rotation Lab: stat tiles, bars with spell icons, step lists and a column chart of your fights, one set for every tab.
-- Everything is drawn from the lab's own numbers (DamageLab.Entries, Efficiency, FightDps, lastBook, lastMana, LabSession.Build); nothing new is measured and no rule changes.
-- A tab draws its pictures here, and the text it always had sits under them as "Details" (and is still what Copy this page copies).
local ns = AzerothMentor5NS
local R = ns
local L4 = R.L4
local C = {}
R.LabCharts = C

local function DL() return L4.DamageLab end
local function icon(name)
  local t
  if _G.C_Spell and _G.C_Spell.GetSpellTexture then local ok, v = pcall(_G.C_Spell.GetSpellTexture, name); if ok then t = v end end
  if not t and ns.Api.Old.GetSpellTexture then local ok, v = pcall(ns.Api.Old.GetSpellTexture, name); if ok then t = v end end
  if type(t) == "string" or type(t) == "number" then return t end
end
local VERDICT = { better = { "better with it", .5, .9, .5 }, worse = { "better without it", 1, .45, .4 }, same = { "no difference", .62, .64, .7 }, unclear = { "not clear yet", 1, .8, .35 }, few = { "collecting", .62, .64, .7 } }

-- ---------- a drawing context: pooled textures and text on one host frame ----------
local X = {}; X.__index = X
local function ctx(host, w)
  local p = host.pool; if not p then p = { tex = {}, fs = {} }; host.pool = p end
  p.nt, p.nf = 0, 0; p.ng = {}
  local ac = ns.Theme.AccentRGB()
  local c = setmetatable({ p = p, host = host, w = w, y = -4, ar = ac[1], ag = ac[2], ab = ac[3] }, X)
  c.ir, c.ig, c.ib = ns.Theme.C("btn"); c.dr, c.dg, c.db = ns.Theme.C("dim"); c.lr, c.lg, c.lb = ns.Theme.C("line"); c.pr, c.pg, c.pb = ns.Theme.C("inset")
  c.lw, c.bx = 150, 190; c.bwMax = math.max(60, w - c.bx - 56)
  return c
end
function X:tex(layer) local p = self.p; p.nt = p.nt + 1; local t = p.tex[p.nt]; if not t then t = self.host:CreateTexture(nil, layer or "ARTWORK"); p.tex[p.nt] = t end t:SetTexCoord(0, 1, 0, 1); t:SetVertexColor(1, 1, 1); t:SetAlpha(1); t:Show(); return t end
function X:rect(x, y, w, h, r, g, b, a) local t = self:tex(); t:ClearAllPoints(); t:SetPoint("TOPLEFT", self.host, "TOPLEFT", x, y); t:SetSize(math.max(1, w), math.max(1, h)); t:SetColorTexture(r, g, b, a or 1); return t end
-- a colour that fades (5.0.831). These have pools of their own: a texture that once held a gradient is never handed out as a plain one. under = behind the plain pieces, else in front of them
function X:grad(x, y, w, h, dir, r, g, b, a, r2, g2, b2, a2, under)
  local p = self.p; local key = under and "gu" or "gt"; p[key] = p[key] or {}; p.ng = p.ng or {}; p.ng[key] = (p.ng[key] or 0) + 1; local i = p.ng[key]
  local t = p[key][i]; if not t then t = self.host:CreateTexture(nil, under and "BACKGROUND" or "ARTWORK", nil, under and 1 or 3); p[key][i] = t end
  t:ClearAllPoints(); t:SetPoint("TOPLEFT", self.host, "TOPLEFT", x, y); t:SetSize(math.max(1, w), math.max(1, h)); ns.Window.Grad(t, dir, r, g, b, a, r2, g2, b2, a2); t:Show(); return t
end
function X:bar(x, y, w, h, k) self:grad(x, y, w, h, "H", self.ar * .5 * k, self.ag * .5 * k, self.ab * .5 * k, 1, math.min(1, self.ar * 1.1) * k, math.min(1, self.ag * 1.1) * k, math.min(1, self.ab * 1.1) * k, 1) end
function X:icon(tx, x, y, sz) if not tx then return end local t = self:tex(); t:ClearAllPoints(); t:SetPoint("TOPLEFT", self.host, "TOPLEFT", x, y); t:SetSize(sz, sz); t:SetTexture(tx); t:SetTexCoord(.08, .92, .08, .92) end
function X:text(x, y, s, r, g, b, w, font, wrap)
  local p = self.p; p.nf = p.nf + 1; local f = p.fs[p.nf]; if not f then f = self.host:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); p.fs[p.nf] = f end
  f:SetFontObject(font or "GameFontHighlightSmall"); f:SetWordWrap(wrap and true or false); f:Show(); f:ClearAllPoints(); f:SetPoint("TOPLEFT", self.host, "TOPLEFT", x, y)
  if w then f:SetWidth(w) end f:SetJustifyH("LEFT"); f:SetTextColor(r or 1, g or 1, b or 1); f:SetText(s); return f
end
function X:finish()
  local p = self.p
  for i = p.nt + 1, #p.tex do p.tex[i]:Hide() end
  for _, k in ipairs({ "gu", "gt" }) do local l = p[k]; if l then for i = (p.ng[k] or 0) + 1, #l do l[i]:Hide() end end end
  for i = p.nf + 1, #p.fs do p.fs[i]:Hide() end
  return -self.y + 8
end
function X:heading(s, sub)
  self:rect(0, self.y + 2, 3, 20, self.ar, self.ag, self.ab, 1); self:grad(3, self.y + 2, self.w - 11, 20, "H", self.ar, self.ag, self.ab, .28, self.ar, self.ag, self.ab, 0, true)
  self:text(9, self.y + 1, s, 1, 1, 1, self.w - 12, "GameFontNormal")
  self.y = self.y - 22
  if sub then local f = self:text(9, self.y, sub, self.dr, self.dg, self.db, self.w - 12, nil, true); local h = f.GetStringHeight and f:GetStringHeight() or 12; self.y = self.y - math.max(14, math.ceil(h) + 2) end
  self.y = self.y - 4
end
function X:empty(s) self:text(9, self.y, s, self.dr, self.dg, self.db, self.w - 12, nil, true); self.y = self.y - 22 end

-- a row of stat tiles: { label, value, r, g, b }
function X:tiles(list)
  local n = #list; if n == 0 then return end
  local per = math.min(n, math.max(2, math.floor((self.w + 6) / 104)))
  local tw = math.floor((self.w - 8 - (per - 1) * 6) / per); local th = 46
  for i, t in ipairs(list) do
    local col, row = (i - 1) % per, math.floor((i - 1) / per)
    local x, y = col * (tw + 6), self.y - row * (th + 6)
    local cr, cg, cb = t[3] or self.ar, t[4] or self.ag, t[5] or self.ab
    self:grad(x, y, tw, th, "V", cr, cg, cb, .06, cr, cg, cb, .24, true)
    self:rect(x, y, 3, th, t[3] or self.ar, t[4] or self.ag, t[5] or self.ab, 1)
    self:text(x + 10, y - 6, tostring(t[2]), t[3] or 1, t[4] or 1, t[5] or 1, tw - 14, "GameFontNormalLarge")
    self:text(x + 10, y - 28, t[1], self.dr, self.dg, self.db, tw - 14)
  end
  self.y = self.y - math.ceil(n / per) * (th + 6) - 4
end

-- a horizontal bar: icon, name, bar scaled to max, value
function X:barRow(name, tx, val, max, shown, sub)
  self:icon(tx, 4, self.y, 16)
  self:text(26, self.y - 2, name, 1, 1, 1, self.bx - 26 - 8)   -- the name stops short of the bar, never runs under it
  if sub then self:text(26, self.y - 13, sub, self.dr, self.dg, self.db, self.bx - 26 - 8) end
  self:rect(self.bx, self.y - 4, self.bwMax, 9, self.ir, self.ig, self.ib, 1)
  local k = math.max(0, math.min(1, val / math.max(max, 0.001)))
  self:bar(self.bx, self.y - 4, self.bwMax * k, 9, .55 + .45 * k)
  self:text(self.bx + self.bwMax + 6, self.y - 3, shown, 1, 1, 1)
  self.y = self.y - (sub and 28 or 22)
end

-- ---------- sections ----------
function X:tests(maxRows)
  local d = DL(); local ents = {}
  for _, e in ipairs(d.Entries and d.Entries() or {}) do ents[#ents + 1] = e end
  self:heading("Tests: damage per second", "With the spell (bright) against without it (dark). Only fights of the same kind are compared.")
  local mx = 1; for _, e in ipairs(ents) do if e.call ~= "few" or e.m1 then mx = math.max(mx, tonumber(e.m1) or 0, tonumber(e.m2) or 0) end end
  local bx, bw = self.bx, self.bwMax
  if #ents == 0 then self:empty("No test yet. Play normally; the lab picks a spell by itself.") end
  for i, e in ipairs(ents) do
    if i > (maxRows or 10) then break end
    local y = self.y; local v = VERDICT[e.call] or VERDICT.few
    self:icon(icon(e.spell), 4, y, 18)
    self:text(28, y - 1, ((e.label or e.spell or ""):gsub("%s*%b()", "")), 1, 1, 1, bx - 28 - 8)   -- the name stops short of the bars; "testing now" sits on the line below
    if e.now then self:text(28, y - 13, ("%d + %d fights  ·  now"):format(e.n1 or 0, e.n2 or 0), self.ar * .6 + .4, self.ag * .6 + .4, self.ab * .6 + .4, bx - 28 - 8)
    else self:text(28, y - 13, ("%d + %d fights"):format(e.n1 or 0, e.n2 or 0), self.dr, self.dg, self.db, bx - 28 - 8) end
    if e.call == "few" and not e.m1 then
      local frac = math.min(1, ((e.n1 or 0) + (e.n2 or 0)) / 16)
      self:rect(bx, y - 6, bw, 8, self.ir, self.ig, self.ib, 1); if frac > 0 then self:rect(bx, y - 6, bw * frac, 8, self.ar, self.ag, self.ab, .8) end
      self:text(bx + bw + 6, y - 5, ("%d of 16"):format((e.n1 or 0) + (e.n2 or 0)), self.dr, self.dg, self.db)
    else
      local m1, m2 = tonumber(e.m1) or 0, tonumber(e.m2) or 0
      self:rect(bx, y - 1, bw, 7, self.ir, self.ig, self.ib, 1); self:bar(bx, y - 1, bw * m1 / mx, 7, 1)
      self:text(bx + bw + 6, y + 1, ("%.1f"):format(m1), 1, 1, 1)
      self:rect(bx, y - 11, bw, 7, self.ir, self.ig, self.ib, 1); self:rect(bx, y - 11, bw * m2 / mx, 7, self.ar * .45 + self.ir * .55, self.ag * .45 + self.ig * .55, self.ab * .45 + self.ib * .55, 1)
      self:text(bx + bw + 6, y - 9, ("%.1f"):format(m2), self.dr, self.dg, self.db)
      self:text(bx, y - 21, v[1], v[2], v[3], v[4], bw)
    end
    self.y = y - 38
    self:rect(0, self.y + 4, self.w - 8, 1, self.lr, self.lg, self.lb, .5)
  end
end
function X:efficiency()
  local eff = DL().Efficiency and DL().Efficiency() or {}
  self.y = self.y - 8
  self:heading("Damage per mana", "Best first. When mana is short, cast from the top.")
  if #eff == 0 then self:empty("Not enough casts yet (a spell is listed after 5 casts and when the game tells its cost).") end
  local em = 0; for _, e in ipairs(eff) do em = math.max(em, e.dpm) end
  for i, e in ipairs(eff) do if i > 8 then break end self:barRow(e.spell, icon(e.spell), e.dpm, em, ("%.1f"):format(e.dpm)) end
end
function X:fights(n, title)
  self.y = self.y - 10
  local f = DL().FightDps and DL().FightDps(n or 30) or {}
  self:heading(title or "Damage per second, fight by fight", "Your last fights, oldest on the left. The line is the average.")
  if #f < 2 then self:empty("Needs at least 2 recorded fights."); return end
  local ch, cw = 80, self.w - 50
  local top, sum = 1, 0; for _, v in ipairs(f) do top = math.max(top, v); sum = sum + v end
  local avg = sum / #f
  self:rect(40, self.y, cw, ch, self.ir, self.ig, self.ib, 1)
  local bw = cw / #f
  for i, v in ipairs(f) do local h = math.max(1, (ch - 4) * v / top); local q = v >= avg and 1 or .55; self:grad(40 + (i - 1) * bw + 1, self.y - ch + h, math.max(1, bw - 2), h, "V", self.ar * .4, self.ag * .4, self.ab * .4, q, self.ar, self.ag, self.ab, q) end
  self:rect(40, self.y - ch + (ch - 4) * avg / top, cw, 1, 1, 1, 1, .8)
  self:text(0, self.y - 1, ("%.0f"):format(top), self.dr, self.dg, self.db, 36)
  self:text(0, self.y - ch + (ch - 4) * avg / top + 6, ("%.0f"):format(avg), 1, 1, 1, 36)
  self:text(0, self.y - ch + 10, "0", self.dr, self.dg, self.db, 36)
  self.y = self.y - ch - 6
  self:text(40, self.y, ("%d fights, average %.1f, best %.1f"):format(#f, avg, top), self.dr, self.dg, self.db, cw)
  self.y = self.y - 18
end
-- a numbered list of steps, each with its own icon and a small tag
function X:steps(list)
  for i, st in ipairs(list) do
    local x0 = st.icon and 64 or 38
    local tw = self.w - 8 - x0 - 10
    local lines = math.max(1, math.ceil(#tostring(st.text) * 6.2 / tw))
    local h = math.max(30, lines * 13 + 14 + (st.tag and 13 or 0))
    self:rect(0, self.y, self.w - 8, h, self.pr, self.pg, self.pb, 1)
    self:rect(0, self.y, 3, h, self.ar, self.ag, self.ab, 1)
    self:rect(10, self.y - 7, 20, 20, self.ar * .5 + self.pr * .5, self.ag * .5 + self.pg * .5, self.ab * .5 + self.pb * .5, 1)
    self:text(10, self.y - 10, tostring(i), 1, 1, 1, 20, "GameFontNormalSmall"):SetJustifyH("CENTER")
    if st.icon then self:icon(st.icon, 38, self.y - 6, 20) end
    self:text(x0, self.y - 7, st.text, 1, 1, 1, tw, nil, true)
    if st.tag then self:text(x0, self.y - 7 - lines * 13 - 2, st.tag, self.ar * .6 + .4, self.ag * .6 + .4, self.ab * .6 + .4, tw, "GameFontNormalSmall") end
    self.y = self.y - h - 5
  end
end

-- cards: one card per item { dot = {r,g,b} or n = number, title, body, live, bars } with the text wrapped inside the card
function X:cards(list)
  local tw = self.w - 56
  local function lines(txt, w, perChar) return math.max(1, math.ceil(#tostring(txt) * (perChar or 6.1) / w)) end
  for i, it in ipairs(list) do
    local h = 12 + 15
    if it.body then h = h + lines(it.body, tw) * 13 end
    if it.live then h = h + lines(it.live, tw) * 13 + 2 end
    if it.bars then h = h + #it.bars * 14 end
    h = math.max(h + 6, 34)
    self:rect(0, self.y, self.w - 8, h, self.pr, self.pg, self.pb, 1)
    local cr, cg, cb = self.ar, self.ag, self.ab
    if it.dot then cr, cg, cb = it.dot[1], it.dot[2], it.dot[3] end
    self:rect(0, self.y, 3, h, cr, cg, cb, 1)
    if it.n then
      self:rect(10, self.y - 7, 22, 22, self.ar * .5 + self.pr * .5, self.ag * .5 + self.pg * .5, self.ab * .5 + self.pb * .5, 1)
      self:text(10, self.y - 11, tostring(it.n), 1, 1, 1, 22, "GameFontNormalSmall"):SetJustifyH("CENTER")
    elseif it.icon then self:icon(it.icon, 11, self.y - 8, 20)
    else
      self:rect(14, self.y - 10, 12, 12, cr, cg, cb, 1)
    end
    local y = self.y - 7
    self:text(40, y, it.title, 1, 1, 1, tw, "GameFontNormal"); y = y - 17
    if it.body then self:text(40, y, it.body, self.dr, self.dg, self.db, tw, nil, true); y = y - lines(it.body, tw) * 13 end
    if it.live then y = y - 2; self:text(40, y, it.live, self.ar * .6 + .4, self.ag * .6 + .4, self.ab * .6 + .4, tw, nil, true); y = y - lines(it.live, tw) * 13 end
    if it.bars then for _, b in ipairs(it.bars) do
      self:text(40, y, b[1], self.dr, self.dg, self.db, 70)
      local bw = math.max(60, tw - 150); local k = math.max(0, math.min(1, (tonumber(b[2]) or 0) / b[3]))
      self:rect(112, y - 2, bw, 8, self.ir, self.ig, self.ib, 1); if k > 0 then self:rect(112, y - 2, bw * k, 8, self.ar, self.ag, self.ab, 1) end
      self:text(112 + bw + 6, y, ("%d of %d"):format(tonumber(b[2]) or 0, b[3]), 1, 1, 1, 60)
      y = y - 14
    end end
    self.y = self.y - h - 5
  end
end

-- ---------- what each tab shows ----------
local function counts()
  local d = DL(); local c = { better = 0, worse = 0, same = 0, unclear = 0, few = 0, tests = 0 }
  for _, e in ipairs(d.Entries and d.Entries() or {}) do c.tests = c.tests + 1; local k = (e.call == "few" and not e.m1) and "few" or e.call; c[k] = (c[k] or 0) + 1 end
  c.fights = #(d.FightDps and d.FightDps(100000) or {})
  return c
end
local G, A, Rd, Dm = { .5, .9, .5 }, { 1, .8, .35 }, { 1, .45, .4 }, { .62, .64, .7 }
local function tile(label, v, col) return { label, v, col and col[1], col and col[2], col and col[3] } end
local function state()
  local d, N = DL(), L4.NPRec
  return (d and d.On and d.On()) and tile("Lab", "running", G) or tile("Lab", "stopped", Dm), (N and N.On and N.On()) and tile("Recording", "ON", A) or tile("Recording", "off", Dm)
end
local TAB = {}
TAB.charts = function(x) x:tests(); x:efficiency(); x:fights() end
TAB.session = function(x)
  local a, b = state(); local c = counts()
  x:tiles({ a, b, tile("Fights recorded", c.fights), tile("Tests collecting", c.few, A) })
  local bd = L4.LabSession and L4.LabSession.Build and L4.LabSession.Build() or { state = "off", steps = {} }
  x:heading("What to do now", bd.state == "off" and "The lab is off or not available here." or (bd.summary or ""))
  if bd.state == "off" then x:empty("Turn it on in the Options tab.")
  elseif bd.state == "none" or #bd.steps == 0 then x:empty("Nothing needs data right now. Play normally; a new session starts by itself when your level, talents or gear change, or you learn a spell.")
  else x:steps(bd.steps) end
end
TAB.status = function(x)
  local d = DL(); local a, b = state(); local c = counts(); local bl = d.Build and d.Build() or {}
  x:tiles({ tile("Level", bl.lv or "?"), tile("Talent points", bl.tp or "?"), a, b, tile("Tests finished", c.tests - c.few, G), tile("Collecting", c.few, A) })
  x:tests()
end
TAB.rules = function(x)
  local c = counts(); local d = DL()
  local acc = 0; for _, p in ipairs(d.Proposals and d.Proposals() or {}) do if p.state == "accepted" then acc = acc + 1 end end
  x:tiles({ tile("Better with it", c.better, G), tile("Better without", c.worse, Rd), tile("No difference", c.same, Dm), tile("Not clear yet", c.unclear, A), tile("Rules in force", acc) })
  x:tests(); x:efficiency()
end
TAB.spells = function(x)
  local d = DL(); d.BookLines(); local b = d.lastBook or { dmg = {}, quiet = {}, never = {} }
  x:tiles({ tile("With damage", #b.dmg, G), tile("No damage seen", #b.quiet, Dm), tile("Never cast", #b.never, A), tile("Spells looked at", #b.dmg + #b.quiet + #b.never) })
  x:heading("Damage per cast", "Best first, from every measured fight.")
  if #b.dmg == 0 then x:empty("No damaging spell measured yet.") end
  local mx = 0; for _, e in ipairs(b.dmg) do mx = math.max(mx, e[2]) end
  for i, e in ipairs(b.dmg) do
    if i > 12 then break end
    local cost = d.Cost and d.Cost(e[1])
    x:barRow(e[1], icon(e[1]), e[2], mx, ("%.0f"):format(e[2]), ("%d casts%s"):format(e[3], (cost and cost > 0) and ("  ·  %.1f per mana"):format(e[2] / cost) or ""))
  end
end
TAB.mana = function(x)
  local d = DL(); d.ManaLines(); local m = d.lastMana
  if m then x:tiles({ tile("Fights with mana", m.fights), tile("Mana used per fight", m.used .. "%"), tile("Ended below 15%", m.low, m.low > 0 and A or G) }) else x:tiles({ tile("Fights with mana", 0, Dm) }) end
  if m and m.lowDps and m.hiDps then
    x:heading("Running low costs damage?", "Damage per second of fights that ended low on mana against the others.")
    local mx = math.max(m.lowDps, m.hiDps, 1)
    x:barRow("Ended low", nil, m.lowDps, mx, ("%.1f"):format(m.lowDps)); x:barRow("Others", nil, m.hiDps, mx, ("%.1f"):format(m.hiDps))
  end
  x:efficiency()
end
TAB.data = function(x)
  local c = counts(); x:tiles({ tile("Fights recorded", c.fights), tile("Tests", c.tests), tile("Finished", c.tests - c.few, G), tile("Collecting", c.few, A) }); x:fights(40, "Your fights")
end
TAB.rec = function(x)
  local N = L4.NPRec; local c = counts(); local _, b = state()
  local fc = 0; local db = L4.db and L4.db.npRec; if db and db.fights then fc = #db.fights end
  local pr = N and N.Findings and #N.Findings() or 0
  x:tiles({ b, tile("Recorded", fc), tile("Problems found", pr, pr > 0 and A or G) }); x:fights(40, "Recorded fights")
end
TAB.now = function(x)
  local lines = L4.NPRec and L4.NPRec.NowLines and L4.NPRec.NowLines() or {}
  x:tiles({ tile("Rule lines in use", #lines), tile("Fights recorded", counts().fights) })
end
TAB.gear = function(x)
  local lines = DL().GearLines and DL().GearLines() or {}
  x:tiles({ tile("Usable gear lines", math.max(0, #lines - 1)) })
end
TAB.how = function(x)
  local E = L4.LabExplain; local st = E and E.ExplainData and E.ExplainData()
  local a, b = state(); local c = counts()
  x:tiles({ a, b, tile("Fights counted", c.fights), tile("Tests finished", c.tests - c.few, G) })
  x:heading("How the lab works", "It is a game of with and without. Read the steps in order. The bright line in each step is your own number right now.")
  if not st then x:empty("The lab is not available here."); return end
  local list = {}
  for i, s in ipairs(st) do list[#list + 1] = { n = i, title = s[1], body = s[2], live = s[3], bars = s[4] } end
  x:cards(list)
  x:heading("What do I do?")
  local todo = {}; for i, t in ipairs(E.WhatToDo or {}) do todo[#todo + 1] = { n = i, title = t } end
  x:cards(todo)
end
TAB.cover = function(x)
  local E = L4.LabExplain; local cv = E and E.CoverageData and E.CoverageData()
  if not cv then x:tiles({ tile("Coverage", "n/a", Dm) }); x:empty("The lab is not available here."); return end
  local frac = cv.total > 0 and cv.ok / cv.total or 0
  x:tiles({ tile("Checks ok", ("%d of %d"):format(cv.ok, cv.total), frac >= .8 and G or (frac >= .5 and A or Rd)), tile("Fights measured", cv.fights), tile("Spell tests answered", ("%d of %d"):format(cv.decided, cv.tests), cv.decided > 0 and G or A) })
  x:heading("Is the lab getting all the data it can?", "Green is good. Amber is not yet: it says why it matters. Grey is only for your information.")
  local list = {}
  for _, k in ipairs(cv.checks) do list[#list + 1] = { dot = (k.s == "ok" and G) or (k.s == "no" and A) or Dm, icon = (k.s == "ok" and "Interface\\RaidFrame\\ReadyCheck-Ready") or (k.s == "no" and "Interface\\RaidFrame\\ReadyCheck-NotReady") or "Interface\\RaidFrame\\ReadyCheck-Waiting", title = k.label, body = k.detail } end
  x:cards(list)
  x:heading("What to do next", #cv.todo == 0 and "Nothing is missing. Keep playing and the lab keeps learning." or "Most important first.")
  local todo = {}; for i, t in ipairs(cv.todo) do todo[#todo + 1] = { n = i, title = t } end
  x:cards(todo)
  x:heading("How to check the lab yourself")
  local how = {}; for i, t in ipairs(E.HowToCheck or {}) do how[#how + 1] = { n = i, title = t } end
  x:cards(how)
end
TAB.press = function(x)
  local S = L4.LabSmart
  if not S then x:empty("Not loaded."); return end
  local duels, fl = S.Duels()
  local rel, n = S.Spread(); local sk = S.Skipped()
  x:tiles({ tile("Fight to fight spread", rel and ("%.0f%%"):format(rel * 100) or "n/a", rel and (rel > .3 and A or G) or Dm), tile("Tests skipped", #sk, #sk > 0 and A or Dm), tile("Spells compared", #duels, G) })
  x:heading("Press this, in this order", "Built from your own damage per cast. It only changes the rotation when a rule is accepted or very clear.")
  local list = {}
  for i, l in ipairs(S.Policy()) do
    local kind, rest = l:match("^(%a[%a ]-): (.*)$")
    local col = (kind == "Keep" and G) or (kind == "Leave out" and Rd) or (kind == "Not clear yet" and A) or nil
    list[#list + 1] = { n = i, dot = col, title = kind or "Note", body = rest or l }
  end
  x:cards(list)
  if L4.LabPeers then
    x:heading("Others of your class", "From the game's damage meter, over the same fights. A hint decides what the lab tries first; your own fights decide what stays.")
    local pl = {}; for _, l in ipairs(L4.LabPeers.Lines()) do local h = l:match("^Hint: (.*)$"); pl[#pl + 1] = { dot = h and A or Dm, title = h and "Hint" or "Meter", body = h or l } end
    x:cards(pl)
  end
  x:heading("Why some tests are skipped", rel and ("Your damage varies by about %.0f%% from one fight to the next. A test of 8 fights each side can only see a difference of about %.0f%%; 15 each side about %.0f%%."):format(rel * 100, (S.Mde(8) or 0) * 100, (S.Mde(15) or 0) * 100) or "Not enough fights measured yet.")
  local sl = {}
  for _, sp in ipairs(sk) do sl[#sl + 1] = { dot = Dm, icon = icon(sp), title = sp, body = "Too small a part of your damage for a with and without test to show. Answered from damage per cast instead." } end
  if #sl == 0 then sl[1] = { dot = G, title = "No test is skipped" } end
  x:cards(sl)
end
TAB.audit = function(x)
  local TL = L4.LabTimeline; local a = TL and TL.AuditData and TL.AuditData()
  if not a then x:tiles({ tile("Audit", "n/a", Dm) }); x:empty("The lab is not available here."); return end
  if a.tracked == 0 then
    x:tiles({ tile("Timelines stored", 0, A) })
    x:heading("No timelines yet", "From now on the lab records every fight: each cast, each interrupted cast and when your debuffs land and fade. Fight a few mobs and open this page again.")
    return
  end
  local idlePct = a.secs > 0 and a.idleSecs / a.secs * 100 or 0
  x:tiles({ tile("Fights audited", a.fights), tile("Damage left on the table", ("%.0f%%"):format(a.pct), a.pct < 5 and G or (a.pct < 12 and A or Rd)), tile("Standing still", ("%.0f%%"):format(idlePct), idlePct < 8 and G or (idlePct < 20 and A or Rd)) })
  x:heading("Where damage was lost", "Biggest first. Each is an estimate: seconds lost times the damage per second that fight was making.")
  local list = {}
  for i, c in ipairs(a.cats) do
    list[#list + 1] = { dot = (i == 1 and Rd) or A, icon = (c.title:find("interrupt") or c.title:find("cancel")) and "Interface\\Icons\\Spell_Frost_IceShock" or "Interface\\Icons\\Spell_Nature_TimeStop", title = c.title, body = c.tip, live = ("%.0f seconds in %d places, about %d damage%s"):format(c.secs, c.n, math.floor(c.loss + .5), c.top and (" (most: " .. c.top .. ")") or "") }
  end
  if #list == 0 then list[1] = { dot = G, title = "Nothing found", body = "No lost time was found in the stored fights. Keep playing and the audit keeps watching." } end
  x:cards(list)
  local un = {}; for sp, n in pairs(a.unusedDot) do un[#un + 1] = { dot = A, icon = icon(sp), title = sp .. " was never cast", body = ("In %d fights of 15 seconds or more. If it belongs in your rotation, cast it."):format(n) } end
  if #un > 0 then x:heading("Never used"); x:cards(un) end
  local cal = TL.Calibration()
  x:heading("How sure are the numbers", "What your own casts measured. A small plus or minus means the number can be trusted.")
  local cl = {}
  for i, c in ipairs(cal) do
    if i > 8 then break end
    cl[#cl + 1] = { dot = (c.rel <= .05 and G) or (c.rel <= .1 and A) or Rd, icon = icon(c.name), title = ("%s: %d damage per cast, plus or minus %.0f%%"):format(c.name, math.floor(c.mean + .5), c.rel * 100), body = ("From %d casts.%s"):format(c.n, c.need > 0 and (" About " .. c.need .. " more for plus or minus 5%.") or " Good enough.") }
  end
  if #cl == 0 then cl[1] = { dot = Dm, title = "No spell has 3 casts measured on this build yet" } end
  x:cards(cl)
end
C.HasTab = function(k) return TAB[k] ~= nil end

-- draws a tab's pictures into host (width w) and returns the height used
function C.Draw(host, w, tab)
  local x = ctx(host, w)
  local fn = TAB[tab or "charts"]; if fn then fn(x) end
  return x:finish()
end
function C.Hide(host) local p = host.pool; if not p then return end for _, t in ipairs(p.tex) do t:Hide() end for _, f in ipairs(p.fs) do f:Hide() end end

R.Mark("Lab/Charts")

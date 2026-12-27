-- Capture (Dev): one copyable report for calibrating Claude's test renderer against the game. Open the windows you want sampled, then /am5 photo capture.
-- It lists the screen scale, then every text in every open Mentor window (font, size, measured width, box width, cut or not, place), every button size, and a table of
-- known strings measured at sizes 9-14 right after SetFont and again a moment later. Paste the result back; no screenshot needed for the numbers.
local ns = AzerothMentorNS_Guard or AzerothMentor5NS
local CP = {}
ns.Capture = CP
local W = ns.Window

local SAMPLES = { "Bug report", "[x] Errors and log tail", "[x] Header and memory", "Troubleshoot (all on)", "[x] Windows list", "Flight master", "Auction House", "Class trainer", "Remove extras", "Key Bindings", "Undo", "Professions", "Report guide", "The quick brown fox jumps over the lazy dog" }
local function base(p) return (tostring(p or "?"):gsub("^.*[\\/]", "")) end
local function n(v) v = tonumber(v); return v and (("%.1f"):format(v)) or "?" end

local function walk(fr, depth, out, seen)
  if seen[fr] or depth > 12 then return end; seen[fr] = true
  if fr.IsShown and not ns.Api.Yes(fr.IsShown, fr) then return end      -- 5.0.634: read safely (a protected frame can answer with a hidden value)
  local ok, kids = pcall(function() return { fr:GetChildren() } end)
  local okr, regs = pcall(function() return { fr:GetRegions() } end)
  local pad = ("  "):rep(math.min(depth, 6))
  if fr.GetObjectType and fr:GetObjectType() == "Button" then
    local l, t = tonumber(fr:GetLeft()), tonumber(fr:GetTop())
    out[#out + 1] = ("%sBTN %sx%s at %s,%s"):format(pad, n(fr:GetWidth()), n(fr:GetHeight()), n(l), n(t))
  end
  if okr then for _, r in ipairs(regs) do
    if r.GetObjectType and r:GetObjectType() == "FontString" and r:IsShown() then
      local ok2, line = pcall(function()
        local tx = r:GetText(); if type(tx) ~= "string" or tx == "" then return nil end
        local f, s, fl = r:GetFont()
        local tr = r.IsTruncated and r:IsTruncated()
        local shown = tx:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
        return ("%sTXT '%s' %s %s%s sw=%s sh=%s box=%s wrap=%s cut=%s at %s,%s"):format(pad, shown:sub(1, 44), base(f), n(s), (fl and fl ~= "") and ("/" .. fl) or "", n(r:GetStringWidth()), n(r:GetStringHeight()), n(r:GetWidth()), tostring(r.CanWordWrap and r:CanWordWrap() or "?"), tostring(tr), n(r:GetLeft()), n(r:GetTop()))
      end)
      if ok2 and line then out[#out + 1] = line end
    end
  end end
  if ok then for _, c in ipairs(kids) do walk(c, depth + 1, out, seen) end end
end

local function sampleFont()
  local f, s, fl
  for _, w in ipairs(W.all or {}) do
    if w:IsShown() then
      local function find(fr, d)
        if f or d > 8 then return end
        for _, c in ipairs({ fr:GetChildren() }) do
          if c.GetObjectType and c:GetObjectType() == "Button" and c.text and c.text.GetFont then f, s, fl = c.text:GetFont(); if f then return end end
          find(c, d + 1); if f then return end
        end
      end
      pcall(find, w, 0); if f then break end
    end
  end
  if not f then f, s, fl = GameFontHighlightSmall:GetFont() end
  return f, s, fl
end

function CP.Run()
  local out = {}
  local ph = 0; if GetPhysicalScreenSize then local _, h2 = GetPhysicalScreenSize(); ph = h2 end
  local pw = 0; if GetPhysicalScreenSize then pw = (GetPhysicalScreenSize()) end
  out[#out + 1] = ("CAPTURE %s  ui=%s physical=%sx%s effective(UIParent)=%s locale=%s"):format(tostring(ns.version), n(UIParent:GetScale()), tostring(pw), tostring(ph), n(UIParent:GetEffectiveScale()), tostring(GetLocale and GetLocale()))
  local f, s, fl = sampleFont()
  do local ok2, b2 = pcall(W.Button, UIParent, "x", nil, 120, 22); if ok2 and b2 and b2.text then local f2, s2, fl2 = b2.text:GetFont(); if f2 then f, s, fl = f2, s2, fl2 end; b2:Hide() end end
  out[#out + 1] = ("Label font: %s size %s flags %s"):format(tostring(f), n(s), tostring(fl))
  local shown = 0
  local list, seenW = {}, {}
  for _, w in ipairs(W.all or {}) do if not seenW[w] then seenW[w] = true; list[#list + 1] = w end end
  local fr = EnumerateFrames()
  while fr do
    local okn, hit = pcall(function()
      local nm = fr.GetName and fr:GetName()
      return type(nm) == "string" and string.sub(nm, 1, 3) == "AM5" and not seenW[fr] and fr:GetParent() == UIParent
    end)
    if okn and hit then seenW[fr] = true; list[#list + 1] = fr end
    fr = EnumerateFrames(fr)
  end
  for _, w in ipairs(list) do
    if w:IsShown() then
      shown = shown + 1
      out[#out + 1] = ""
      out[#out + 1] = ("WINDOW %s %s %sx%s at %s,%s scale=%s"):format(tostring(w.key), tostring(w.GetName and w:GetName()), n(w:GetWidth()), n(w:GetHeight()), n(w:GetLeft()), n(w:GetTop()), n(w:GetEffectiveScale()))
      walk(w, 0, out, {})
    end
  end
  if shown == 0 then out[#out + 1] = "(no Mentor window was open: open some, then run again)" end
  -- the real button code path: a Mentor button made hidden, each sample string set as its label at three widths
  out[#out + 1] = ""
  out[#out + 1] = "BUTTONS real W.Button label: text | button w | sw (measured) | label box w | cut | label left offset | font"
  local okb, bb = pcall(W.Button, UIParent, "x", nil, 120, 22)
  if okb and bb then
    bb:ClearAllPoints(); bb:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -3000, 0)
    for _, str in ipairs(SAMPLES) do
      for _, bw in ipairs({ 90, 120, 172 }) do
        bb:SetWidth(bw); pcall(bb.SetLabel, bb, str)
        local t = bb.text; local lf, ls = t:GetFont()
        out[#out + 1] = ("  %s | %d | %s | %s | %s | %s | %s %s"):format(str, bw, n(t:GetStringWidth()), n(t:GetWidth()), tostring(t.IsTruncated and t:IsTruncated()), n((tonumber(t:GetLeft()) or 0) - (tonumber(bb:GetLeft()) or 0)), base(lf), n(ls))
      end
    end
    bb:Hide()
  end
  -- known strings, measured twice: right after SetFont, and a moment later
  local probe = UIParent:CreateFontString(nil, "OVERLAY"); probe:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -3000, 0); probe:SetWordWrap(false)
  local rows = {}
  local sizes = { 9, 10, 11, 12, 13, 14 }
  for _, str in ipairs(SAMPLES) do
    local r = { str = str, a = {}, b = {} }
    for _, sz in ipairs(sizes) do
      probe:SetWidth(0); pcall(probe.SetFont, probe, f, sz, fl or ""); probe:SetText(str)
      r.a[#r.a + 1] = n(probe:GetStringWidth())
    end
    rows[#rows + 1] = r
  end
  local head = #out
  out[#out + 1] = ""
  out[#out + 1] = "SAMPLES width right after SetFont, sizes 9 10 11 12 13 14 (second line: a moment later)"
  local function finish()
    for _, r in ipairs(rows) do
      for _, sz in ipairs(sizes) do
        probe:SetWidth(0); pcall(probe.SetFont, probe, f, sz, fl or ""); probe:SetText(r.str)
        r.b[#r.b + 1] = n(probe:GetStringWidth())
      end
      local cutW = {}
      for _, sz in ipairs(sizes) do
        probe:SetFont(f, sz, fl or ""); probe:SetText(r.str); probe:SetWidth(math.max(8, (tonumber(probe:GetStringWidth()) or 0) - 4)); cutW[#cutW + 1] = (probe.IsTruncated and probe:IsTruncated()) and "cut" or "ok"
      end
      out[#out + 1] = ("%s\n   now : %s\n   later: %s\n   4 narrower: %s"):format(r.str, table.concat(r.a, " "), table.concat(r.b, " "), table.concat(cutW, " "))
    end
    -- exact glyph widths: 20 copies of each printable character at size 100 (width / 20 = the advance at size 100), for the fonts Mentor really uses
    local fonts = {}
    local dbl = _G.AzerothMentor5DB and _G.AzerothMentor5DB.look and _G.AzerothMentor5DB.look.font
    if dbl then fonts[#fonts + 1] = { "LOOK " .. base(dbl), dbl } end
    fonts[#fonts + 1] = { "NunitoSans-Bold", "Interface\\AddOns\\AzerothMentor5\\Media\\Fonts\\NunitoSans-Bold.ttf" }
    fonts[#fonts + 1] = { "Outfit-SemiBold", "Interface\\AddOns\\AzerothMentor5\\Media\\Fonts\\Outfit-SemiBold.ttf" }
    fonts[#fonts + 1] = { "FRIZQT", "Fonts\\FRIZQT__.TTF" }
    local SZ = { LOOK = { 8, 9, 10, 11, 12, 13, 14, 16, 18 }, ["Outfit-SemiBold"] = { 10, 11, 12, 13, 14, 16, 18 }, FRIZQT = { 8, 10, 12, 14 } }
    for _, ft in ipairs(fonts) do
      local key = ft[1]:find("^LOOK") and "LOOK" or ft[1]
      for _, sz in ipairs(SZ[key] or {}) do
        local ok3 = pcall(probe.SetFont, probe, ft[2], sz, "")
        if ok3 then
          local row = {}
          for c = 32, 126 do
            probe:SetWidth(0); probe:SetText(string.rep(string.char(c), 20))
            row[#row + 1] = ("%d=%.2f"):format(c, (tonumber(probe:GetStringWidth()) or 0) / 20)
          end
          probe:SetText("Hg"); local lh = tonumber(probe:GetStringHeight()) or 0
          out[#out + 1] = ""
          out[#out + 1] = ("GLYPHS %s size %d, line height %.2f: %s"):format(ft[1], sz, lh, table.concat(row, " "))
        end
      end
    end
    -- how much overflow the game tolerates: a label box d units narrower than its text, cut or not (look font, size 12)
    out[#out + 1] = ""
    out[#out + 1] = "TOLERANCE box = text width + d (d: cut?) size 12"
    local fa = dbl or f
    for _, str in ipairs({ "Bug report", "[x] Errors and log tail", "[x] Header and memory", "Troubleshoot (all on)", "Flight master", "Class trainer" }) do
      local row = {}
      for _, d in ipairs({ 1, 0, -1, -2, -3, -4, -5, -6 }) do
        probe:SetFont(fa, 12, ""); probe:SetWordWrap(false); probe:SetWidth(0); probe:SetText(str)
        local sw = tonumber(probe:GetStringWidth()) or 0
        probe:SetWidth(sw + d); row[#row + 1] = ("%d:%s"):format(d, (probe.IsTruncated and probe:IsTruncated()) and "cut" or "ok")
      end
      out[#out + 1] = ("  %s (sw %s): %s"):format(str, n(probe:GetStringWidth()), table.concat(row, " "))
    end
    probe:SetText(""); probe:Hide()
    if ns.TestWin and ns.TestWin.Copy then ns.TestWin.Copy(table.concat(out, "\n")) end
  end
  if C_Timer and C_Timer.After then C_Timer.After(0.6, finish) else finish() end
end
function CP.Toggle() CP.Run() end

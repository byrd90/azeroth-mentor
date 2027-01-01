-- KeyBoard: the key picture. A keyboard drawn from the plan: each key shows the spell Mentor suggests for it, and what is on that key now.
-- Ported from the 4.6 key window (layers, key colours, a tip per key). Changes keys only by hand (drop a spell, right-click to clear) and only when you allow it (KeyWrite does that, when you allow it).
-- Drag a spell onto a key works (drop it or pick it up and click the key). The 4.6 pop-out copy is not needed: this window already floats on its own.
local ns = AzerothMentor5NS
local K = ns.Keys
local S, A, W = ns.Settings, ns.Api, ns.Window
local B = {}
K.Board = B
local win
local layer = ""      -- "", "SHIFT-", "CTRL-", "ALT-"
local LAYERS = { { "", "None" }, { "SHIFT-", "Shift" }, { "CTRL-", "Ctrl" }, { "ALT-", "Alt" } }
local ROWS = {
  { "`", "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "=" },
  { "Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P" },
  { "A", "S", "D", "F", "G", "H", "J", "K", "L" },
  { "Z", "X", "C", "V", "B", "N", "M" },
}
local INDENT = { 0, .5, .75, 1.25 }       -- how far each row is pushed in, in key widths
local MOVE = { W = true, A = true, S = true, D = true }       -- keys you walk with: never planned
local UNIT, GAP = 36, 3
local function spellIcon(name)
  if not name then return nil end
  if _G.C_Spell and C_Spell.GetSpellTexture then local t = A.Safe(C_Spell.GetSpellTexture, name); if t and not A.IsSecret(t) then return t end end
  if ns.Api.Old.GetSpellTexture then local t = A.Safe(ns.Api.Old.GetSpellTexture, name); if t and not A.IsSecret(t) then return t end end
end
local function spellName(id)
  if _G.C_Spell and C_Spell.GetSpellName then local n = A.Safe(C_Spell.GetSpellName, id); if type(n) == "string" and not A.IsSecret(n) then return n end end
  if ns.Api.Old.GetSpellInfo then local n = A.Safe(ns.Api.Old.GetSpellInfo, id); if type(n) == "string" and not A.IsSecret(n) then return n end end
end
-- what is on a key right now: a spell name, or the other command's name, and where it came from
function B.Now(key)
  local cmd = K.Write.Action(key)
  if cmd == "" then return nil end
  local sp = cmd:match("^SPELL (.+)$")
  if sp then return { spell = sp, text = sp, how = "key" } end
  local slot = K.Write.SlotOf(cmd)
  if slot then
    local c = K.Write.Content(slot)
    if c and c.kind == "spell" and c.id then local n = spellName(c.id); if n then return { spell = n, text = n, how = "bar button" } end end
    if c then return { text = "an item, macro or other button on the bar", how = "bar button", other = true } end
    return { text = "an empty bar button", how = "bar button", empty = true }
  end
  local nice = _G["BINDING_NAME_" .. cmd]
  return { text = (type(nice) == "string" and nice) or cmd, how = "game command", other = true }
end
local function ideaMap()
  local plan = K.Build(); local m = {}
  for _, e in ipairs(plan) do m[e.key] = e end
  return m
end
local COL = { idea = { .35, .7, 1 }, same = { .3, .85, .4 }, other = { 1, .62, .2 }, blocked = { .35, .35, .4 }, free = { .5, .5, .55 } }
local function paint()
  local f = win; if not (f and f:IsShown()) then return end
  local ideas = ideaMap()
  for _, b in ipairs(f.keys) do
    local key = layer .. b.base
    local idea, now = ideas[key], B.Now(key)
    local blocked = MOVE[b.base] and layer == ""
    local kind
    if blocked then kind = "blocked"
    elseif idea and now and now.spell == idea.spell then kind = "same"
    elseif idea and now and not now.empty then kind = "other"
    elseif idea then kind = "idea"
    elseif now and not now.empty then kind = "other" else kind = "free" end
    local c = COL[kind]
    b.edge:SetColorTexture(c[1], c[2], c[3], kind == "free" and .35 or .9)
    local lo, hi = kind == "blocked" and .10 or .16, kind == "free" and .30 or kind == "blocked" and .18 or .42
    W.Grad(b.fill, "V", c[1] * lo, c[2] * lo, c[3] * lo, .97, c[1] * hi, c[2] * hi, c[3] * hi, .97)      -- a key cap, lit from above in the colour of what it is
    local show = (idea and idea.spell) or (now and now.spell)
    local tex = spellIcon(show)
    if tex and not blocked then b.icon:SetTexture(tex); b.icon:Show() else b.icon:Hide() end
    b.label:SetTextColor(c[1], c[2], c[3])
    b.key, b.kind, b.idea, b.now = key, kind, idea, now
  end
  for _, l in ipairs(f.layers) do l:SetSelected(l.prefix == layer) end
  local n, same = 0, 0
  for _, e in pairs(ideas) do n = n + 1; local now = B.Now(e.key); if now and now.spell == e.spell then same = same + 1 end end
  f.sum:SetText(("|cff5ce07a%d|r of %d spells are on their suggested key"):format(same, n)); f.pbg:SetWidth(f.pw); f.pfg:SetWidth(math.max(1, f.pw * (n > 0 and same / n or 0)))
end
local TEXT = { idea = "Suggested, not on the key yet.", same = "Suggested, and it is on this key.", other = "Something else is on this key.", blocked = "You walk with this key: Mentor never uses it.", free = "Free." }
local function tip(b)
  if not GameTooltip then return end
  GameTooltip:SetOwner(b, "ANCHOR_RIGHT"); GameTooltip:SetText(K.Pretty(b.key or b.base), 1, 1, 1)
  GameTooltip:AddLine(TEXT[b.kind or "free"], .75, .75, .8, true)
  if b.idea then GameTooltip:AddLine("Mentor suggests: " .. b.idea.spell, .5, .8, 1, true); GameTooltip:AddLine(K.Why(b.idea), .7, .7, .75, true) end
  if b.now then GameTooltip:AddLine("On it now: " .. b.now.text .. " (" .. b.now.how .. ")", 1, .75, .4, true) end
  GameTooltip:Show()
end
function B.Open()
  if not win then
    local width = 13 * (UNIT + GAP) + 24
    local f = W.New({ key = "keyboard", title = "Key picture", w = width, h = 4 * (UNIT + GAP) + 150 }); win = f
    f.layers, f.keys = {}, {}
    for i, l in ipairs(LAYERS) do
      local b = W.Button(f.body, l[2], function() layer = l[1]; paint() end, 60, 20); b.prefix = l[1]; b:SetPoint("TOPLEFT", (i - 1) * 64, 0); f.layers[i] = b
      W.Tip(b, l[2] .. " layer", "Shows the keys you get when you hold " .. (l[1] == "" and "nothing" or l[2]) .. ".")
    end
    for r, row in ipairs(ROWS) do
      for i, base in ipairs(row) do
        local b = CreateFrame("Button", nil, f.body); b:SetSize(UNIT, UNIT)
        b:SetPoint("TOPLEFT", 4 + (INDENT[r] + i - 1) * (UNIT + GAP), -30 - (r - 1) * (UNIT + GAP))
        b.edge = b:CreateTexture(nil, "BACKGROUND"); b.edge:SetAllPoints()
        b.fill = b:CreateTexture(nil, "BORDER"); b.fill:SetPoint("TOPLEFT", 2, -2); b.fill:SetPoint("BOTTOMRIGHT", -2, 2)
        b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetPoint("TOPLEFT", 2, -2); b.icon:SetPoint("BOTTOMRIGHT", -2, 2); b.icon:SetTexCoord(.08, .92, .08, .92)
        b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.label:SetPoint("TOPLEFT", 4, -3); b.label:SetText(base); b.label:SetShadowColor(0, 0, 0, 1); b.label:SetShadowOffset(1, -1)
        b.shine = b:CreateTexture(nil, "ARTWORK", nil, 2); b.shine:SetPoint("TOPLEFT", 2, -2); b.shine:SetPoint("TOPRIGHT", -2, -2); b.shine:SetHeight(UNIT / 2 - 2); W.Grad(b.shine, "V", 1, 1, 1, 0, 1, 1, 1, .12)
        b.hl = b:CreateTexture(nil, "HIGHLIGHT"); b.hl:SetAllPoints(); b.hl:SetColorTexture(1, 1, 1, .14)
        b.base = base
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        local function done(r, why) if win then win.note:SetText(r and (type(r) == "string" and ("Put " .. r .. " on the key.") or "Cleared.") or why or ""); end B.Dirty(); K.Dirty() end
        b:SetScript("OnReceiveDrag", function(s) if s.key and not (MOVE[s.base] and layer == "") then done(K.Write.DropOnKey(s.key)) end end)
        b:SetScript("OnClick", function(s, btn)
          if not s.key or (MOVE[s.base] and layer == "") then return end
          if btn == "RightButton" then done(K.Write.ClearKey(s.key))
          elseif _G.GetCursorInfo and K.Write.Allowed() and A.Safe(_G.GetCursorInfo) then done(K.Write.DropOnKey(s.key)) end
        end)
        b:SetScript("OnEnter", tip); b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        f.keys[#f.keys + 1] = b
      end
    end
    local ly = -30 - 4 * (UNIT + GAP) - 4
    local x = 4
    for _, k in ipairs({ { "idea", "Suggested" }, { "same", "On the key" }, { "other", "Something else" }, { "free", "Free" } }) do
      local sw = f.body:CreateTexture(nil, "ARTWORK"); sw:SetSize(10, 10); sw:SetPoint("TOPLEFT", x, ly - 2); sw:SetColorTexture(COL[k[1]][1], COL[k[1]][2], COL[k[1]][3], 1)
      local t = f.body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); t:SetPoint("LEFT", sw, "RIGHT", 4, 0); t:SetText(k[2]); x = x + 24 + #k[2] * 6
    end
    f.sum = f.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); f.sum:SetPoint("TOPLEFT", 4, ly - 22); f.sum:SetJustifyH("LEFT")
    f.note = f.body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); f.note:SetPoint("TOPLEFT", 4, ly - 50)
    f.pw = width - 28; f.pbg = f.body:CreateTexture(nil, "ARTWORK"); f.pbg:SetHeight(5); f.pbg:SetPoint("TOPLEFT", 4, ly - 39); f.pbg:SetColorTexture(1, 1, 1, .10); f.pfg = f.body:CreateTexture(nil, "OVERLAY"); f.pfg:SetHeight(5); f.pfg:SetPoint("TOPLEFT", 4, ly - 39); W.Grad(f.pfg, "H", .2, .6, .35, 1, .45, .95, .55, 1); f.note:SetWidth(width - 20); f.note:SetJustifyH("LEFT")
    f.note:SetText("Hover a key for details. Drop a spell on a key to put it there, right-click clears it (needs \"Let Mentor change my keys\").")
  end
  win:Show(); paint()
end
function B.Dirty() if win and win:IsShown() then paint() end end
function B.Report()
  local ideas = ideaMap(); local L = { "Key picture (what is on each suggested key)" }
  local keys = {}; for k in pairs(ideas) do keys[#keys + 1] = k end
  table.sort(keys, function(a, b) return (K.SCORE[a] or 0) > (K.SCORE[b] or 0) end)
  for _, k in ipairs(keys) do
    local e, now = ideas[k], B.Now(k)
    L[#L + 1] = ("%-10s idea: %-24s now: %s"):format(K.Pretty(k), e.spell, now and (now.text .. " (" .. now.how .. ")") or "nothing")
  end
  if #keys == 0 then L[#L + 1] = "(no suggestions: class or spellbook not read yet)" end
  return table.concat(L, "\n")
end
ns.Mark("Keys/KeyBoard")

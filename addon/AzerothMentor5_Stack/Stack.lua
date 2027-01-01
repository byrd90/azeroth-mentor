-- Stack: stacked cards (from 4.6). A card marked stack hangs under the one above it and they move together. A three-bar button in the card's title bar
-- (and Stacked in its ... options) pulls it out or puts it back; the dock's ... has Stack cards for all of them. Loads the first time a stackable card shows.
local ns = AzerothMentor5NS
local W, K, St = ns.Window, ns.Dock, {}
ns.Stack = St
local function dk() return W.cfg("dock") end

function St.Update(nw, key)
  if nw and not nw.stk then
    nw.stk = true
    local function tog()
      local c, l, b = W.cfg("card_" .. key), tonumber((nw:GetLeft())), tonumber((nw:GetBottom()))
      if c.unstacked then c.unstacked = nil else c.unstacked = true; if l and b then c.point, c.rel, c.x, c.y = "BOTTOMLEFT", "BOTTOMLEFT", l - 30, math.max(0, b - 30) end end   -- pulled out: it keeps its own spot, a little off the stack
      St.Update()
    end
    local function tip(b, h, t) b:HookScript("OnEnter", function(x) if GameTooltip then GameTooltip:SetOwner(x, "ANCHOR_BOTTOM"); GameTooltip:SetText(type(h) == "function" and h() or h); GameTooltip:AddLine(t, 1, 1, 1, true); GameTooltip:Show() end end); b:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end) end
    nw.extraOpts[#nw.extraOpts + 1] = { label = function() return "Stacked: " .. (W.cfg("card_" .. key).unstacked and "Off" or "On") end, click = tog }
    local sb = W.Button(nw.head, "", tog, 20, 18); sb:SetPoint("RIGHT", nw.opt, "LEFT", -4, 0); sb.bars = {}    -- three bars: in the stack (click to pull out); one bar: on its own (click to put back)
    for i = 1, 3 do local x = W.fill(sb, "OVERLAY", "accent"); x:SetSize(10, 2); x:SetPoint("CENTER", sb, "CENTER", 0, 4 - (i - 1) * 4); sb.bars[i] = x end
    tip(sb, function() return W.cfg("card_" .. key).unstacked and "Put back in the stack" or "Pull out of the stack" end, "Stacked cards hang under each other, all the same width, and move together. A pulled-out card keeps its own spot.")
    nw.stkb = sb
    local fb = W.Button(nw.head, "", function() dk().stackFold = (not dk().stackFold) or nil; St.Update() end, 46, 18); fb:SetPoint("RIGHT", sb, "LEFT", -4, 0); fb:Hide()   -- on the first card of the stack only
    tip(fb, "Fold or open the stack", "Folded: only this card is open and the others show just their titles. Click again to open them all.")
    nw.stkc = fb
    -- 5.0.661: a card with its title bar off (Stones) is dragged by its body. That saved a spot of its own, but the stack put it back in line on the next
    -- refresh, so it never stayed. Dragging such a card now takes it out of the stack and it keeps the spot you gave it.
    nw:HookScript("OnDragStart", function(s) local c = W.cfg("card_" .. key); s.stkDrag = (c.notitle and not c.locked and not c.unstacked and not dk().nostack) and true or nil end)
    nw:HookScript("OnDragStop", function(s) if s.stkDrag then s.stkDrag = nil; W.cfg("card_" .. key).unstacked = true; St.Update() end end)
    if nw.PlaceFb then nw.PlaceFb() end
  end
  -- 5.0.563: in a fight the game refuses to move or size a card that hangs under one with a secure button (Stones): do it once the fight is over, not a thousand blocked tries
  if ns.Api.InCombat() then
    if not St.waiting then
      St.waiting = true
      ns.Ev.On("PLAYER_REGEN_ENABLED", "stackq", function() St.waiting = nil; ns.Ev.Off("PLAYER_REGEN_ENABLED", "stackq"); St.Update() end)
    end
    return
  end
  local ms = {}
  for _, k in ipairs(K.Cards()) do
    local _, _, w = K.Info(k)
    if w and w.stk then
      local cc = W.cfg("card_" .. k)
      local out = dk().nostack or cc.unstacked
      for i, x in ipairs(w.stkb.bars) do x:SetShown(not out or i == 2) end
      if not out and w:IsShown() == true then ms[#ms + 1] = { k = k, w = w, cc = cc }
      else
        w.stkc:Hide(); if w.PlaceFb then w.PlaceFb() end
        if w.stkW0 then w:SetWidth(w.stkW0); w.stkW0 = nil end      -- 5.0.661: its own width again (it kept the stack's)
        local ap = false
        if cc.stkWas ~= nil then cc.collapsed = cc.stkWas or nil; cc.stkWas = nil; ap = true end        -- left the stack: back to how it was
        if w.stkO then w.head:SetScript("OnDragStart", w.stkO[1]); w.head:SetScript("OnDragStop", w.stkO[2]); w.stkO = nil; ap = true end
        if ap then w:Apply() end
      end
    end
  end
  local fold, mw, top, prev = dk().stackFold, 0
  for i, m in ipairs(ms) do   -- every card after the first is folded to its title while the stack is folded
    if i > 1 and fold then
      if m.cc.stkWas == nil then m.cc.stkWas = m.cc.collapsed or false end
      if not m.cc.collapsed then m.cc.collapsed = true; m.w:Apply() end
    elseif m.cc.stkWas ~= nil then m.cc.collapsed = m.cc.stkWas or nil; m.cc.stkWas = nil; m.w:Apply() end
    mw = math.max(mw, tonumber(m.w:GetWidth()) or 0)
  end
  for i, m in ipairs(ms) do
    local w, k = m.w, m.k
    if m.cc.notitle then if w.stkW0 then w:SetWidth(w.stkW0); w.stkW0 = nil end      -- 5.0.661: a card with no title bar keeps its own width: stretched, it was an unseen strip over the screen
    elseif mw > 0 then w.stkW0 = w.stkW0 or tonumber((w:GetWidth())); w:SetWidth(mw) end                                                                    -- all the same width
    local s = W.cfg("card_stack")
    if not top then
      top = w
      if not s.point then local p, _, rp, x, y = w:GetPoint(); s.point, s.rel, s.x, s.y = p, rp, x, y end
      if not w.dragging then w:ClearAllPoints(); w:SetPoint(s.point, UIParent, s.rel or s.point, s.x or 0, s.y or 0) end      -- not while the stack is being dragged: re-anchoring a moving window snaps it back and drops the drag
    elseif not top.dragging then w:ClearAllPoints(); w:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -3) end
    local t = top
    w.stkO = w.stkO or { w.head:GetScript("OnDragStart"), w.head:GetScript("OnDragStop") }
    w.head:SetScript("OnDragStart", function() if not W.cfg("card_" .. k).locked and not (ns.Api.InCombat() and ns.Api.Yes(t.IsProtected, t)) then t.dragging = true; ns.Api.Drag(t, w.head) end end)     -- dragging any card moves the whole stack
    w.head:SetScript("OnDragStop", function() if not t.dragging then return end t.dragging = nil; t:StopMovingOrSizing(); W.Snap(t); s.point, _, s.rel, s.x, s.y = t:GetPoint() end)
    w.stkc:SetShown(i == 1 and #ms > 1); if w.PlaceFb then w.PlaceFb() end
    if i == 1 then w.stkc:SetLabel((fold and "[+] " or "[-] ") .. #ms) end
    prev = w
  end
  -- every card on whole screen pixels: the top one is snapped, and each card under it takes up the fraction its neighbour's height leaves (a card on a half pixel makes all its text and buttons blurry)
  if top and not top.dragging and W.PixelSnap then
    pcall(W.PixelSnap, top)
    local ph = 768; if _G.GetPhysicalScreenSize then local _, h2 = _G.GetPhysicalScreenSize(); ph = tonumber(h2) or 768 end
    for i = 2, #ms do
      local w = ms[i].w
      pcall(function()
        local t, es = tonumber((w:GetTop())), tonumber((w:GetEffectiveScale())) or 1
        if t and es > 0 then
          local k = es * ph / 768
          local d = math.floor(t * k + .5) / k - t
          if math.abs(d) > 1e-4 then w:ClearAllPoints(); w:SetPoint("TOPLEFT", ms[i - 1].w, "BOTTOMLEFT", 0, -3 + d) end
        end
      end)
      pcall(W.PixelSnap, w)
    end
  end
end
ns.Mark("Stack/Stack")
AzerothMentor5NS.disk = "5.0.828"      -- the version of these files (Core/Lazy.lua: Disk)

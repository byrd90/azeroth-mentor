-- KeyWrite: puts the plan on your keys, only when you turn on "Let Mentor change my keys". Ported from the 4.6 Binder (bar slots are
-- changed as bar buttons, never as key bindings; never in a fight; every run is one Undo step; "Put back" undoes them all).
-- Keys another game command uses are never taken: they are listed as kept. A spell goes on a free key directly, or on the bar button
-- the key already presses. The key picture is KeyBoard.lua; dropping a spell on a key and clearing a key are below.
local ns = AzerothMentor5NS
local K = ns.Keys
local S, A = ns.Settings, ns.Api
local W = {}
K.Write = W
local undo = {}
local MULTI = { MULTIACTIONBAR1BUTTON = 60, MULTIACTIONBAR2BUTTON = 48, MULTIACTIONBAR3BUTTON = 24, MULTIACTIONBAR4BUTTON = 36,
  MULTIACTIONBAR5BUTTON = 144, MULTIACTIONBAR6BUTTON = 156, MULTIACTIONBAR7BUTTON = 168 }
local function ab(name) return (_G.C_ActionBar and _G.C_ActionBar[name]) or _G[name] end
local function slotOf(cmd)
  if type(cmd) ~= "string" then return nil end
  local n = cmd:match("^ACTIONBUTTON(%d+)$")
  if n then
    n = tonumber(n); local f, g = ab("GetActionBarPage"), ab("GetBonusBarOffset")
    local page, bonus = f and A.Num(A.Safe(f)) or 1, g and A.Num(A.Safe(g)) or 0
    if page == 1 and bonus > 0 then return 72 + (bonus - 1) * 12 + n end
    return (page - 1) * 12 + n
  end
  local bar, m = cmd:match("^(MULTIACTIONBAR%dBUTTON)(%d+)$")
  if bar and MULTI[bar] then return MULTI[bar] + tonumber(m) end
end
local function action(key) local a = A.Safe(_G.GetBindingAction, key); return type(a) == "string" and not A.IsSecret(a) and a or "" end
local function onCursor() return _G.GetCursorInfo and A.Safe(_G.GetCursorInfo) ~= nil end
local function pickup(name)
  if _G.C_Spell and _G.C_Spell.PickupSpell then A.Safe(_G.C_Spell.PickupSpell, name) elseif _G.PickupSpell then A.Safe(_G.PickupSpell, name) end
  if onCursor() then return true end
  A.Safe(_G.ClearCursor); return false
end
local function content(slot)
  local kind, id = A.Safe(_G.GetActionInfo, slot)
  if kind == nil or A.IsSecret(kind) then return nil end
  return { kind = kind, id = (not A.IsSecret(id)) and id or nil }
end
-- 5.0.552: a macro or an item on a bar button is never thrown away by a plan: it moves to a free button that has a key (the cursor carries it from the old button to the new one).
local MOVE = { macro = true, item = true }
local BARS = { "ACTIONBUTTON", "MULTIACTIONBAR1BUTTON", "MULTIACTIONBAR2BUTTON", "MULTIACTIONBAR3BUTTON", "MULTIACTIONBAR4BUTTON", "MULTIACTIONBAR5BUTTON", "MULTIACTIONBAR6BUTTON", "MULTIACTIONBAR7BUTTON" }
local function freeSlot(taken)
  for _, b in ipairs(BARS) do
    for n = 1, 12 do
      local cmd = b .. n
      local s = slotOf(cmd)
      if s and not taken[s] and content(s) == nil then
        local k = _G.GetBindingKey and A.Safe(_G.GetBindingKey, cmd)
        if type(k) == "string" and not A.IsSecret(k) and k ~= "" then return s end
      end
    end
  end
  return nil
end
-- a macro on the button that already casts the planned spell counts as that spell being there
local function macroCasts(prev, spell)
  if not (prev and prev.kind == "macro" and prev.id and _G.GetMacroBody and type(spell) == "string") then return false end
  local body = A.Safe(_G.GetMacroBody, prev.id)
  if type(body) ~= "string" or A.IsSecret(body) then return false end
  body = body:lower(); local sp = spell:lower()
  return (body:find("/cast[^\n]-" .. sp:gsub("%p", "%%%0")) or body:find("/use[^\n]-" .. sp:gsub("%p", "%%%0")) or body:find("#showtooltip " .. sp:gsub("%p", "%%%0"))) and true or false
end
local function cursorKind() local k = _G.GetCursorInfo and A.Safe(_G.GetCursorInfo); return (type(k) == "string" and not A.IsSecret(k)) and k or nil end
local function pickupContent(prev)
  if not (prev and prev.id) then return false end
  A.Safe(_G.ClearCursor)
  if prev.kind == "macro" and _G.PickupMacro then A.Safe(_G.PickupMacro, prev.id)
  elseif prev.kind == "item" and _G.PickupItem then A.Safe(_G.PickupItem, prev.id) end
  return onCursor()
end
-- the spell is on the cursor: put it on the button; a macro or item that was there goes to a free keyed button. Returns "ok", "moved" or "blocked" (nothing changed).
local function placeKeeping(slot, prev, taken, batch)
  A.Safe(_G.PlaceAction, slot)
  if prev and MOVE[prev.kind] and onCursor() and cursorKind() == prev.kind then
    local free = freeSlot(taken)
    if free then
      A.Safe(_G.PlaceAction, free); taken[free] = true
      batch[#batch + 1] = { slot = slot, prev = prev }; batch[#batch + 1] = { slot = free, prev = nil }
      A.Safe(_G.ClearCursor); return "moved"
    end
    A.Safe(_G.PlaceAction, slot)      -- nowhere to put it: swap it back, the spell comes off the button again
    A.Safe(_G.ClearCursor); return "blocked"
  end
  A.Safe(_G.ClearCursor)
  batch[#batch + 1] = { slot = slot, prev = prev }; return "ok"
end
local function save() if _G.SaveBindings and _G.GetCurrentBindingSet then A.Safe(_G.SaveBindings, A.Safe(_G.GetCurrentBindingSet) or 1) end end
W.Action, W.SlotOf, W.Content = action, slotOf, content   -- the key picture reads what is on each key with the same helpers
function W.Allowed() return S.Get("keys", "allow") == true end
function W.Can()
  if not W.Allowed() then return false, "Mentor only suggests keys. Turn on \"Let Mentor change my keys\" in the Keys settings to let it write them." end
  if A.InCombat() then return false, "You're in a fight - keys can't change right now." end
  if not _G.SetBinding then return false, "This game cannot change keys from here." end
  return true
end
-- put the plan on your keys: returns written, kept (other command uses the key), already there, failed
function W.Run(only)      -- only = { [spell name] = true }: write just those spells (5.0.796, newly learned ones); nil writes the whole plan
  local ok, why = W.Can(); if not ok then return nil, why end
  local plan = K.Build()
  if only then local part = {}; for _, e in ipairs(plan) do if only[e.spell] then part[#part + 1] = e end end plan = part end
  local batch, w, kept, same, fail = {}, 0, {}, 0, 0
  local moved, taken = 0, {}
  for _, e in ipairs(plan) do local sl = slotOf(action(e.key)); if sl then taken[sl] = true end end      -- buttons the plan writes to: never the new home of a moved macro
  for _, e in ipairs(plan) do
    local cur = action(e.key)
    local slot = slotOf(cur)
    if cur == "SPELL " .. e.spell then same = same + 1
    elseif cur == "" then
      if A.Safe(_G.SetBinding, e.key, "SPELL " .. e.spell) == false then fail = fail + 1
      else batch[#batch + 1] = { key = e.key, prev = "" }; w = w + 1 end
    elseif slot then
      local prev = content(slot)
      if macroCasts(prev, e.spell) then same = same + 1
      elseif pickup(e.spell) then
        local r = placeKeeping(slot, prev, taken, batch)      -- what was on the button: a spell is dropped (Undo puts it back), a macro or item is moved
        if r == "blocked" then kept[#kept + 1] = K.Pretty(e.key) .. " (holds your " .. tostring(prev.kind) .. ", no free key to move it to)"
        else w = w + 1; if r == "moved" then moved = moved + 1 end end
      else fail = fail + 1 end
    else kept[#kept + 1] = K.Pretty(e.key) end
  end
  local before = #batch
  if not only then W.TrimCopies(batch) end
  local trimmed = #batch - before
  W.Log("apply", ("write plan: %d planned, %d written, %d same, %d kept, %d failed"):format(#plan, w, same, #kept, fail))
  if #batch > 0 then save(); undo[#undo + 1] = batch; if #undo > 20 then table.remove(undo, 1) end end
  return { written = w, kept = kept, same = same, failed = fail, trimmed = trimmed, moved = moved }
end
-- ---- key planner log (ported from 4.6 KP.Log): only while Debug logging is on, never in a fight, character and realm names scrubbed
local klog, kn, LOG_MAX = {}, 0, 300
local function scrub(t)
  t = tostring(t)
  local pn = _G.UnitName and A.Safe(_G.UnitName, "player")
  if type(pn) == "string" and not A.IsSecret(pn) and #pn > 1 then t = t:gsub(pn:gsub("%p", "%%%0"), "<character>") end
  local rn = _G.GetRealmName and A.Safe(_G.GetRealmName)
  if type(rn) == "string" and not A.IsSecret(rn) and #rn > 1 then t = t:gsub(rn:gsub("%p", "%%%0"), "<realm>") end
  return (t:gsub("Player%-[%w%-]+", "<character>"))
end
function W.Log(kind, msg)
  if not ns.logOn or A.InCombat() then return end
  kn = kn + 1
  klog[(kn - 1) % LOG_MAX + 1] = ("[%.1f] %s %s"):format(_G.GetTime and _G.GetTime() or 0, kind, scrub(msg))
end
function W.LogText()
  local out = { "Key planner log (character and realm names removed)", "logging=" .. (ns.logOn and "on" or "off") }
  local first = math.max(1, kn - LOG_MAX + 1)
  for i = first, kn do local e = klog[(i - 1) % LOG_MAX + 1]; if e then out[#out + 1] = e end end
  if #out == 2 then out[#out + 1] = "(empty: turn Debug log on in Debug tools, then write, undo or remove extras, then copy this again)" end
  return table.concat(out, "\n")
end
local function revert(e)
  if e.slot then
    if e.prev and e.prev.kind == "spell" and e.prev.id and pickup(e.prev.id) then A.Safe(_G.PlaceAction, e.slot); A.Safe(_G.ClearCursor)
    elseif e.prev and MOVE[e.prev.kind] and pickupContent(e.prev) then A.Safe(_G.PlaceAction, e.slot); A.Safe(_G.ClearCursor)
    else A.Safe(_G.PickupAction, e.slot); A.Safe(_G.ClearCursor) end
  elseif e.key then
    if e.prev and e.prev ~= "" then A.Safe(_G.SetBinding, e.key, e.prev) else A.Safe(_G.SetBinding, e.key) end
  end
end
function W.Undo()
  local ok, why = W.Can(); if not ok then return nil, why end
  local b = table.remove(undo); if not b then return nil, "Nothing to undo." end
  for i = #b, 1, -1 do revert(b[i]) end
  W.Log("undo", "undid " .. #b .. " change(s)")
  save(); return #b
end
function W.PutBack()
  local ok, why = W.Can(); if not ok then return nil, why end
  local n = 0
  while #undo > 0 do local c = W.Undo(); if not c then break end n = n + c end
  return n
end
function W.Steps() return #undo end
function W.Text(r, why)
  if not r then return why end
  local t = ("%d key%s written, %d already right"):format(r.written, r.written == 1 and "" or "s", r.same)
  if #r.kept > 0 then t = t .. ("; kept (another command uses it): %s"):format(table.concat(r.kept, ", ")) end
  if (r.moved or 0) > 0 then t = t .. ("; moved %d macro%s or item%s to a free key instead of replacing %s"):format(r.moved, r.moved == 1 and "" or "s", r.moved == 1 and "" or "s", r.moved == 1 and "it" or "them") end
  if (r.trimmed or 0) > 0 then t = t .. ("; removed %d extra cop%s"):format(r.trimmed, r.trimmed == 1 and "y" or "ies") end
  if r.failed > 0 then t = t .. ("; %d could not be placed"):format(r.failed) end
  return t
end
-- ---- by hand (ported from 4.6 DropOnKey / right-click clear): drop a spell from the cursor onto a key, or clear a key. One Undo step each.
function W.DropOnKey(key)
  local ok, why = W.Can(); if not ok then return nil, why end
  local info = _G.GetCursorInfo and { A.Safe(_G.GetCursorInfo) } or {}
  if info[1] ~= "spell" then return nil, "Pick a spell up from your spellbook (P) first, then click the key." end
  local id
  for i = #info, 2, -1 do if type(info[i]) == "number" and not A.IsSecret(info[i]) and info[i] > 1000 then id = info[i]; break end end
  local name = id and ((_G.C_Spell and _G.C_Spell.GetSpellName and A.Safe(_G.C_Spell.GetSpellName, id)) or (ns.Api.Old.GetSpellInfo and A.Safe(ns.Api.Old.GetSpellInfo, id)))
  if type(name) ~= "string" or A.IsSecret(name) then return nil, "Could not read that spell." end
  local cur = action(key)
  local slot = slotOf(cur)
  local entry
  if cur == "" then
    if A.Safe(_G.SetBinding, key, "SPELL " .. name) == false then return nil, "That key could not be set." end
    entry = { key = key, prev = "" }
  elseif slot then
    local prev = content(slot)
    local taken = {}
    for _, e in ipairs(K.Build()) do local sl = slotOf(action(e.key)); if sl then taken[sl] = true end end
    taken[slot] = true
    local b = {}
    local r = placeKeeping(slot, prev, taken, b)
    if r == "blocked" then return nil, "That button holds your " .. tostring(prev.kind) .. " and no free key is left to move it to, so it stays." end
    undo[#undo + 1] = b; if #undo > 20 then table.remove(undo, 1) end
    save(); W.Log("drop", name .. " on " .. K.Pretty(key))
    return name
  else
    return nil, "Another game command uses this key, so Mentor leaves it."
  end
  A.Safe(_G.ClearCursor)
  undo[#undo + 1] = { entry }; if #undo > 20 then table.remove(undo, 1) end
  save(); W.Log("drop", name .. " on " .. K.Pretty(key))
  return name
end
function W.ClearKey(key)
  local ok, why = W.Can(); if not ok then return nil, why end
  local cur = action(key)
  if cur == "" then return nil, "Nothing on that key." end
  local slot = slotOf(cur)
  local entry
  if slot then entry = { slot = slot, prev = content(slot) }; A.Safe(_G.PickupAction, slot); A.Safe(_G.ClearCursor)
  elseif cur:find("^SPELL ") then entry = { key = key, prev = cur }; A.Safe(_G.SetBinding, key)
  else return nil, "Another game command uses this key, so Mentor leaves it." end
  undo[#undo + 1] = { entry }; if #undo > 20 then table.remove(undo, 1) end
  save(); W.Log("clear", K.Pretty(key))
  return true
end
-- ---- extra copies (ported from 4.6 RemoveExtraCopies): a spell on more than one key. Keeps the planned key, asks first, Undo puts it back.
local function spellOfCmd(cmd)
  local sp = cmd:match("^SPELL (.+)$"); if sp then return sp end
  local slot = slotOf(cmd)
  if slot then
    local c = content(slot)
    if c and c.kind == "spell" and c.id then
      local n = _G.C_Spell and _G.C_Spell.GetSpellName and A.Safe(_G.C_Spell.GetSpellName, c.id) or (ns.Api.Old.GetSpellInfo and A.Safe(ns.Api.Old.GetSpellInfo, c.id))
      if type(n) == "string" and not A.IsSecret(n) then return n, slot end
    end
  end
end
function W.Duplicates()
  local by, seen = {}, {}
  local n = _G.GetNumBindings and A.Safe(_G.GetNumBindings) or 0
  if A.IsSecret(n) or type(n) ~= "number" then return {} end
  for i = 1, n do
    local cmd, _, k1, k2 = A.Safe(_G.GetBinding, i)
    if type(cmd) == "string" and (cmd:find("^SPELL ") or slotOf(cmd)) then
      for _, key in ipairs({ k1 or false, k2 or false }) do
        if key and type(key) == "string" then
          local sp, slot = spellOfCmd(cmd)
          local id = slot and ("s" .. slot) or key
          if sp and not seen[id] then seen[id] = true; by[sp] = by[sp] or {}; table.insert(by[sp], { key = key, slot = slot, cmd = cmd }) end
        end
      end
    end
  end
  local out = {}
  for sp, hits in pairs(by) do if #hits > 1 then out[#out + 1] = { spell = sp, hits = hits } end end
  table.sort(out, function(a, b) return a.spell < b.spell end)
  return out
end
-- take away the extra copies of each spell (keeps the one on Mentor's planned key, else the first); every change goes into the caller's Undo batch
function W.TrimCopies(batch, d)
  d = d or W.Duplicates()
  local plan = {}
  for _, e in ipairs(K.Build()) do plan[e.spell] = e.key end
  for _, g in ipairs(d) do
    local keep = 1
    for i, h in ipairs(g.hits) do if h.key == plan[g.spell] then keep = i; break end end
    for i, h in ipairs(g.hits) do
      if i ~= keep then
        if h.slot then
          local prev = content(h.slot)
          A.Safe(_G.PickupAction, h.slot); A.Safe(_G.ClearCursor)
          batch[#batch + 1] = { slot = h.slot, prev = prev }
        else
          local prev = action(h.key)
          if A.Safe(_G.SetBinding, h.key) ~= false then batch[#batch + 1] = { key = h.key, prev = prev } end
        end
      end
    end
  end
  return #d
end
local pendingAt
function W.RemoveExtras()
  local ok, why = W.Can(); if not ok then return nil, why end
  local d = W.Duplicates()
  if #d == 0 then return nil, "No extra copies found." end
  local now = _G.GetTime and _G.GetTime() or 0
  if not pendingAt or now - pendingAt > 10 then
    pendingAt = now
    return nil, ("%d spell(s) are on more than one key. Press Remove extras again within 10 seconds to remove the extra copies and keep the one on Mentor's planned key. Undo puts them back."):format(#d)
  end
  pendingAt = nil
  local batch = {}
  W.TrimCopies(batch, d)
  W.Log("dup", ("remove extras: %d spell(s), %d removed"):format(#d, #batch))
  if #batch > 0 then save(); undo[#undo + 1] = batch; if #undo > 20 then table.remove(undo, 1) end end
  return #batch
end
function W.DuplicatesText()
  local d = W.Duplicates()
  if #d == 0 then return "No spell is on more than one key." end
  W.Log("dup", #d .. " spell(s) on more than one key")
  local t = { #d .. " spell(s) on more than one key:" }
  for _, g in ipairs(d) do
    local ks = {}
    for _, h in ipairs(g.hits) do ks[#ks + 1] = K.Pretty(h.key) end
    t[#t + 1] = "  " .. g.spell .. ": " .. table.concat(ks, ", ")
  end
  return table.concat(t, "\n")
end
function W.OpenBindings()
  if A.InCombat() then return false, "Key Bindings can't open in a fight." end
  if _G.KeyBindingFrame_LoadUI then pcall(_G.KeyBindingFrame_LoadUI) end
  if _G.KeyBindingFrame and _G.ShowUIPanel then pcall(_G.ShowUIPanel, _G.KeyBindingFrame); return true end
  if _G.Settings and _G.Settings.OpenToCategory then pcall(_G.Settings.OpenToCategory, _G.Settings.KEYBINDINGS_CATEGORY_ID or "Keybindings"); return true end
  return false, "This game could not open Key Bindings."
end
S.Define("keys", {
  { key = "auto", default = true, kind = "check", label = "New spells", tip = "When you learn a new spell, put it on its planned key by itself. Needs Change keys on. Only the new spell is written, never in a fight (it waits until the fight ends), never on a key another command uses, and it can be undone in the Keys window.", tab = "Keys" },
  { key = "allow", default = false, kind = "check", label = "Change keys", tip = "Let Mentor change my keys. Off: Mentor only suggests. On: the Write plan button puts each spell on its key. Never in a fight, never on a key another command uses, and every write can be undone.", tab = "Keys" },
})
ns.Mark("Keys/KeyWrite")

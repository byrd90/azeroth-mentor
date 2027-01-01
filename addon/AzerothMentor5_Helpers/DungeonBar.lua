-- DungeonBar (ported from the 4.6 DungeonBar): inside a dungeon or raid, a slim window with the dungeon name, "kills / bosses" and one portrait per boss, in order.
-- Killed bosses are dimmed with a check mark, the boss you are on (your target, else the next one not killed) has a gold ring. Hover a boss for its loot and status;
-- right-click a boss to mark it killed or not killed by hand. Boss lists are Mentor's own Forever dungeon data (loaded only when you enter a dungeon).
-- Kills are noticed from the game's boss-kill messages, looting a boss corpse and targeting a dead boss. It listens only while you are inside a dungeon: no timers, no combat log.
local ns = AzerothMentor5NS
local B = {}
ns.DungeonBar = B
local S, A, W = ns.Settings, ns.Api, ns.Window
local I = "Interface\\Icons\\"
local function get(k) return S.Get("dungeonbar", k) end
local function norm(s) return (tostring(s or ""):lower():gsub("^the ", ""):gsub("[^%w]", "")) end

-- ---------- the boss list for where you are ----------
local ALIAS = { blackrockspire = { "lower-blackrock-spire", "upper-blackrock-spire" } }
local function list(name)
  if not ns.Load("dj") then return nil end
  local t = ns.Data and ns.Data.DJ; if type(t) ~= "table" then return nil end
  local nn = norm(name); local keys = {}
  local al = ALIAS[nn]
  if al then for _, k in ipairs(al) do if t[k] then keys[#keys + 1] = k end end
  else
    local all = {}; for k in pairs(t) do all[#all + 1] = k end; table.sort(all)
    for _, k in ipairs(all) do if norm(t[k].name) == nn then keys[#keys + 1] = k end end
    if #keys == 0 then for _, k in ipairs(all) do local nk = norm(t[k].name); if nk:sub(1, #nn) == nn or nn:sub(1, #nk) == nk then keys[#keys + 1] = k end end end
  end
  if #keys == 0 then return nil end
  local out = {}
  for _, k in ipairs(keys) do
    local wing = tostring(t[k].name or ""):match("%((.-)%)%s*$")
    for _, b in ipairs(t[k].boss or {}) do
      local loot = {}
      if type(b[3]) == "table" then for i = 1, #b[3], 2 do loot[#loot + 1] = { id = b[3][i], name = b[3][i + 1] } end end
      out[#out + 1] = { name = b[1], npc = tonumber(b[2]), loot = loot, wing = wing }
    end
  end
  return #out > 0 and out or nil
end

-- Mentor's written notes for a dungeon (DJX): the boss tips and the facts for the entry card
local function notes(name)
  if not ns.Load("dj") then return nil end
  local t = ns.Data and rawget(ns.Data, "JOURNAL"); if type(t) ~= "table" then return nil end
  local nn = norm(name); for k, v in pairs(t) do if norm(k) == nn then return v end end
end
-- 5.0.541: a dungeon with wings (Scarlet Monastery: Graveyard, Library, Armory, Cathedral) shows only the wing you are in, not every boss of every wing
local function wingList(l) local seen, out = {}, {}; for _, b in ipairs(l or {}) do if b.wing and not seen[b.wing] then seen[b.wing] = true; out[#out + 1] = b.wing end end return out end
local function wingHere(l)
  local ws = wingList(l); if #ws < 2 then return nil end
  local zs = { A.Str(A.Safe(_G.GetSubZoneText)), A.Str(A.Safe(_G.GetMinimapZoneText)) }
  for _, z in ipairs(zs) do if z and z ~= "" then local zl = z:lower(); for _, w in ipairs(ws) do if zl:find(w:lower(), 1, true) then return w end end end end
  return nil
end
-- ---------- state ----------
local st = { wing = nil, list = nil, inst = nil, name = nil, kills = {}, drops = {}, open = {}, hidden = false, test = false, armed = false }
local function runs() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local d = AzerothMentor5DB.m.dungeonRuns or {}; AzerothMentor5DB.m.dungeonRuns = d; return d end
local function save() if st.inst and st.inst ~= -1 then runs()[st.inst] = { t = time and time() or 0, k = st.kills, d = st.drops } end end
-- 5.0.612 RUN HISTORY: every run is kept (the record above only holds the current one): when, how long, who was in the group, what dropped and who got it.
-- Written only at a boss kill or a drop, so it costs nothing in between. The Dungeon journal's Runs tab reads it.
local function runLog() AzerothMentor5DB.m = AzerothMentor5DB.m or {}; local l = AzerothMentor5DB.m.runLog or {}; AzerothMentor5DB.m.runLog = l; return l end
local function groupNow()
  local g = {}
  local function add(u)
    local nm = A.Str(A.Safe(_G.UnitName, u)); if not nm or nm == "" then return end
    local _, tok = A.Safe(_G.UnitClass, u)
    g[#g + 1] = { nm, A.Str(tok) or "" }
  end
  add("player")
  local raid = A.Yes(_G.IsInRaid)
  local n = A.Num(A.Safe(_G.GetNumGroupMembers)) or 0
  if raid then for i = 1, math.min(n, 40) do if not A.Yes(_G.UnitIsUnit, "raid" .. i, "player") then add("raid" .. i) end end
  else for i = 1, 4 do if A.Yes(_G.UnitExists, "party" .. i) then add("party" .. i) end end end
  return g
end
local function runRec(first)
  if st.test or not st.inst or st.inst == -1 then return nil end
  local log = runLog(); local now = time and time() or 0
  local r = log[#log]
  if first and r and r.i == st.inst and (r.k or 0) == 0 and now - (r.t1 or 0) < 2 * 3600 then return r end      -- 5.0.722: opened by a roll before the first boss
  if first or not (r and r.i == st.inst and now - (r.t1 or 0) < 2 * 3600) then
    r = { i = st.inst, n = st.name, t0 = (st.enterT and now - st.enterT < 3 * 3600) and st.enterT or now, t1 = now, k = 0, of = st.list and #st.list or 0, g = {}, d = {} }
    log[#log + 1] = r
    while #log > 80 do table.remove(log, 1) end
  end
  return r
end
local function runKill()
  local n = 0; for _ in pairs(st.kills) do n = n + 1 end
  local r = runRec(n <= 1); if not r then return end
  r.t1 = time and time() or 0; r.k = n; r.of = st.list and #st.list or r.of
  B.RunGroup(r)
end
-- 5.0.722: everyone who was in the group at any boss or roll, with their class (it kept only the group of the last boss, so somebody who left was gone)
function B.RunGroup(r)
  r.g = r.g or {}
  for _, m in ipairs(groupNow()) do
    local hit; for _, o in ipairs(r.g) do if o[1] == m[1] then hit = o end end
    if hit then if (hit[2] or "") == "" then hit[2] = m[2] end elseif #r.g < 40 then r.g[#r.g + 1] = m end
  end
end
local function runDrop(bossIdx, id, nm, who, how, roll)
  local r = runRec(false); if not r then return end
  r.d = r.d or {}; B.RunGroup(r)
  for _, e in ipairs(r.d) do
    if tostring(e.id) == tostring(id) and e.b == bossIdx then
      if not how then if not e.how or not e.who or e.who == "?" then e.who = who or e.who end return end      -- a plain loot line never replaces the winner of a roll
      if not e.how then e.who, e.how, e.roll = who or e.who, how, roll; return end
    end
  end
  if #r.d >= 60 then return end
  r.d[#r.d + 1] = { id = id, nm = nm, who = who, how = how, roll = roll, b = bossIdx, bn = st.list and st.list[bossIdx] and st.list[bossIdx].name or nil }
end
function B.Roll(id, nm, who, how, roll)      -- 5.0.722: a finished group roll in this dungeon (from Group wins): filed under the boss killed last, or as trash
  if not st.list or st.test then return end
  local k = st.lastKill; runDrop(k and A.Now() - k.t < 300 and k.i or nil, id, nm, who, how, roll)
end
function B.RollWho(id, who)      -- the winner came in a later line
  local r = not st.test and st.list and runLog()[#runLog()]; if not (r and r.i == st.inst) then return end
  for i = #(r.d or {}), 1, -1 do local e = r.d[i]; if tostring(e.id) == tostring(id) and (e.who == "?" or not e.who) then e.who = who; return end end
end
local function loadKills(inst)
  local r = runs()[inst]; local now = time and time() or 0
  if r and type(r.k) == "table" and now - (r.t or 0) < 2 * 3600 then return r.k end
  return {}
end
local armReset, resetTimer   -- defined with the kill noticing below
local function visible()
  local v = {}
  local multi = #wingList(st.list) >= 2
  for i, b in ipairs(st.list or {}) do if (not multi) or (not st.wing) or b.wing == st.wing then v[#v + 1] = i end end
  return v
end
local function count() local n = 0; for _, i in ipairs(visible()) do if st.kills[i] then n = n + 1 end end return n end
local function matchBoss(unit)
  if not st.list then return nil end
  local nm = A.Str(A.Safe(_G.UnitName, unit))
  local guid = A.Str(A.Safe(_G.UnitGUID, unit)); local npc = guid and tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)"))
  for i, b in ipairs(st.list) do if (npc and b.npc and b.npc == npc) or (nm and (norm(nm) == norm(b.name) or norm(nm) .. "s" == norm(b.name))) then return i end end
end
-- 5.0.544: a boss (or a boss-named unit) you see, target or point at tells which wing you are in, when the zone name does not
local B_ = nil
local function seeWing(unit)
  local i = matchBoss(unit); local b = i and st.list[i]
  if b and b.wing and b.wing ~= st.wing then st.wing = b.wing; st.wingSeen = true; ns.Ev.Coalesce("dbarwing", .3, function() B.Paint() end) end
end
function B.Reopen() st.hidden = false; B.Update(true) end   -- 5.0.250: bring the bar back after you closed it with the x
function B.IsBoss(unit) return matchBoss(unit) ~= nil end   -- 5.0.249: the nameplate boss skull asks this
-- ---------- boss portraits ----------
-- Real boss pictures where the game can give one: the Encounter Journal's boss icon (looked up once per dungeon, by boss name), else the boss's own face
-- (its model id is remembered the first time you target it), else the plain skull.
local SKULL = I .. "INV_Misc_Bone_HumanSkull_01"
local ej = {}      -- dungeon key -> { [norm boss name] = icon }
local function ejIcons(name)
  local key = norm(name); if ej[key] then return ej[key] end
  local out = {}; ej[key] = out
  local G = _G
  if not (G.EJ_GetNumTiers and G.EJ_SelectTier and G.EJ_GetInstanceByIndex and G.EJ_SelectInstance and G.EJ_GetEncounterInfoByIndex and G.EJ_GetCreatureInfo) then return out end
  pcall(function()
    for tier = 1, G.EJ_GetNumTiers() do
      G.EJ_SelectTier(tier)
      for _, raid in ipairs({ false, true }) do
        for i = 1, 80 do
          local id, nm = G.EJ_GetInstanceByIndex(i, raid); if not id then break end
          if norm(nm) == key then
            G.EJ_SelectInstance(id)
            for j = 1, 30 do
              local bn, _, eid = G.EJ_GetEncounterInfoByIndex(j); if not eid then break end
              local _, _, _, _, icon = G.EJ_GetCreatureInfo(1, eid)
              if icon then out[norm(bn)] = icon end
            end
            return
          end
        end
      end
    end
  end)
  return out
end
local function faces() AzerothMentor5DB.m = AzerothMentor5DB.m or {}
  if (AzerothMentor5DB.m.bossFaceV or 0) < 3 then AzerothMentor5DB.m.bossFace, AzerothMentor5DB.m.bossFaceV = nil, 3 end      -- 5.0.821: the wrong faces 5.0.817 saved. The clean-up sat in OnLogin, which this feature never gets, so they stayed
  AzerothMentor5DB.m.bossFace = AzerothMentor5DB.m.bossFace or {}; return AzerothMentor5DB.m.bossFace end
-- the boss's picture number: what you have seen, else the shipped list
local function faceOf(b)
  local t = ns.Data and rawget(ns.Data, "FACE")
  return b.npc and faces()[b.npc] or t and (b.npc and t[b.npc] or t[norm(b.name)]) or b.npc and ns.Seed and ns.Seed.mobs and ns.Seed.mobs[b.npc] and ns.Seed.mobs[b.npc].d or nil
end
B.FaceOf = faceOf
local function learnFace(unit)
  local f = _G.UnitCreatureDisplayID; if not f then return end
  local idx = matchBoss(unit); if not idx then return end
  local d = A.Num(A.Safe(f, unit)); local b = st.list[idx]
  if d and d > 0 and b and b.npc and faces()[b.npc] ~= d then faces()[b.npc] = d; return true end
end
-- 5.0.818: 5.0.817 loaded boss models out of sight to read their picture id; this client answers with another creature's id (one wrong face on several bosses), so that is gone and what it saved is cleared once.
-- Instead the boss itself is photographed when you target it, point at it or see its nameplate: a real portrait, kept for this session (shared by every run until you reload).
local snaps = {}
local win_      -- the window (made further down)
local function snapKey(b) return b.npc or norm(b.name) end
local function snap(unit)
  if not (_G.SetPortraitTexture and win_ and win_()) then return false end
  local idx = matchBoss(unit); local b = idx and st.list[idx]; if not b or st.test then return false end
  if unit ~= "target" and faceOf(b) then return false end      -- its picture is known: only a boss you target is photographed
  local k = snapKey(b); local e = snaps[k]; if e and (e.close or unit ~= "target") then return false end      -- once is enough; a targeted one replaces one taken from far away
  local t = e and e.t or win_().body:CreateTexture(nil, "ARTWORK", nil, 1)
  if not pcall(_G.SetPortraitTexture, t, unit) then t:Hide(); return false end
  snaps[k] = { t = t, close = unit == "target" }; return true
end
-- the picture until the face is known: one that fits the boss (from Mentor's notes, else from its name), so a row is not the same skull six times
local WORDS = { { "elemental", "Spell_Frost_SummonWaterElemental" }, { "serpent", "Spell_Nature_GuardianWard" }, { "drak", "INV_Misc_Head_Dragon_01" }, { "dragon", "INV_Misc_Head_Dragon_01" }, { "zul", "INV_Misc_Head_Troll_01" }, { "jin", "INV_Misc_Head_Troll_01" }, { "atal", "INV_Misc_Head_Troll_01" },
  { "mur", "INV_Misc_Head_Murloc_01" }, { "orc", "INV_Misc_Head_Orc_01" }, { "warchief", "INV_Misc_Head_Orc_01" }, { "dwarf", "INV_Misc_Head_Dwarf_01" }, { "ironforge", "INV_Misc_Head_Dwarf_01" }, { "captain", "INV_Misc_Head_Human_01" }, { "lord", "INV_Misc_Head_Human_01" }, { "baron", "INV_Misc_Head_Undead_01" },
  { "bone", "INV_Misc_Bone_ElfSkull_01" }, { "death", "INV_Misc_Bone_ElfSkull_01" }, { "wolf", "Ability_Hunter_Pet_Wolf" }, { "spider", "Ability_Hunter_Pet_Spider" }, { "gnome", "INV_Misc_Head_Gnome_01" }, { "bot", "INV_Misc_Head_ClockworkGnome_01" }, { "flame", "Spell_Fire_Fire" }, { "fire", "Spell_Fire_Fire" } }
local function emblem(b)
  local nd = notes(st.name or ""); local nb = nd and nd.bosses and nd.bosses[b.name]; if nb and nb.face then return I .. nb.face end
  local l = tostring(b.name):lower(); for _, w in ipairs(WORDS) do if l:find(w[1], 1, true) then return I .. w[2] end end
end
local function paintFace(tex, b)
  local ic = st.name and ejIcons(st.name)[norm(b.name)]
  tex.am5face = true
  if ic then tex:SetTexCoord(0, 1, 0, 1); tex:SetTexture(ic); return end
  local d = faceOf(b)
  if d and _G.SetPortraitTextureFromCreatureDisplayID then tex:SetTexCoord(0, 1, 0, 1); pcall(_G.SetPortraitTextureFromCreatureDisplayID, tex, d); return end
  do local e = emblem(b); if e then tex:SetTexCoord(.08, .92, .08, .92); tex:SetTexture(e); return end end
  tex.am5face = false      -- no face known yet: a dim skull, so a row of identical bright skulls does not shout
  tex:SetTexCoord(.08, .92, .08, .92); tex:SetTexture(SKULL)
end

-- ---------- the window ----------
local win
win_ = function() return win end
-- 5.0.273: loot icons under each boss, the tooltip marks what would be an upgrade for you
local upg = {}
local function isUpgrade(id)
  if not id or get("upg") == false then return false end
  if upg[id] ~= nil then return upg[id] end
  if not (ns.Gear and ns.Gear.Compare) then return false end
  local ok, r = pcall(ns.Gear.Compare, "item:" .. id)
  if not ok or type(r) ~= "table" then return false end    -- not cached yet: ask again next time
  upg[id] = (r.kind == "upgrade" or r.kind == "empty") and true or false
  return upg[id]
end
local function lootIcon(d)
  local it = d.id and A.ItemInfo(d.id)
  if it and it.icon then return it.icon, it.quality end
  local f = d.id and ((_G.C_Item and _G.C_Item.GetItemIconByID) or ns.Api.Old.GetItemIcon)
  local ic = f and A.Safe(f, d.id)
  return ic or "Interface\\Icons\\INV_Misc_QuestionMark", nil
end
local function cleanWho(w)
  if type(w) ~= "string" then return w end
  w = w:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[%w_]+:", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1")
  w = w:gsub("%[Loot%]:?%s*", ""):gsub("^Loot:%s*", ""):gsub("^%[[^%]]-%]:%s*", ""):gsub("^%[(.-)%]$", "%1")
  w = w:gsub("%-[%w']+$", ""):gsub("^%s+", ""):gsub("%s+$", "")
  return w
end
local function fixDrop(e)   -- old saved entries could hold "[Loot]: " as the name or the winner
  e.who = cleanWho(e.who)
  if type(e.nm) == "string" then e.nm = e.nm:gsub("%[Loot%]:?%s*", ""):gsub("^%[(.-)%]$", "%1") end
  if e.nm == "Loot" or e.nm == "" or not e.nm then local it = e.id and A.ItemInfo(tonumber(e.id)); if it and it.name then e.nm = it.name end end
  return e
end
local function qcol(it, r, g, b)
  local f = ns.Api.Old.GetItemQualityColor
  if it and it.quality and f then local x, y, z = A.Safe(f, it.quality); if x then return x, y, z end end
  return r, g, b
end
local function bossTip(s)
  local b = s.boss; if not (b and GameTooltip) then return end
  local T = GameTooltip
  T:SetOwner(s, "ANCHOR_BOTTOM")
  local nd = get("tips") ~= false and notes(st.name); local nb = nd and nd.bosses and nd.bosses[b.name]
  T:SetText(b.name, 1, .82, 0)
  if nb and nb.level then T:AddDoubleLine("Boss", "Level " .. tostring(nb.level), .6, .6, .65, .85, .85, .9) end
  local killed = st.kills[s.idx]
  T:AddDoubleLine("Status", killed and "Killed" or "Not killed yet", .6, .6, .65, killed and .33 or .8, killed and .93 or .8, killed and .33 or .8)
  if b.loot and #b.loot > 0 then
    local n = 0; for _, d in ipairs(b.loot) do if isUpgrade(d.id) then n = n + 1 end end
    if n > 0 then T:AddLine(("%d drop%s could be an upgrade for you"):format(n, n == 1 and "" or "s"), .33, .93, .33) end
  end
  local won = st.drops[s.idx] or {}
  if #won > 0 then
    T:AddLine(" "); T:AddLine("Loot won", 1, .82, 0)
    for _, e in ipairs(won) do
      fixDrop(e)
      local it = e.id and A.ItemInfo(tonumber(e.id))
      local r, g, bl = qcol(it, 1, 1, 1)
      local ic = it and it.icon or (lootIcon({ id = tonumber(e.id) }))
      T:AddDoubleLine((ic and ("|T" .. tostring(ic) .. ":14|t ") or "") .. tostring(e.nm or "?"), tostring(e.who or "?"), r, g, bl, .9, .9, .95)
    end
  end
  if nb and nb.tip then T:AddLine(" "); T:AddLine(nb.tip, .85, .9, 1, true) end
  if b.loot and #b.loot > 0 then
    T:AddLine(" "); T:AddLine("Drops", 1, .82, 0)
    for k, d in ipairs(b.loot) do
      if k > 10 then T:AddLine(("   and %d more"):format(#b.loot - 10), .6, .6, .6); break end
      local nm, ic = tostring(d.name or "?"), nil
      local it = d.id and A.ItemInfo(d.id)
      if it then nm = it.name or nm; ic = it.icon end
      local r, g, bl = qcol(it, .9, .9, .9)
      local left = (ic and ("|T" .. tostring(ic) .. ":14|t ") or "") .. nm
      if isUpgrade(d.id) then T:AddDoubleLine(left, "upgrade", r, g, bl, .33, .93, .33) else T:AddLine(left, r, g, bl) end
    end
  else T:AddLine(" "); T:AddLine("No drops listed for this boss.", .6, .6, .6) end
  T:AddLine(" "); T:AddLine("Click: open or fold    Right-click: mark killed", .5, .5, .55)
  T:Show()
end
local function ensure()
  if win then return win end
  local f = W.New({ key = "dungeonbar", title = "Dungeon", w = 200, h = 100, y = 260 }); win = f; f.items = {}
  for i, n in ipairs(_G.UISpecialFrames or {}) do if n == f:GetName() then table.remove(_G.UISpecialFrames, i); break end end   -- Esc must not close a bar you want to keep while you fight
  if f.opt then f.title:ClearAllPoints(); f.title:SetPoint("LEFT", f.head, "LEFT", 8, 0); f.title:SetPoint("RIGHT", f.opt, "LEFT", -6, 0); f.title:SetJustifyH("LEFT"); f.title:SetWordWrap(false) end
  f.close:HookScript("OnClick", function() st.hidden = true end)
  f.textGroups = { { key = "boss", label = "Boss text", get = function() local t = {}; for _, it in ipairs(win and win.items or {}) do t[#t + 1] = it.name end return t end } }
  f.extraOpts = {
    { label = function() return "Boss names: " .. (get("names") == false and "Off" or "On") end, click = function() S.Set("dungeonbar", "names", get("names") == false) end },
    { label = function() return "Kills / bosses: " .. (get("count") == false and "Off" or "On") end, click = function() S.Set("dungeonbar", "count", get("count") == false) end },
  }
  return f
end
local function item(i)
  local it = win.items[i]; if it then return it end
  it = CreateFrame("Button", nil, win.body); it:RegisterForClicks("AnyUp")
  -- 5.0.288: every boss is a small card: a coloured edge (gold = next, green = killed, grey = to do), a dark inside, the face, the name, then the drops
  -- 5.0.817 look: rounded cards lit in their state's colour (gold = next, green = killed, blue-grey = to do), the portrait in a bright frame, its place in the order, and a word on the one to fight now
  it.glow = W.RTex(it, "BACKGROUND", -4, "card", { plus = 2 }); it.glow:SetPoint("TOPLEFT", -2, 2); it.glow:SetPoint("BOTTOMRIGHT", 2, -2); it.glow:SetColorTexture(1, .78, .2, .55); it.glow:Hide()
  it.ring = W.RTex(it, "BACKGROUND", -3, "card", { plus = 1 }); it.ring:SetAllPoints(it)
  it.cbg = W.RTex(it, "BACKGROUND", -2, "card"); it.cbg:SetPoint("TOPLEFT", 1, -1); it.cbg:SetPoint("BOTTOMRIGHT", -1, 1)
  it.wash = it:CreateTexture(nil, "BACKGROUND", nil, 1); it.wash:SetPoint("TOPLEFT", 4, -3); it.wash:SetPoint("TOPRIGHT", -4, -3)
  it.topl = it:CreateTexture(nil, "BORDER"); it.topl:SetHeight(2); it.topl:SetPoint("TOPLEFT", 8, 0); it.topl:SetPoint("TOPRIGHT", it, "TOP", 0, 0); it.topr = it:CreateTexture(nil, "BORDER"); it.topr:SetHeight(2); it.topr:SetPoint("TOPRIGHT", -8, 0); it.topr:SetPoint("TOPLEFT", it, "TOP", 0, 0)
  it.hl = it:CreateTexture(nil, "HIGHLIGHT"); it.hl:SetPoint("TOPLEFT", 1, -1); it.hl:SetPoint("BOTTOMRIGHT", -1, 1); it.hl:SetColorTexture(1, 1, 1, .07)
  it.tex = it:CreateTexture(nil, "ARTWORK"); it.tex:SetPoint("TOP", 0, -8); it.tex:SetTexCoord(.08, .92, .08, .92); it.tex:SetTexture(SKULL)
  it.fr = it:CreateTexture(nil, "BORDER", nil, 2); it.fr:SetPoint("TOPLEFT", it.tex, "TOPLEFT", -3, 3); it.fr:SetPoint("BOTTOMRIGHT", it.tex, "BOTTOMRIGHT", 3, -3)      -- plain: a rounded one this thin broke at its corners
  it.fi = it:CreateTexture(nil, "BORDER", nil, 4); it.fi:SetPoint("TOPLEFT", it.tex, "TOPLEFT", -1, 1); it.fi:SetPoint("BOTTOMRIGHT", it.tex, "BOTTOMRIGHT", 1, -1); it.fi:SetColorTexture(.03, .03, .05, 1)
  it.gloss = it:CreateTexture(nil, "ARTWORK", nil, 3); it.gloss:SetPoint("TOPLEFT", it.tex); it.gloss:SetPoint("TOPRIGHT", it.tex); W.Grad(it.gloss, "V", 1, 1, 1, 0, 1, 1, 1, .2)
  it.ord = it:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); it.ord:SetPoint("TOPLEFT", 6, -5)
  it.nowb = W.RTex(it, "ARTWORK", 5, "chip"); it.nowb:SetSize(34, 12); it.nowb:SetPoint("CENTER", it.tex, "BOTTOM", 0, -2); it.nowb:SetColorTexture(1, .8, .22, 1)
  it.now = it:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); it.now:SetPoint("CENTER", it.nowb, "CENTER", 0, 0); it.now:SetTextColor(.1, .07, 0); it.now:SetShadowColor(0, 0, 0, 0)
  it.lvl = it:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); it.lvl:SetPoint("TOPRIGHT", it, "TOPRIGHT", -6, -5); it.lvl:SetJustifyH("RIGHT")
  it.chk = it:CreateTexture(nil, "OVERLAY"); it.chk:SetSize(22, 22); it.chk:SetPoint("CENTER", it.tex, "CENTER", 0, 0); it.chk:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
  it.name = it:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); it.name:SetPoint("TOP", it.tex, "BOTTOM", 0, -9); it.name:SetWordWrap(true); it.name:SetJustifyH("CENTER"); it.name:SetJustifyV("TOP"); if it.name.SetMaxLines then pcall(it.name.SetMaxLines, it.name, 2) end
  it:SetScript("OnEnter", bossTip); it:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  it:SetScript("OnClick", function(s, btn) if btn == "RightButton" then st.kills[s.idx] = (not st.kills[s.idx]) or nil; st.open[s.idx] = nil; save(); B.Update() elseif btn == "LeftButton" and st.kills[s.idx] and get("fold") ~= false then st.open[s.idx] = (not st.open[s.idx]) or nil; B.Paint() end end)
  it.won = it:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); it.won:SetJustifyH("CENTER"); it.won:SetTextColor(.95, .85, .45); it.won:SetWordWrap(false)
  it.loot = {}
  win.items[i] = it
  return it
end
local function lootBtn(it, k)
  local l = it.loot[k]; if l then return l end
  l = CreateFrame("Button", nil, it); l.bg = l:CreateTexture(nil, "BACKGROUND"); l.bg:SetAllPoints()
  l.tex = l:CreateTexture(nil, "ARTWORK"); l.tex:SetPoint("TOPLEFT", 1, -1); l.tex:SetPoint("BOTTOMRIGHT", -1, 1); l.tex:SetTexCoord(.08, .92, .08, .92)
  l:SetScript("OnEnter", function(s)
    if not GameTooltip then return end
    GameTooltip:SetOwner(s, "ANCHOR_BOTTOM")
    local ok = s.id and pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. s.id)
    if not ok then GameTooltip:SetText(tostring(s.nm or "?")) end
    if isUpgrade(s.id) then GameTooltip:AddLine("Upgrade for you", .33, .93, .33) end
    GameTooltip:Show()
  end)
  l:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  l:SetScript("OnClick", function(s) if _G.IsModifiedClick and _G.IsModifiedClick("CHATLINK") and s.id then local lk = select(2, A.Safe(ns.Api.Old.GetItemInfo, s.id)); if type(lk) == "string" and _G.ChatEdit_InsertLink then _G.ChatEdit_InsertLink(lk) end end end)
  it.loot[k] = l
  return l
end
local function num(k, lo, hi, d) return math.max(lo, math.min(hi, tonumber(get(k)) or d)) end
function B.Paint()
  if not (win and st.list) then return end
  do local w = wingHere(st.list); if w then st.wing = w elseif not st.wing then local ws = wingList(st.list); if #ws >= 2 then for _, b in ipairs(st.list) do local idx; for k, bb in ipairs(st.list) do if bb == b then idx = k end end if not st.kills[idx] then st.wing = b.wing; break end end; st.wing = st.wing or ws[1] end end end
  local vis = visible()
  local n = #vis
  local icon = math.floor(num("icon", 20, 64, 32)); local icw = 86      -- set below once the drop icon size is known
  local perRow = math.floor(num("perRow", 3, 20, 12)); local names = get("names") ~= false
  local showLoot = get("loot") ~= false; local ls = math.floor(num("lootSize", 12, 28, 20)); local ln = math.floor(num("lootN", 1, 8, 4))
  icw = math.max(icon + 30, 86, (showLoot and math.min(ln, 5) or 0) * (ls + 2) + 14)      -- wide enough for a boss name on two lines and every drop on one row (a wide, low window)
  do local uw = _G.UIParent and _G.UIParent:GetWidth() or 1024; perRow = math.max(3, math.min(perRow, math.floor(uw * .45 / icw))) end   -- 5.0.540: the bar never takes more than about 45 percent of the screen width: more bosses wrap to the next row
  local cw = icw - 4                                   -- the card is a little narrower than its slot: a gap between cards
  local cols = math.max(1, math.floor((cw - 6) / (ls + 2)))
  local maxNl = 0
  if showLoot then for _, vi in ipairs(vis) do local b = st.list[vi]; if b.loot then maxNl = math.max(maxNl, math.min(#b.loot, ln)) end end end
  local lrows = math.ceil(maxNl / cols)
  local nsz = math.floor(num("nameSize", 7, 16, 9)); local nameH = names and (nsz * 2 + 6) or 0
  local baseH = 9 + icon + (names and (nameH + 9) or 9)
  local rowh = baseH + (lrows > 0 and (lrows * (ls + 2) + 4) or 0) + 5 + 4
  local showCount = get("count") ~= false
  local kc0 = count()
  do local tf, _, tfl = win.title:GetFont(); if tf then pcall(win.title.SetFont, win.title, tf, 13, tfl) end end
  win.title:SetText((st.test and "Example: " or "") .. (st.name or "Dungeon") .. (st.wing and (" - " .. st.wing) or "") .. (showCount and ("  |cffffd100" .. kc0 .. "|r|cff9a9ea8 / " .. n .. "|r") or ""))      -- 5.0.296: the count lives in the title, no row of its own
  if #wingList(st.list) >= 2 and not win.wingBtn then
    local wb = CreateFrame("Button", nil, win); wb:SetPoint("TOPLEFT", win.title, "TOPLEFT", -2, 2); wb:SetPoint("BOTTOMRIGHT", win.title, "BOTTOMRIGHT", 2, -2); wb:SetFrameLevel(win:GetFrameLevel() + 5)
    wb:SetScript("OnClick", function() local ws = wingList(st.list); local k = 0; for j, w in ipairs(ws) do if w == st.wing then k = j end end st.wing = ws[(k % #ws) + 1]; B.Paint() end)
    wb:SetScript("OnEnter", function(self) if GameTooltip then GameTooltip:SetOwner(self, "ANCHOR_BOTTOM"); GameTooltip:SetText("Wing", 1, .82, 0); GameTooltip:AddLine("Click to show the next wing. Mentor picks the wing from the area you are in, or from a boss you see.", .8, .8, .8, true); GameTooltip:Show() end end)
    wb:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    win.wingBtn = wb
  end
  if win.wingBtn then win.wingBtn:SetShown(#wingList(st.list) >= 2) end
  if not win.cnt then
    win.cnt = win.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); win.cnt:SetPoint("TOPLEFT", 2, 0)
    win.barbg = win.body:CreateTexture(nil, "ARTWORK"); win.barbg:SetColorTexture(.16, .17, .21, 1); win.barbg:SetHeight(6); win.barbg:SetPoint("TOPLEFT", 0, 0); win.segs = {}
    win.barfill = win.body:CreateTexture(nil, "OVERLAY"); win.barfill:SetHeight(6); win.barfill:SetPoint("TOPLEFT", 0, 0)
  end
  local kc = count()
  win.cnt:Hide()
  -- 5.0.309: a killed boss can fold sideways to a narrow card (face and check only); the slots of a row are then added up instead of being all the same width
  local fold = get("fold") ~= false
  local foldW = icon + 12
  local slotW, rowSum, totalW = {}, {}, 0
  for p = 1, n do
    local i = vis[p]
    local folded = fold and st.kills[i] and not st.open[i] and true or false
    local nd0 = math.min(#(st.drops[i] or {}), 4)
    slotW[p] = folded and (math.max(foldW, nd0 * (ls + 2) + 10, nd0 > 0 and 64 or 0) + 4) or icw
    local r0 = math.floor((p - 1) / perRow); rowSum[r0] = (rowSum[r0] or 0) + slotW[p]
    if rowSum[r0] - 4 > totalW then totalW = rowSum[r0] - 4 end
  end
  win.barbg:Hide(); win.barfill:Hide()      -- 5.0.817: the line above the cards is one piece per boss, in order: green = killed, gold = next, dark = to do
  local top = showCount and 13 or 2
  local nd = get("level") ~= false and notes(st.name or "")
  local cur = st.cur
  if not cur then for _, i in ipairs(vis) do if not st.kills[i] then cur = i; break end end end
  do
    local gw = n > 0 and (totalW - (n - 1) * 2) / n or 0
    for p = 1, math.max(n, #win.segs) do
      local t = win.segs[p]; if not t then t = win.body:CreateTexture(nil, "ARTWORK"); t:SetHeight(6); win.segs[p] = t end
      if p <= n and showCount then
        t:ClearAllPoints(); t:SetPoint("TOPLEFT", (p - 1) * (gw + 2), 0); t:SetWidth(math.max(1, gw)); local i = vis[p]
        if st.kills[i] then W.Grad(t, "V", .14, .5, .2, 1, .4, .95, .45, 1) elseif i == cur then W.Grad(t, "V", .7, .42, .05, 1, 1, .86, .3, 1) else W.Grad(t, "V", .12, .13, .17, 1, .22, .24, .3, 1) end
        t:Show()
      else t:Hide() end
    end
  end
  for p = 1, math.max(n, #win.items) do
    local it = win.items[p]
    if p > n then if it then it:Hide() end
    else
      local i = vis[p]
      it = item(p); local b = st.list[i]; it.idx, it.boss = i, b
      local dead = st.kills[i]
      paintFace(it.tex, b)
      local sn = snaps[snapKey(b)]; if it.sn and it.sn ~= (sn and sn.t) and it.sn.am5it == it then it.sn:Hide() end; it.sn = sn and sn.t or nil
      if it.sn then it.sn.am5it = it; it.sn:SetParent(it); it.sn:SetDrawLayer("ARTWORK", 1); it.sn:ClearAllPoints(); it.sn:SetAllPoints(it.tex); it.sn:Show(); it.tex.am5face = true end
      local nb = nd and nd.bosses and nd.bosses[b.name]; local lv = nb and nb.level or (st.test and not nd and (18 + i)) or nil
      if lv and get("level") ~= false then
        local pl = tonumber(UnitLevel and A.Num(A.Safe(_G.UnitLevel, "player"))) or 0; local ln = tonumber(tostring(lv):match("%d+")) or 0
        local r, g, bl = 1, .82, 0
        if pl > 0 and ln > 0 then local d = ln - pl; if d >= 5 then r, g, bl = 1, .1, .1 elseif d >= 3 then r, g, bl = 1, .5, .25 elseif d >= -2 then r, g, bl = 1, .82, 0 elseif d >= -(math.floor(pl / 10) + 5) then r, g, bl = .25, .85, .25 else r, g, bl = .6, .6, .6 end end
        it.lvl:SetText(tostring(lv)); it.lvl:SetTextColor(r, g, bl); it.lvl:Show()
        local lf = it.lvl:GetFont(); if lf then pcall(it.lvl.SetFont, it.lvl, lf, 10, "OUTLINE") end
      else it.lvl:Hide() end
      local folded = fold and dead and not st.open[i] and true or false
      it.name:SetText(b.name or "?"); it.name:SetShown(names and not folded); it.name:SetTextColor(dead and .6 or .95, dead and .8 or .95, dead and .6 or .95)
      it.tex:SetSize(icon, icon); it.name:SetWidth(cw - 8); it.name:SetHeight(nameH)
      local cwI = folded and (slotW[p] - 4) or cw
      local f, _, fl = it.name:GetFont(); if f then pcall(it.name.SetFont, it.name, f, math.floor(num("nameSize", 7, 16, 9)), fl) end
      local hasFace = it.tex.am5face; it.tex:SetAlpha(dead and (num("dimDead", 0, 100, 45) / 100) or (hasFace and 1 or .35)); if it.sn then it.sn:SetAlpha(it.tex:GetAlpha() or 1); it.tex:SetAlpha(0) end
      it.chk:SetShown(dead and get("check") ~= false or false)
      local isCur = not dead and cur == i and get("ring") ~= false
      local cr, cg, cb = .45, .55, .78; if dead then cr, cg, cb = .3, .85, .4 elseif isCur then cr, cg, cb = 1, .8, .25 end
      it.ring:SetColorTexture(cr * (isCur and 1 or .5), cg * (isCur and 1 or .5), cb * (isCur and 1 or .5), 1)
      it.cbg:SetColorTexture(.075 + cr * .03, .08 + cg * .03, .105 + cb * .03, 1)
      it.wash:SetHeight(math.max(10, icon + 12)); W.Grad(it.wash, "V", cr, cg, cb, 0, cr, cg, cb, isCur and .38 or dead and .22 or .16)
      W.Grad(it.topl, "H", cr, cg, cb, 0, cr, cg, cb, .95); W.Grad(it.topr, "H", cr, cg, cb, .95, cr, cg, cb, 0)
      it.fr:SetColorTexture(cr * .85, cg * .85, cb * .85, 1); it.gloss:SetHeight(math.floor(icon * .45)); it.gloss:SetShown(not dead)
      if folded then it.lvl:Hide() end
      it.ord:SetText(tostring(p)); it.ord:SetTextColor(cr, cg, cb); it.ord:SetShown(not folded)
      it.glow:SetShown(isCur); it.nowb:SetShown(isCur); it.now:SetShown(isCur)
      if isCur then it.now:SetText(st.cur == i and "NOW" or "NEXT"); local nf, _, nfl = it.now:GetFont(); if nf then pcall(it.now.SetFont, it.now, nf, 8, "") end end
      if not dead then it.name:SetTextColor(isCur and 1 or .92, isCur and .92 or .94, isCur and .65 or .98) end
      local col, row = (p - 1) % perRow, math.floor((p - 1) / perRow)
      local xs = 0; for j = p - col, p - 1 do xs = xs + slotW[j] end
      it:SetSize(cwI, rowh - 4); it:ClearAllPoints(); it:SetPoint("TOPLEFT", win.body, "TOPLEFT", xs, -(top + row * rowh))
      local shown = 0
      local dd = dead and st.drops[i]
      if dd and #dd > 0 then
        local nl = #dd; local tw = nl * ls + (nl - 1) * 2; local y0 = -(baseH + 1)
        if folded then y0 = -(9 + icon + 8) end
        local names = {}
        for k = 1, nl do
          local e = fixDrop(dd[k]); local l = lootBtn(it, k); l.id, l.nm = tonumber(e.id), e.nm
          local ic = lootIcon({ id = tonumber(e.id) }); l.tex:SetTexture(ic); l.bg:SetColorTexture(.5, .5, .3, 1); l.tex:SetDesaturated(false); l:SetAlpha(1)
          l:SetSize(ls, ls); l:ClearAllPoints(); l:SetPoint("TOPLEFT", it, "TOPLEFT", math.floor((cwI - tw) / 2) + (k - 1) * (ls + 2), y0); l:Show(); shown = k
          names[#names + 1] = tostring(e.who or "?")
        end
        it.won:ClearAllPoints(); it.won:SetPoint("TOP", it, "TOP", 0, y0 - ls - 3); it.won:SetWidth(cwI - 4)
        local f2, _, fl2 = it.won:GetFont(); if f2 then pcall(it.won.SetFont, it.won, f2, 8, fl2) end
        it.won:SetText(table.concat(names, ", ")); it.won:Show()
      elseif showLoot and b.loot and not folded then it.won:Hide()
        local nl = math.min(#b.loot, ln); local per = math.min(nl, cols); local tw = per * ls + (per - 1) * 2; local y0 = -(baseH + 1)
        for k = 1, nl do
          local d = b.loot[k]; local l = lootBtn(it, k); l.id, l.nm = d.id, d.name
          local ic, q = lootIcon(d); l.tex:SetTexture(ic)
          local r, g, bl = .35, .35, .4
          if isUpgrade(d.id) then r, g, bl = .3, .9, .3 elseif q and ns.Api.Old.GetItemQualityColor then local a, b2, c2 = A.Safe(ns.Api.Old.GetItemQualityColor, q); if a then r, g, bl = a, b2, c2 end end
          l.bg:SetColorTexture(r, g, bl, 1); l.tex:SetDesaturated(dead and true or false); l:SetAlpha(dead and .55 or 1)
          local lc, lr = (k - 1) % cols, math.floor((k - 1) / cols)
          l:SetSize(ls, ls); l:ClearAllPoints(); l:SetPoint("TOPLEFT", it, "TOPLEFT", math.floor((cw - tw) / 2) + lc * (ls + 2), y0 - lr * (ls + 2)); l:Show(); shown = k
        end
      end
      for k = shown + 1, #it.loot do it.loot[k]:Hide() end
      if not (dd and #dd > 0) then it.won:Hide() end
      it:Show()
    end
  end
  local ccols, rows = math.min(n, perRow), math.max(1, math.ceil(n / perRow))
  win.fullH = 40 + top + rows * rowh
  local tw = tonumber(win.title:GetStringWidth()) or 0
  win:SetWidth(math.max(170, 16 + totalW + 4, tw + 76)); win:Apply()
end

-- ---------- when to show it ----------
local function where()
  local inI, typ = A.Safe(_G.IsInInstance); if inI ~= true then return nil end
  if typ ~= "party" and typ ~= "raid" then return nil end
  if typ == "party" and get("dungeons") == false then return nil end
  if typ == "raid" and get("raids") == false then return nil end
  local name, _, _, _, _, _, _, instID = A.Safe(_G.GetInstanceInfo)
  name = A.Str(name); if not name then return nil end
  return name, tonumber(instID) or 0
end
function B.Shown() return win ~= nil and win:IsShown() end
function B.Update(force)
  local name, inst
  if st.test then name, inst = st.name, st.inst else name, inst = where() end
  local active = ns.Modules.IsOn("dungeonbar") and name and not st.hidden
  if active and get("hideDone") == true and st.list and #st.list > 0 and count() >= #st.list and not st.test then active = false end
  if not active then if win and win:IsShown() then win:Hide() end; if not name then st.list, st.inst = nil, nil; B.Arm(false) end return end
  if force or st.inst ~= inst or st.name ~= name or not st.list then
    st.name, st.inst = name, inst; st.wing = nil
    if not st.test then st.enterT = time and time() or nil end
    if not st.test then
      st.list = list(name); st.kills = st.list and loadKills(inst) or {}; st.drops = (st.list and runs()[inst] and type(runs()[inst].d) == "table" and next(st.kills)) and runs()[inst].d or {}
      if st.list and #st.list > 0 and count() >= #st.list then st.kills = {}; st.drops = {}; save() end      -- a finished dungeon: this is a new run
      if next(st.kills) then armReset() end
    end
  end
  if not st.list then if win then win:Hide() end; return end
  ensure(); B.Paint(); win:Show()
  if not st.test then B.Arm(true) end
end

-- ---------- noticing kills ----------
-- 5.0.256: kills were kept for 2 hours per dungeon whatever happened. They now clear when the game says the instance was reset, when you start a dungeon you had finished, or with the Reset kills button.
function B.Reset()
  local r = runs(); for k in pairs(r) do r[k] = nil end
  st.kills = {}; st.drops = {}; if st.list then B.Update(true) end
end
armReset = function()
  if resetTimer then return end
  resetTimer = true
  ns.Ev.On("CHAT_MSG_SYSTEM", "dbarreset", function(_, text)
    if type(text) == "string" and not A.IsSecret(text) and text:lower():find("has been reset", 1, true) then B.Reset() end
  end)
  ns.Sched.After(2 * 3600, function() ns.Ev.Off("CHAT_MSG_SYSTEM", "dbarreset"); resetTimer = nil end)
end
local function mark(i) if i and st.list and not st.kills[i] then st.kills[i] = true; st.lastKill = { i = i, t = A.Now() }; if not st.test then save(); armReset(); pcall(runKill) end; B.Update(); return true end end
local function byName(nm)
  nm = A.Str(nm); if not (st.list and nm) then return nil end
  do local f = ns.Data and rawget(ns.Data, "FIGHT"); nm = f and f[norm(nm)] or nm end      -- "Deathless Guardians" is the fight with Deathless Marrow
  for i, b in ipairs(st.list) do if norm(b.name) == norm(nm) or norm(nm):find(norm(b.name), 1, true) then return i end end
end
local function onLoot()
  if not (st.list and get("auto") ~= false) then return end
  local guid = A.Str(A.Safe(_G.GetLootSourceInfo, 1)); if not guid then return end
  local npc = tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)")); if not npc then return end
  for i, b in ipairs(st.list) do if b.npc == npc then mark(i); st.lastKill = { i = i, t = A.Now() }; return end end   -- 5.0.341: looting the corpse also (re)starts the window for filing who won what
end
-- 5.0.312: who got what from a boss: loot lines in chat in the two minutes after a kill are filed under that boss (uncommon and better)
local QCOL = { ["1eff00"] = true, ["0070dd"] = true, ["a335ee"] = true, ["ff8000"] = true, ["e6cc80"] = true }
local function onChatLoot(_, text)
  local k = st.lastKill; if not (k and st.list and A.Now() - k.t < 300) then return end
  if type(text) ~= "string" or A.IsSecret(text) then return end
  text = text:gsub("^|H[^|]*|h%[[^%]]-%]|h:%s*", ""):gsub("^%[[^%]]-%]:%s*", "")   -- 5.0.341: this client starts loot lines with "[Loot]: "
  local col, id = text:match("|cff(%x%x%x%x%x%x)|Hitem:(%d+)")
  if col then if not QCOL[col:lower()] then return end
  else   -- 5.0.341: the modern link colour form |cnIQ3:|Hitem:...  (quality 2 = uncommon and up)
    local q; q, id = text:match("|cnIQ(%d):|Hitem:(%d+)"); if not (q and tonumber(q) >= 2) then return end
  end
  if not id then return end
  local who = text:match("^(.-) won: ") or text:match("^(.-) receives loot") or text:match("^(.-) receives item")
  if text:find("^You receive") or text:find("^You won") then who = A.Str(A.Safe(_G.UnitName, "player")) end
  if not who then return end
  who = cleanWho(who); if who == "You" then who = A.Str(A.Safe(_G.UnitName, "player")) or who end
  local d = st.drops[k.i] or {}; st.drops[k.i] = d
  for _, e in ipairs(d) do if tostring(e.id) == id then if text:find(" won: ", 1, true) or not e.who then e.who = who; if not st.test then pcall(runDrop, k.i, id, e.nm, who) end end return end end
  local nm = text:match("|Hitem:[^|]*|h%[(.-)%]|h") or text:match("%[(.-)%]")
  if not st.test then pcall(runDrop, k.i, id, nm, who) end      -- 5.0.722: the run history keeps every drop, the bar shows four per boss
  if #d >= 4 then return end
  d[#d + 1] = { id = id, nm = nm, who = who }
  if not st.test then save() end
  B.Paint()
end
local function onTarget()
  if not st.list then return end
  seeWing("target")
  local i = matchBoss("target"); local was = st.cur; st.cur = i
  if i and (learnFace("target") or snap("target")) then was = -1 end
  if i and get("auto") ~= false and A.Yes(_G.UnitIsDead, "target") then mark(i); return end
  if was ~= i then B.Paint() end
end
local EV = {
  ENCOUNTER_END = function(_, _, name, _, _, success) if success == 1 and get("auto") ~= false then mark(byName(name)) end end,
  BOSS_KILL = function(_, _, name) if get("auto") ~= false then mark(byName(name)) end end,
  ZONE_CHANGED_INDOORS = function() ns.Ev.Coalesce("dbarwing", 1, function() local w = wingHere(st.list); if w and w ~= st.wing then st.wing = w; B.Paint() end end) end, LOOT_OPENED = onLoot, PLAYER_TARGET_CHANGED = onTarget, CHAT_MSG_LOOT = onChatLoot,
  ZONE_CHANGED = function() ns.Ev.Coalesce("dbarwing", 1, function() local w = wingHere(st.list); if w and w ~= st.wing then st.wing = w; B.Paint() end end) end,
  UPDATE_MOUSEOVER_UNIT = function() seeWing("mouseover"); if learnFace("mouseover") or snap("mouseover") then ns.Ev.Coalesce("dbarpaint", 1, B.Paint) end end,
  NAME_PLATE_UNIT_ADDED = function(_, unit) if type(unit) == "string" then seeWing(unit) end if type(unit) == "string" and (learnFace(unit) or snap(unit)) then ns.Ev.Coalesce("dbarpaint", 1, B.Paint) end end,
}
-- these events are listened to only while you are inside a dungeon
function B.Arm(on)
  if on == st.armed then return end
  st.armed = on
  for e, fn in pairs(EV) do if on then ns.Ev.On(e, "dbar", function(ev, ...) if st.list and not st.test then fn(ev, ...) end end) else ns.Ev.Off(e, "dbar") end end
end
-- the entry card: once per visit, what the dungeon is, where it starts and what to watch for (only when Mentor has notes for it)
local carded
function B.Card(force)
  local name = where(); if not name and not force then return end
  name = name or st.name or (force and "Excavation Site: Wetlands") or nil; local nd = name and notes(name); if not (nd and nd.info) then return end
  if not force and (carded == name or get("card") == false) then return end
  carded = name
  local rows = {}
  for _, e in ipairs(nd.info) do rows[#rows + 1] = { type = e[1], text = e[2] } end
  local bosses = st.list and #st.list or 0
  if bosses > 0 then rows[#rows + 1] = { type = "boss", text = ("Bosses: %d. Hover a portrait on the boss bar for tips."):format(bosses) } end
  ns.Dock.Show("dungeoninfo", { force = true, title = name, icon = "Interface\\Icons\\INV_Misc_Map_01", w = 340, rows = rows, tip = "What this dungeon is and what to watch for, from player guides. Right-click to snooze.",
    lineTypes = { { key = "level", label = "Levels" }, { key = "where", label = "Entrance" }, { key = "watch", label = "Watch for" }, { key = "boss", label = "Bosses" } } })
  ns.Sched.After(300, function() if carded == name then ns.Dock.Hide("dungeoninfo") end end)      -- it goes away by itself
end
function B.OnEvent(ev) if ev == "PLAYER_ENTERING_WORLD" then if not where() then st.hidden = false; carded = nil end B.Update(); ns.Sched.After(2, function() B.Card() end) end end   -- leaving the dungeon brings the bar back for the next one
function B.OnLogin()
  B.Update() end

-- an example to look at outside a dungeon (the preview)
function B.Test(on)   -- on = true: show the example, false: end it, nil: flip
  if on == true and st.test then return end
  if on == false and not st.test then return end
  if st.test then st.test = false; st.list = nil; st.kills = {}; st.drops = {}; if win then win:Hide() end; B.Update(); return end
  local l = list("The Deadmines") or { { name = "Boss one", loot = {} }, { name = "Boss two", loot = {} }, { name = "Boss three", loot = {} } }
  st.test, st.list, st.name, st.inst, st.kills, st.hidden = true, l, "The Deadmines", -1, { [1] = true, [2] = true }, false
  ensure(); B.Paint(); win:Show()
  ns.Sched.After(30, function() if st.test then B.Test() end end)      -- the example closes by itself; it is not your run
end
B.Preview = function() B.Test() end
function B.EndTest() B.Test(false) end   -- Move windows calls this when it closes: an example never outlives it
function B.Status()
  local name, inst = where()
  return table.concat({ "Dungeon bar | module " .. ns.Modules.StatusText("dungeonbar"), "in a dungeon or raid: " .. tostring(name) .. " (id " .. tostring(inst) .. ")",
    "boss list: " .. (st.list and (#st.list .. " bosses, " .. count() .. " killed") or "none for this place"), "listening: " .. tostring(st.armed) .. " | hidden by you: " .. tostring(st.hidden),
    "data loaded: " .. tostring(ns.Data and ns.Data.DJ ~= nil), "wing: " .. tostring(st.wing) .. " (subzone \"" .. tostring(A.Str(A.Safe(_G.GetSubZoneText))) .. "\", minimap \"" .. tostring(A.Str(A.Safe(_G.GetMinimapZoneText))) .. "\", zone \"" .. tostring(A.Str(A.Safe(_G.GetZoneText))) .. "\")" }, "\n")
end
-- the Forever dungeons the bar knows, for the Dev check
function B.Known() if not ns.Load("dj") then return 0 end local n = 0; for _ in pairs(ns.Data.DJ or {}) do n = n + 1 end return n end

S.Define("dungeonbar", {
  { key = "dungeons", default = true, kind = "check", label = "Show in dungeons", tip = "Show the bar in 5-player dungeons.", tab = "Show" },
  { key = "raids", default = true, kind = "check", label = "Show in raids", tip = "Show the bar in raids.", tab = "Show" },
  { key = "auto", default = true, kind = "check", label = "Notice kills", tip = "Notice kills by itself. Marks a boss killed when the game says it died, when you loot its corpse, or when you target it dead. Off: only your right-clicks count.", tab = "Show" },
  { key = "tips", default = true, kind = "check", label = "Boss tips", tip = "Hover a boss portrait for a short how-to-fight note and its level, where Mentor has one (written from player guides).", tab = "Show" },
  { key = "card", default = true, kind = "check", label = "Dungeon card", tip = "A card when you enter a dungeon Mentor has notes for: levels, entrance and what to watch for. It goes away by itself after five minutes; right-click snoozes it.", tab = "Show" },
  { key = "fold", default = true, kind = "check", label = "Fold killed bosses", tip = "A killed boss folds sideways to a narrow card (portrait and check mark only), so the bar gets shorter in width as you go. Hover it for the loot, right-click to mark it not killed.", tab = "Look" },
  { key = "hideDone", default = false, kind = "check", label = "Hide when done", tip = "Hide when every boss is dead. The bar goes away once the last boss is marked killed.", tab = "Show" },
  { key = "names", default = true, kind = "check", label = "Boss names", tip = "The name under each portrait.", tab = "Look" },
  { key = "count", default = true, kind = "check", label = "Kills / bosses", tip = "The 'Bosses 0 / 4' count above the portraits.", tab = "Look" },
  { key = "check", default = true, kind = "check", label = "Check mark", tip = "Check mark on killed bosses. A check mark over each boss you killed.", tab = "Look" },
  { key = "level", default = true, kind = "check", label = "Boss levels", tip = "Each boss's level in the corner of its card (from Mentor's dungeon notes), coloured against your own level.", tab = "Look" },
  { key = "ring", default = true, kind = "check", label = "Gold ring", tip = "Gold ring on the current boss. A ring around the boss you are on (your target, else the next one not killed).", tab = "Look" },
  { key = "loot", default = true, kind = "check", label = "Loot drops", tip = "A row of small drop icons under each boss (hover one for the item, shift-click links it). A green frame marks a drop that would be an upgrade for you.", tab = "Look" },
  { key = "upg", default = true, kind = "check", label = "Mark upgrades", tip = "Green frame on a drop icon, and a line in the boss tooltip, when the item would be better than what you wear.", tab = "Look" },
  { key = "lootN", default = 4, kind = "slider", min = 1, max = 8, step = 1, label = "Drops per boss", tip = "How many drop icons show under each boss (the tooltip lists up to ten).", tab = "Look" },
  { key = "lootSize", default = 16, kind = "slider", min = 12, max = 28, step = 2, label = "Drop icon size", tip = "Size of the small loot icons.", tab = "Look" },
  { key = "icon", default = 40, kind = "slider", min = 20, max = 64, step = 2, label = "Portrait size", tip = "Size of each boss portrait.", tab = "Look" },
  { key = "nameSize", default = 9, kind = "slider", min = 7, max = 16, step = 1, label = "Name text size", tip = "Size of the boss names.", tab = "Look" },
  { key = "perRow", default = 6, kind = "slider", min = 3, max = 20, step = 1, label = "Bosses per row", tip = "How many bosses fit on one row before it wraps.", tab = "Look" },
  { key = "dimDead", default = 45, kind = "slider", min = 0, max = 100, step = 5, label = "Dead boss dim", tip = "Killed boss brightness. How bright a killed boss stays.", tab = "Look" },
})
S.OnChange("dungeonbar", "dbar", function() B.Update(true) end)
ns.Mark("Helpers/DungeonBar")

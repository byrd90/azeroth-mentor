-- Roadmap: one window that shows what is still "coming soon" and what is finished. Dev tool (Dev tools tab > Coming soon, /am5 soon).
--   Coming soon  : modules not ported yet, placeholder settings and features inside finished modules, features that are dev-only
--   Finished     : modules that are on, their built features, public-ready features, and the test rows YOU marked Works
--   Your marks   : what you marked Broken or Change it, so the list of work left is in one place
-- It reads the same registries the rest of the addon uses (modules, settings, features, test marks), so it is never out of date.
local ns = AzerothMentor5NS
local R = {}
ns.Roadmap = R
local W = ns.Window

local COL = { soon = { 1, .78, .25 }, done = { .4, 1, .5 }, mine = { .55, .8, 1 }, bad = { 1, .5, .45 }, head = { 1, 1, 1 }, dim = { .65, .65, .7 } }
local function isSoon(s) return type(s) == "string" and s:lower():find("coming soon", 1, true) ~= nil end
local function clean(s) return (tostring(s):gsub("%s*%(coming soon%)", ""):gsub("%s*%(Coming soon%)", "")) end

local function tests() return (AzerothMentor5DB and AzerothMentor5DB.tests) or {} end

-- returns { soon = {sections}, done = {sections}, mine = {sections} }; a section is { title, rows = { {text, tag} } }
function R.Collect()
  local M, S = ns.Modules, ns.Settings
  local out = { soon = {}, done = {}, mine = {} }
  local function sec(list, title) for _, s in ipairs(list) do if s.title == title then return s end end local s = { title = title, rows = {} }; list[#list + 1] = s; return s end
  local AREA = { gear = "Gear", combat = "Combat", me = "My character", tools = "Tools", profs = "Professions", world = "World", learn = "Learn" }
  for _, key in ipairs(M.Keys and M.Keys() or {}) do
    local d = M.Get(key)
    local area = AREA[d.area] or d.area or "Other"
    if d.status == "on" then
      local sd, sf = sec(out.done, area), sec(out.soon, area)
      sd.rows[#sd.rows + 1] = { text = d.label, tag = "module", head = true }
      for _, f in ipairs(d.features or {}) do
        if isSoon(f) then sf.rows[#sf.rows + 1] = { text = d.label .. ": " .. clean(f), tag = "soon" }
        else sd.rows[#sd.rows + 1] = { text = "   " .. f, tag = "built" } end
      end
      for _, m in ipairs({ key, "collect", "alts" }) do
        for _, sp in ipairs(S.List(m)) do
          if m == key or d.key == "items" then
            if sp.soon or isSoon(sp.label) then sf.rows[#sf.rows + 1] = { text = d.label .. " setting: " .. clean(sp.label), tag = "soon" } end
          end
        end
      end
    else
      sec(out.soon, area).rows[#sec(out.soon, area).rows + 1] = { text = d.label, tag = "module", note = "not ported from 4.6 yet" }
    end
  end
  -- features switched by Dev mode
  for _, k in ipairs(ns.featureOrder or {}) do
    local f = ns.Features[k]
    if f.ready then sec(out.done, "Features").rows[#sec(out.done, "Features").rows + 1] = { text = f.label, tag = "public-ready" }
    else sec(out.soon, "Features").rows[#sec(out.soon, "Features").rows + 1] = { text = f.label, tag = "dev only", note = f.note } end
  end
  -- the owner's marks
  for _, a in ipairs(ns.TestData or {}) do
    for _, feat in ipairs(a.feats) do
      local r = (tests()[a.key] or {})[feat]
      if r and r.r == "works" then sec(out.done, "You marked Works").rows[#sec(out.done, "You marked Works").rows + 1] = { text = a.label .. ": " .. feat, tag = "you", note = r.note } end
      if r and (r.r == "broken" or r.r == "change") then
        local s = sec(out.mine, r.r == "broken" and "Broken" or "Change it")
        s.rows[#s.rows + 1] = { text = a.label .. ": " .. feat, tag = r.r, note = r.note }
      end
    end
  end
  return out
end

function R.Text(view)
  local data = R.Collect()
  local L = { "Azeroth Mentor 5 roadmap  " .. tostring(ns.version) .. "  (" .. (view == "done" and "finished" or view == "mine" and "your marks" or "coming soon") .. ")" }
  for _, s in ipairs(data[view] or {}) do
    if #s.rows > 0 then L[#L + 1] = ""; L[#L + 1] = "== " .. s.title .. " =="; for _, r in ipairs(s.rows) do L[#L + 1] = r.text .. (r.note and (" - " .. r.note) or "") end end
  end
  return table.concat(L, "\n")
end

local ROWH = 16
function R.Draw()
  local f = R.win; if not f then return end
  local view = f.view or "soon"
  local data = R.Collect()
  local n, total = 0, 0
  local function put(text, r, g, b, x, h)
    n = n + 1
    local fs = f.rows[n]; if not fs then fs = W.text(f.content, "GameFontHighlightSmall", "text"); fs:SetJustifyH("LEFT"); f.rows[n] = fs end
    fs:ClearAllPoints(); fs:SetPoint("TOPLEFT", x or 4, -f.y); fs:SetWidth(470 - (x or 4)); fs:SetText(text); fs:SetTextColor(r, g, b); fs:Show()
    f.y = f.y + (h or ROWH)
  end
  f.y = 2
  local colour = view == "soon" and COL.soon or view == "done" and COL.done or COL.bad
  for _, s in ipairs(data[view] or {}) do
    if #s.rows > 0 and n < 380 then
      f.y = f.y + 4
      put(("%s  (%d)"):format(s.title, #s.rows), COL.head[1], COL.head[2], COL.head[3], 4, 18)
      for _, r in ipairs(s.rows) do
        if n < 380 then
          total = total + (r.head and 0 or 1)
          local c = r.head and COL.head or (r.tag == "you" and COL.mine) or colour
          put(r.text .. (r.note and ("  |cff9a9a9a" .. r.note .. "|r") or ""), c[1], c[2], c[3], 12)
        end
      end
    end
  end
  for i = n + 1, #f.rows do f.rows[i]:Hide() end
  f.content:SetHeight(math.max(10, f.y + 6))
  f.foot:SetText(total == 0 and "Nothing here." or (total .. " item" .. (total == 1 and "" or "s")))
  for k, b in pairs(f.tabs) do b:SetSelected(k == view) end
end

function R.Show(view)
  local f = R.win
  if not f then
    f = W.New({ key = "roadmap", title = "Coming soon and finished", w = 520, h = 520 })
    f.rows, f.tabs = {}, {}
    local tb = {}
    for _, t in ipairs({ { "soon", "Coming soon" }, { "done", "Finished" }, { "mine", "Your marks" } }) do
      local b = W.Button(f.body, t[2], function() f.view = t[1]; R.Draw() end, 110, 22); f.tabs[t[1]] = b; tb[#tb + 1] = b
    end
    W.Flow(tb, 0, 0, 380, 4, 22, 90)
    f.copy = W.Button(f.body, "Copy text", function() ns.TestWin.Copy(R.Text(f.view or "soon")) end, 90, 22); f.copy:SetPoint("TOPRIGHT", -24, 0)
    f.scroll = CreateFrame("ScrollFrame", "AM5Scroll_roadmap", f.body, "UIPanelScrollFrameTemplate"); ns.Window.SkinScroll(f.scroll)
    f.scroll:SetPoint("TOPLEFT", 0, -28); f.scroll:SetPoint("BOTTOMRIGHT", -24, 22)
    f.inset = W.fill(f.scroll, "BACKGROUND", "inset"); f.inset:SetAllPoints()
    f.content = CreateFrame("Frame", nil, f.scroll); f.content:SetSize(480, 10); f.scroll:SetScrollChild(f.content)
    f.foot = W.text(f.body, "GameFontHighlightSmall", "dim"); f.foot:SetPoint("BOTTOMLEFT", 0, 2)
    R.win = f
  end
  if view then f.view = view end
  f:Show(); f:Raise(); R.Draw()
end
ns.Mark("Tools/Roadmap")

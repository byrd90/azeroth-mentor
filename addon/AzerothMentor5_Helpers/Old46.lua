-- Old 4.6 notice: when Azeroth Mentor 4.6's own code is still running beside 5.0 (the AzerothMentor folder is not the small stub), one card says so and how to switch it off.
-- It only loads at login in that case (the module's onLogin checks first), shows once per session, and snoozes with a right-click. It changes nothing and deletes nothing.
local ns = AzerothMentor5NS
local O = {}; ns.Old46 = O
local S = ns.Settings
local I = "Interface\\Icons\\"
function O.Running()
  if rawget(_G, "SLASH_MENTORNEXT1") then return true end      -- 4.6 registers /mn when its own code runs; the stub does not
  local meta = (_G.C_AddOns and _G.C_AddOns.GetAddOnMetadata) or _G.GetAddOnMetadata
  local loaded = (_G.C_AddOns and _G.C_AddOns.IsAddOnLoaded) or _G.IsAddOnLoaded
  if not (meta and loaded) then return false end
  local ok, isOn = pcall(loaded, "AzerothMentor"); if not (ok and isOn) then return false end
  local ok2, v = pcall(meta, "AzerothMentor", "Version")
  return ok2 and type(v) == "string" and v ~= "4.6-stub"
end
function O.Card(force)
  if not (ns.Modules.IsOn("old46") and S.Get("old46", "card") ~= false) then ns.Dock.Hide("old46"); return end
  if not force and not O.Running() then ns.Dock.Hide("old46"); return end
  if not force and not O.said and _G.DEFAULT_CHAT_FRAME then O.said = true; DEFAULT_CHAT_FRAME:AddMessage("|cff9ad0ffAzeroth Mentor 5:|r |cffffd060Azeroth Mentor 4.6 is still on|r next to Azeroth Mentor 5. first move your data (Settings > General > Move over from 4.6), then Esc > AddOns, untick Azeroth Mentor (the 4.6 one) and reload. Details are on the card by the dock.") end
  local rows, btns = { { type = "state", text = "|cffffd060Azeroth Mentor 4.6 is still on.|r Azeroth Mentor 5 does the same jobs, so both would show the same things." } }, {}
  if ns.Load and ns.Load("tools") and ns.Migrate and ns.Migrate.StepText then
    local txt, nxt = ns.Migrate.StepText()
    rows[#rows + 1] = { type = "how", text = txt }
    local label = nxt == 1 and "1. Move my data" or nxt == 2 and "2. See who must log in" or "3. Turn 4.6 off"
    btns[1] = { label, function() if nxt == 3 and ns.Migrate.Disable46() then O.Card(true) else ns.Migrate.Show() end end }
  else
    btns[1] = { "Move my data", function() if ns.Load and ns.Load("tools") and ns.Migrate then ns.Migrate.Show() end end }
  end
  ns.Dock.Show("old46", { force = force, title = "Notice", icon = I .. "INV_Misc_Book_09", w = 380, rows = rows, badge = "!", buttons = btns,
    lineTypes = { { key = "state", label = "What is wrong" }, { key = "how", label = "Checklist" } },
    tip = "Shown only while the old 4.6 code is running beside Azeroth Mentor 5. Right-click to snooze." })
end
function O.OnLogin()
  if type(_G.NextPressAM2CharDB) == "table" and ns.Load and ns.Load("tools") and ns.Migrate and ns.Migrate.Characters then pcall(ns.Migrate.Characters) end   -- moves THIS character's own 4.6 data, once, whenever 4.6 or the stub is loaded
  O.Card(false)
end
function O.Report() return "Old 4.6 notice: 4.6 code running = " .. tostring(O.Running()) .. "; card setting = " .. tostring(S.Get("old46", "card") ~= false) end
S.Define("old46", { { key = "card", default = true, kind = "check", label = "Notice", tip = "Tell me when 4.6 is still running. One card at login, only while Azeroth Mentor 4.6's own code is loaded next to 5. While off nothing checks.", tab = "Notice" } })
ns.Mark("Helpers/Old46")

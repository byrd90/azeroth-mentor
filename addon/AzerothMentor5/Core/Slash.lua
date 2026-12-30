-- Core/Slash: /am5 opens the beta window; /am5 export opens the copy window with your test marks; /am5 bags opens the compact bags (/am5 bags options: its settings). The AM button is the first icon of the dock (Core/Dock.lua).
local _, ns = ...
-- Release check (5.0.352): draws every module's live preview and reports errors, time and memory for each, so one click shows what is broken or heavy.
-- It never presses action buttons (some change things). The same walk, with the buttons too, runs on the developer's side before each release.
function ns.ReleaseCheck()
  local out, bad, nm = {}, 0, 0
  local clock = _G.debugprofilestop
  for _, key in ipairs(ns.Modules.list or {}) do
    local m = ns.Modules.Get(key)
    if type(m) == "table" and type(m.preview) == "function" then
      nm = nm + 1
      local e0, k0, t0 = ns.errCount or 0, collectgarbage("count"), clock and clock() or 0
      local ok, e = pcall(m.preview)
      local ms, kb = (clock and clock() or 0) - t0, collectgarbage("count") - k0
      local newErr = (ns.errCount or 0) - e0
      if not ok or newErr > 0 then bad = bad + 1; out[#out + 1] = ("BROKEN  %s: %s"):format(key, tostring(not ok and e or ns.errors[#ns.errors])) end
      if ms > 30 or kb > 400 then out[#out + 1] = ("HEAVY   %s: preview took %.0f ms and %.0f KB"):format(key, ms, kb) end
    end
  end
  table.insert(out, 1, ("Release check: %d previews drawn, %d broken. Version %s."):format(nm, bad, tostring(ns.version)))
  if bad == 0 and #out == 1 then out[#out + 1] = "All previews drew without an error." end
  return table.concat(out, "\n")
end
SLASH_AM51 = "/am5"; SLASH_AM52 = "/azeroth5"
SlashCmdList["AM5"] = function(msg)
  local raw = msg or ""
  msg = raw:lower()
  if msg == "export" then ns.TestWin.Copy(ns.TestWin.Export())
  elseif msg == "site" or msg == "web" or msg == "website" then if ns.Load("ui") and ns.Shell and ns.Shell.Site then ns.Shell.Site() end
  elseif msg:find("^dev") and msg ~= "devtools" then ns.TryDev(); local sh = ns.Shell; if sh and sh.win and sh.win:IsShown() then sh.Layout() end if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("Azeroth Mentor 5: Dev mode " .. (ns.DevMode() and "ON" or "off")) end
  elseif msg:find("^feature ") then
    local k, v = msg:match("^feature%s+(%S+)%s*(%S*)"); if k and ns.Features[k] then ns.SetFeature(k, v ~= "off") end
    ns.Dev.Show()
  elseif msg:find("^photo") then if ns.Load("tools") then ns.Photo.Command((msg:gsub("^photo%s*", ""))) end
  elseif msg == "check" then ns.TestWin.Copy(ns.ReleaseCheck())
  elseif msg == "features" then ns.TestWin.Copy(ns.FeatureReport())
  elseif msg == "look" then ns.Look.Show()
  elseif msg == "devtools" then ns.Dev.Show()
  elseif msg == "new" then ns.Dev.Notes()
  elseif msg == "errors" then ns.TestWin.Copy(#ns.errors > 0 and table.concat(ns.errors, "\n") or "(no errors)")
  elseif msg == "layout" or msg == "move" then ns.Layout.Move(true)
  elseif msg == "spot" then ns.Layout.Spot(true)
  elseif msg == "debug" or msg == "debug off" then if msg == "debug off" then ns.SetDebugMode(false) elseif not ns.DebugMode() then ns.SetDebugMode(true) elseif ns.FeatureOn("debug") then ns.Debug.Show() end local sh = ns.Shell; if sh and sh.win and sh.win:IsShown() then sh.Layout() end if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("Azeroth Mentor 5: Debug mode " .. (ns.DebugMode() and "ON: the Dev tools tab, test marks and reports are shown. /am5 debug opens the Debug tools; /am5 debug off turns it off." or "off")) end
  elseif msg == "soon" or msg == "roadmap" then ns.Roadmap.Show()
  elseif msg == "places" then ns.Places.Window(true)
  elseif msg == "addons" then ns.AddonMgr.Open()
  elseif msg == "professions" or msg == "profs" then ns.Professions.Open()
  elseif msg == "talents" then ns.Talents.Open()
  elseif msg == "combat" then ns.Combat.Open()
  elseif msg == "compare" then ns.Combat.Open("group")
  elseif msg:find("^lab") then if ns.Modules.Load("lab") then ns.Lab.Command((msg:gsub("^lab%s*", ""))) end
  elseif msg:find("^np") then ns.NextPress.Slash((msg:gsub("^np%s*", "")))
  elseif msg == "mailsaved" then if ns.Modules.Load("mail") and ns.MailSaved then ns.MailSaved.Open() end
  elseif msg == "gold" then if ns.Modules.IsOn("gold") and ns.Load("extras") then ns.Gold.Open() end
  elseif msg:find("^gold") or msg:find("^ledger") then if ns.Modules.IsOn("ledger") and ns.Load("extras") then ns.Ledger.Command((msg:gsub("^%a+%s*", ""))) end
  elseif msg == "party" then ns.Party.Open()
  elseif msg == "ring" then if ns.Modules.IsOn("launcher") then ns.Launcher.Toggle() end
  elseif msg == "keys" then ns.Keys.Open()
  elseif msg == "bags" then if ns.Modules.IsOn("bags") and (ns.Loaded.bags or ns.Modules.Load("bags")) then ns.Bags.Toggle() elseif ns.Api.InCombat() then if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("Azeroth Mentor 5: compact bags load out of combat. Try again when the fight ends.") end else ns.Shell.OpenModule("bags") end
  elseif msg == "bags options" or msg == "bags settings" then ns.Shell.OpenModule("bags")
  elseif msg == "setup" then if ns.Modules.IsOn("setup") and ns.Load("tools") then ns.Setup.Open(1) end
  elseif msg == "showcase" then if ns.Modules.IsOn("showcase") and ns.Load("extras") then ns.Showcase.Open() end
  elseif msg == "tour" then if ns.Modules.IsOn("tour") and ns.Load("tools") then ns.Tour.Start() end
  elseif msg == "guide" then ns.Guide.Show()
  elseif msg == "overlap" then ns.Overlap.Reset()
  elseif msg == "upgrades" then ns.Upgrades.Card(true)
  elseif msg == "upgrade history" or msg == "upgrades history" then ns.Upgrades.History()
  elseif msg == "wins" or msg == "groupwins" then ns.GroupWins.Card(true)
  elseif msg == "wins history" or msg == "win history" then ns.GroupWins.History()
  elseif msg == "chat" then ns.Chat.Toggle()
  elseif msg == "record" or msg:find("^record ") then ns.Chat.Record((raw:gsub("^%S+%s*", "")))
  elseif msg == "snip" then ns.Chat.Snip()
  elseif msg == "dock" then ns.Dock.ShowDock()
  elseif msg == "share" or msg == "health" then ns.Share.Open(msg)
  elseif msg == "bug" then ns.Dock.BugReport()
  elseif msg == "test" then ns.TestWin.Toggle()
  -- last: a feature's name opens its settings page. Above the named commands it caught chat, upgrades, groupwins, setup, tour and showcase first (5.0.665)
  elseif ns.Modules.Get(msg) and ns.Modules.Get(msg).area then ns.Shell.OpenModule(msg)
  else ns.Shell.Toggle() end
end

ns.Ev.On("PLAYER_LOGIN", "slash", function()
  if _G.DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cffff9ad0Azeroth Mentor 5|r " .. tostring(ns.version) .. " loaded. /am5 to open, /am5 new for what changed.") end
  -- after an update, open What's new once (switch it off with Show on updates in that window)
  local seen = AzerothMentor5DB and AzerothMentor5DB.notesSeen
  if seen and seen ~= tostring(ns.version) and AzerothMentor5DB.notesAuto ~= false and _G.C_Timer then C_Timer.After(5, function() pcall(ns.Dev.Notes) end) end
end)

ns.Mark("Core/Slash")

-- Diagnostic reports the developer can read without the player copying chat.
-- Everything said through ns.Report is printed AND stored in the saved
-- variables; after the player types /reload, read
--   F:\Games\World of Warcraft\_forever_\WTF\Account\<account>\SavedVariables\<Addon>.lua
-- (the user's account folder is 137380454#1).
local addonName, ns = ...

local Report = {}
ns.Report = Report

local lines

function Report.Start()
  local _, build, _, interface = GetBuildInfo()
  lines = { ("build %s, interface %s, %s"):format(tostring(build), tostring(interface),
    date and date("%Y-%m-%d %H:%M") or "") }
end

function Report.Say(text)
  print("|cff40ff40" .. addonName .. ":|r " .. text)
  if lines then lines[#lines + 1] = text end
end

-- db is the addon's SavedVariables table (set up in ADDON_LOADED).
function Report.Finish(db)
  db.report = lines
  lines = nil
end

-- Usage in a slash command:
--   Report.Start()
--   Report.Say("can disenchant: " .. tostring(known))
--   Report.Finish(MyAddonDB)

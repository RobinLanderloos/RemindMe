-- Cities with a class trainer, per class and faction (ADR 0003).
-- Source: Questie's Forever trainer lists + QuestieDB NPC zones, read in the
-- client with `/remindme research` (Game/Research.lua) and pasted here.
-- Not written from memory. Until it's filled, learning (opening a class
-- trainer) supplies the cities; a learned city always counts.
--   TrainerCities.DATA[class][faction] = { zone names }
local addonName, ns = ...

local TrainerCities = {}
ns.TrainerCities = TrainerCities

TrainerCities.DATA = {
  -- filled from /remindme research
}

-- Table cities for this class and faction, plus the learned ones.
function TrainerCities.For(class, faction, learned)
  local list, seen = {}, {}
  local function add(name)
    if type(name) == "string" and name ~= "" and not seen[name:lower()] then
      seen[name:lower()] = true
      list[#list + 1] = name
    end
  end
  local byFaction = TrainerCities.DATA[class or ""]
  if byFaction then
    for _, name in ipairs(byFaction[faction or ""] or {}) do add(name) end
  end
  for name in pairs(learned or {}) do add(name) end
  table.sort(list)
  return list
end

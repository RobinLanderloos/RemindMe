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
-- `extra` = more cities from installed addons (Questie's trainer lists).
function TrainerCities.For(class, faction, learned, extra)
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
  for _, name in ipairs(extra or {}) do add(name) end
  table.sort(list)
  return list
end

-- Profession trainer cities are learned only (opening a profession trainer):
-- { [profession] = { [zone] = true } } into { [profession:lower()] = { zones } }.
function TrainerCities.ByProfession(byProf)
  local map = {}
  for prof, zones in pairs(type(byProf) == "table" and byProf or {}) do
    local key = prof:lower()
    local seen, list = {}, map[key] or {}
    for _, z in ipairs(list) do seen[z:lower()] = true end
    for zone in pairs(zones) do
      if not seen[zone:lower()] then seen[zone:lower()] = true; list[#list + 1] = zone end
    end
    table.sort(list)
    map[key] = list
  end
  return map
end

-- Two { [profession] = { [zone] = true } } into a new one; a profession
-- keeps the first spelling seen.
function TrainerCities.MergeProfessions(...)
  local out, names = {}, {}
  for i = 1, select("#", ...) do
    for prof, zones in pairs(select(i, ...) or {}) do
      local name = names[prof:lower()] or prof
      names[prof:lower()] = name
      out[name] = out[name] or {}
      for zone in pairs(zones) do out[name][zone] = true end
    end
  end
  return out
end

-- The professions with a learned trainer, sorted.
function TrainerCities.Professions(byProf)
  local list = {}
  for prof in pairs(type(byProf) == "table" and byProf or {}) do list[#list + 1] = prof end
  table.sort(list)
  return list
end

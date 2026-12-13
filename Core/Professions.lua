-- Professions are picked from a list, never typed (ADR 0009). The list is
-- the standard names (Locales) plus every name the game gave us: the
-- character's own professions and those with a learned trainer, plus the
-- value already saved, so an older reminder keeps its choice. Pure Lua.
local addonName, ns = ...
local L = ns.L

local Professions = {}
ns.Professions = Professions

-- Standard name for a profession skill line ID (Questie keys trainers by it).
function Professions.BySkill(id) return L.PROFESSION_BY_SKILL[id] end

-- Sorted names, no duplicates (case-insensitive; the first spelling wins,
-- the game's own before the standard list).
function Professions.List(own, learned, current)
  local list, seen = {}, {}
  local function add(name)
    if type(name) == "string" and name ~= "" and not seen[name:lower()] then
      seen[name:lower()] = true
      list[#list + 1] = name
    end
  end
  for _, n in ipairs(own or {}) do add(n) end
  for _, n in ipairs(learned or {}) do add(n) end
  add(current)
  for _, n in ipairs(L.PROFESSION_NAMES) do add(n) end
  table.sort(list)
  return list
end

-- Pick-list items { value, label }; with anyLabel, "any" (value "") first.
function Professions.Items(own, learned, current, anyLabel)
  local items = {}
  if anyLabel then items[1] = { value = "", label = anyLabel } end
  for _, n in ipairs(Professions.List(own, learned, current)) do items[#items + 1] = { value = n, label = n } end
  return items
end

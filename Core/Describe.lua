-- Human-readable text for triggers, conditions and repeat settings. Pure Lua.
local addonName, ns = ...
local L = ns.L

local Describe = {}
ns.Describe = Describe

local function names(list)
  if type(list) ~= "table" or #list == 0 then return "?" end
  return table.concat(list, ", ")
end

local TRIGGER = {
  ZONE = function(t) return L.D_ZONE:format(names(t.values)) end,
  SUBZONE = function(t) return L.D_SUBZONE:format(names(t.values)) end,
  TRAINER_CITY = function() return L.D_TRAINER_CITY end,
  PROFESSION_TRAINER_CITY = function(t)
    local prof = t.profession and t.profession ~= "" and t.profession or L.D_PROFESSION
    return L.D_PROF_TRAINER_CITY:format(prof)
  end,
  TRAINER = function(t)
    if t.trainer == "CLASS" then return L.D_TRAINER_CLASS end
    if t.trainer == "PROFESSION" then
      if t.profession and t.profession ~= "" then return L.D_TRAINER_ONE:format(t.profession) end
      return L.D_TRAINER_PROFESSION
    end
    return L.D_TRAINER_ANY
  end,
  NPC = function(t) return L.D_NPC:format(names(t.values)) end,
  WINDOW = function(t) return L.D_WINDOW:format(L["WINDOW_" .. tostring(t.window)] or "?") end,
  LEVEL_UP = function() return L.D_LEVEL_UP end,
  LOGIN = function() return L.D_LOGIN end,
}

local CONDITION = {
  CLASS_TRAINING_DUE = function() return L.D_CLASS_DUE end,
  PROFESSION_NEAR_CAP = function(c)
    local prof = c.profession and c.profession ~= "" and c.profession or L.ANY_PROFESSION
    return L.D_NEAR_CAP:format(prof, tonumber(c.within) or 5)
  end,
  ITEM_COUNT_BELOW = function(c, itemName)
    return L.D_ITEM_BELOW:format(tonumber(c.value) or 1, itemName or ("item " .. tostring(c.itemID)))
  end,
  LEVEL_AT_LEAST = function(c) return L.D_LEVEL_AT_LEAST:format(tonumber(c.value) or 0) end,
  LEVEL_BELOW = function(c) return L.D_LEVEL_BELOW:format(tonumber(c.value) or 0) end,
  NOT_IN_INSTANCE = function() return L.D_NOT_IN_INSTANCE end,
}

function Describe.Trigger(t)
  local f = TRIGGER[t and t.type]
  return f and f(t) or L.D_UNKNOWN
end

function Describe.Condition(c, itemName)
  local f = CONDITION[c and c.type]
  return f and f(c, itemName) or L.D_UNKNOWN
end

function Describe.Repeat(r)
  local rep = r["repeat"] or {}
  if rep.mode == "cooldown" then return L.R_COOLDOWN_N:format(tonumber(rep.minutes) or 30) end
  return L["R_" .. tostring(rep.mode)] or L.R_every
end

-- "When: A or B. If: C and D. Repeat: …"
function Describe.Summary(r)
  local when = {}
  for _, t in ipairs(r.triggers or {}) do when[#when + 1] = Describe.Trigger(t) end
  local parts = { L.D_WHEN:format(#when > 0 and table.concat(when, L.D_OR) or L.D_NOTHING) }
  local cond = {}
  for _, c in ipairs(r.conditions or {}) do cond[#cond + 1] = Describe.Condition(c) end
  if #cond > 0 then parts[#parts + 1] = L.D_IF:format(table.concat(cond, L.D_AND)) end
  parts[#parts + 1] = Describe.Repeat(r)
  return table.concat(parts, " ")
end

-- Extra row text for a fired reminder: "5/20 in bags" for item counts.
function Describe.Progress(r, itemCounts)
  for _, c in ipairs(r.conditions or {}) do
    if c.type == "ITEM_COUNT_BELOW" and c.itemID then
      return L.D_PROGRESS:format(itemCounts and itemCounts[c.itemID] or 0, tonumber(c.value) or 1)
    end
  end
end

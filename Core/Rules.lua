-- Pure rule engine: no game calls. A rule is plain data:
--   {
--     id = "train-class", enabled = true, text = "New class spells to train",
--     trigger = { type = "ZONE_ENTER", zones = { "Orgrimmar" } },
--     conditions = { { type = "CLASS_TRAINING_DUE" } },
--     action = { type = "POPUP" },
--     ["repeat"] = { mode = "every" | "session" | "cooldown" | "untilDone", seconds = 600 },
--   }
-- Facts describe what just happened and who the player is:
--   { event = "ZONE_ENTER", zone = "Orgrimmar", subzone = "Valley of Honor",
--     window = "AUCTION", class = "WARRIOR", level = 12, name = "Robin",
--     lastClassTrainLevel = 10, professions = { { name, skill, max } }, itemCounts = { [id] = n } }
-- State is per character, kept in the saved variables:
--   { [ruleID] = { lastFired = time, session = true, done = true } }
local addonName, ns = ...

local Rules = {}
ns.Rules = Rules

local function lower(s) return type(s) == "string" and s:lower() or nil end

local function listHas(list, value)
  value = lower(value)
  if not list or not value then return false end
  for _, v in ipairs(list) do
    if lower(v) == value then return true end
  end
  return false
end

-- Each trigger type: does this event match the rule's trigger?
Rules.TRIGGERS = {
  ZONE_ENTER = function(t, f)
    if f.event ~= "ZONE_ENTER" then return false end
    if not t.zones or #t.zones == 0 then return true end
    return listHas(t.zones, f.zone) or listHas(t.zones, f.subzone)
  end,
  WINDOW_OPEN = function(t, f)
    return f.event == "WINDOW_OPEN" and (t.window == nil or t.window == f.window)
  end,
  LEVEL_UP = function(_, f) return f.event == "LEVEL_UP" end,
  LOGIN = function(_, f) return f.event == "LOGIN" end,
}

-- Each condition type: does it hold for these facts?
Rules.CONDITIONS = {
  CLASS = function(c, f) return listHas(c.classes or { c.value }, f.class) end,
  CHARACTER = function(c, f) return listHas(c.names or { c.value }, f.name) end,
  LEVEL_AT_LEAST = function(c, f) return (f.level or 0) >= (c.value or 0) end,
  LEVEL_BELOW = function(c, f) return (f.level or 0) < (c.value or math.huge) end,
  CLASS_TRAINING_DUE = function(_, f)
    return (f.level or 0) > (f.lastClassTrainLevel or 1)
  end,
  PROFESSION_NEAR_CAP = function(c, f)
    local within = c.within or 5
    for _, p in ipairs(f.professions or {}) do
      if (c.profession == nil or lower(c.profession) == lower(p.name))
        and p.max and p.max < (c.finalCap or 300) and p.skill >= p.max - within then
        return true
      end
    end
    return false
  end,
  ITEM_COUNT_BELOW = function(c, f)
    local have = f.itemCounts and f.itemCounts[c.itemID] or 0
    return have < (c.value or 1)
  end,
}

-- Unknown trigger or condition types never match: a rule saved by a newer
-- version stays quiet instead of erroring.
function Rules.Matches(rule, facts)
  if not rule or rule.enabled == false or not rule.trigger then return false end
  local trigger = Rules.TRIGGERS[rule.trigger.type]
  if not trigger or not trigger(rule.trigger, facts) then return false end
  for _, c in ipairs(rule.conditions or {}) do
    local check = Rules.CONDITIONS[c.type]
    if not check or not check(c, facts) then return false end
  end
  return true
end

-- May the rule fire again, given what it did before?
function Rules.Allowed(rule, st, now)
  if not st then return true end
  local r = rule["repeat"] or { mode = "every" }
  if r.mode == "session" then return not st.session end
  if r.mode == "untilDone" then return not st.done end
  if r.mode == "cooldown" then
    return not st.lastFired or now - st.lastFired >= (r.seconds or 600)
  end
  return true
end

-- The rules that should fire now, in list order.
function Rules.Due(rules, facts, state, now)
  local due = {}
  for _, rule in ipairs(rules or {}) do
    if Rules.Matches(rule, facts) and Rules.Allowed(rule, state and state[rule.id], now) then
      due[#due + 1] = rule
    end
  end
  return due
end

function Rules.MarkFired(state, rule, now)
  local st = state[rule.id] or {}
  st.lastFired, st.session = now, true
  state[rule.id] = st
end

function Rules.MarkDone(state, rule)
  local st = state[rule.id] or {}
  st.done = true
  state[rule.id] = st
end

-- Session flags are cleared on login so "once per session" works again.
function Rules.NewSession(state)
  for _, st in pairs(state) do st.session = nil end
end

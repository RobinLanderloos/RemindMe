-- Pure rule engine: no game calls (ADR 0004).
-- A reminder is plain data:
--   { id = "r1", enabled = true, text = "New class spells to train.",
--     triggers = { { type = "TRAINER_CITY" } },        -- any one fires it
--     conditions = { { type = "CLASS_TRAINING_DUE" } }, -- all must hold
--     ["repeat"] = { mode = "every" | "session" | "cooldown" | "untilDone", minutes = 30 },
--     sound = true, flash = false }
-- Facts describe what just happened and who the player is:
--   { event = "PLACE" | "TRAINER" | "NPC" | "WINDOW" | "LEVEL_UP" | "LOGIN",
--     zone, subzone, prevZone, prevSubzone, trainerCities = { names },
--     professionTrainerCities = { [profession:lower()] = { names } },
--     trainerKind = "CLASS" | "PROFESSION", trainerProfession, npc, window,
--     class, level, lastClassTrainLevel, inInstance,
--     professions = { { name, skill, max } }, itemCounts = { [itemID] = n } }
-- State per reminder (per character):
--   { lastFired = time, session = true, snoozed = true, done = true }
local addonName, ns = ...

local Rules = {}
ns.Rules = Rules

local function lower(s) return type(s) == "string" and s:lower() or nil end

local function listHas(list, value)
  value = lower(value)
  if type(list) ~= "table" or not value or value == "" then return false end
  for _, v in ipairs(list) do
    if lower(v) == value then return true end
  end
  return false
end
Rules.ListHas = listHas

-- Arriving from outside (ADR 0006): the place differs from the last one.
local function arrived(now, before) return lower(now) ~= lower(before) end

Rules.TRIGGERS = {
  -- A place: a zone or a subzone name (Ratchet is a subzone of The Barrens).
  ZONE = function(t, f)
    if f.event ~= "PLACE" then return false end
    if listHas(t.values, f.zone) and arrived(f.zone, f.prevZone) then return true end
    return lower(f.subzone) ~= lower(f.zone) and listHas(t.values, f.subzone) and arrived(f.subzone, f.prevSubzone)
  end,
  -- Older reminders only; the editor no longer offers it.
  SUBZONE = function(t, f)
    return f.event == "PLACE" and listHas(t.values, f.subzone) and arrived(f.subzone, f.prevSubzone)
  end,
  TRAINER_CITY = function(_, f)
    return f.event == "PLACE" and listHas(f.trainerCities, f.zone) and arrived(f.zone, f.prevZone)
  end,
  -- A city where a trainer of this profession (empty = any) was opened.
  PROFESSION_TRAINER_CITY = function(t, f)
    if f.event ~= "PLACE" or not arrived(f.zone, f.prevZone) then return false end
    local map = f.professionTrainerCities or {}
    local prof = lower(t.profession)
    if prof and prof ~= "" then return listHas(map[prof], f.zone) end
    for _, cities in pairs(map) do
      if listHas(cities, f.zone) then return true end
    end
    return false
  end,
  TRAINER = function(t, f)
    if f.event ~= "TRAINER" then return false end
    local want = t.trainer or "ANY"
    if want == "CLASS" then return f.trainerKind == "CLASS" end
    if want == "PROFESSION" then
      if f.trainerKind ~= "PROFESSION" then return false end
      return t.profession == nil or t.profession == "" or lower(t.profession) == lower(f.trainerProfession)
    end
    return true
  end,
  NPC = function(t, f) return f.event == "NPC" and listHas(t.values, f.npc) end,
  WINDOW = function(t, f) return f.event == "WINDOW" and (t.window == nil or t.window == f.window) end,
  LEVEL_UP = function(_, f) return f.event == "LEVEL_UP" end,
  LOGIN = function(_, f) return f.event == "LOGIN" end,
}

Rules.CONDITIONS = {
  CLASS_TRAINING_DUE = function(_, f)
    return (f.level or 0) > (f.lastClassTrainLevel or 1)
  end,
  PROFESSION_NEAR_CAP = function(c, f)
    local within = tonumber(c.within) or 5
    for _, p in ipairs(f.professions or {}) do
      if (c.profession == nil or c.profession == "" or lower(c.profession) == lower(p.name))
        and p.skill and p.max and p.max < (c.finalCap or 300) and p.skill >= p.max - within then
        return true
      end
    end
    return false
  end,
  ITEM_COUNT_BELOW = function(c, f)
    if not c.itemID then return false end
    local have = f.itemCounts and f.itemCounts[c.itemID] or 0
    return have < (tonumber(c.value) or 1)
  end,
  LEVEL_AT_LEAST = function(c, f) return (f.level or 0) >= (tonumber(c.value) or 0) end,
  LEVEL_BELOW = function(c, f) return (f.level or 0) < (tonumber(c.value) or math.huge) end,
  NOT_IN_INSTANCE = function(_, f) return not f.inInstance end,
}

-- Unknown trigger or condition types never match: a reminder saved by a
-- newer version stays quiet instead of erroring.
function Rules.Matches(reminder, facts)
  if type(reminder) ~= "table" or reminder.enabled == false then return false end
  local fired = false
  for _, t in ipairs(reminder.triggers or {}) do
    local check = Rules.TRIGGERS[t.type]
    if check and check(t, facts) then fired = true; break end
  end
  if not fired then return false end
  for _, c in ipairs(reminder.conditions or {}) do
    local check = Rules.CONDITIONS[c.type]
    if not check or not check(c, facts) then return false end
  end
  return true
end

-- Do the reminder's conditions still hold? (Used to drop stale rows.)
function Rules.ConditionsHold(reminder, facts)
  for _, c in ipairs(reminder.conditions or {}) do
    local check = Rules.CONDITIONS[c.type]
    if not check or not check(c, facts) then return false end
  end
  return true
end

-- May the reminder fire again, given what it did before? (ADR 0005)
function Rules.Allowed(reminder, st, now)
  if not st then return true end
  if st.snoozed then return false end
  local r = reminder["repeat"] or {}
  local mode = r.mode or "every"
  if mode == "session" then return not st.session end
  if mode == "untilDone" then return not st.done end
  if mode == "cooldown" then
    return not st.lastFired or now - st.lastFired >= (tonumber(r.minutes) or 30) * 60
  end
  return true
end

function Rules.Due(reminders, facts, state, now)
  local due = {}
  for _, reminder in ipairs(reminders or {}) do
    if Rules.Matches(reminder, facts) and Rules.Allowed(reminder, state and state[reminder.id], now) then
      due[#due + 1] = reminder
    end
  end
  return due
end

local function entry(state, id)
  local st = state[id] or {}
  state[id] = st
  return st
end

function Rules.MarkFired(state, reminder, now)
  local st = entry(state, reminder.id)
  st.lastFired, st.session = now, true
end

-- Done: an until-done reminder stops for good; others only close the row.
function Rules.Done(state, reminder)
  local mode = reminder["repeat"] and reminder["repeat"].mode
  if mode == "untilDone" then entry(state, reminder.id).done = true end
end

-- Not now: quiet for the rest of the session.
function Rules.NotNow(state, reminder)
  entry(state, reminder.id).snoozed = true
end

function Rules.Reset(state, reminder)
  state[reminder.id] = nil
end

-- A new session (login, not /reload) clears the session flags.
function Rules.NewSession(state)
  for _, st in pairs(state) do st.session, st.snoozed = nil, nil end
end

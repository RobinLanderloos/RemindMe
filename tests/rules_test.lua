local ns, test, eq = ...
local Rules = ns.Rules

local function rule(t)
  t.id = t.id or "r"
  return t
end

test("zone trigger matches zone or subzone, case-insensitive", function()
  local r = rule({ trigger = { type = "ZONE_ENTER", zones = { "orgrimmar", "Valley of Honor" } } })
  eq(Rules.Matches(r, { event = "ZONE_ENTER", zone = "Orgrimmar" }), true, "zone")
  eq(Rules.Matches(r, { event = "ZONE_ENTER", zone = "Durotar", subzone = "Valley of Honor" }), true, "subzone")
  eq(Rules.Matches(r, { event = "ZONE_ENTER", zone = "Durotar" }), false, "other zone")
  eq(Rules.Matches(r, { event = "WINDOW_OPEN", zone = "Orgrimmar" }), false, "other event")
end)

test("window trigger matches the named window only", function()
  local r = rule({ trigger = { type = "WINDOW_OPEN", window = "AUCTION" } })
  eq(Rules.Matches(r, { event = "WINDOW_OPEN", window = "AUCTION" }), true)
  eq(Rules.Matches(r, { event = "WINDOW_OPEN", window = "MERCHANT" }), false)
end)

test("all conditions must hold", function()
  local r = rule({
    trigger = { type = "LEVEL_UP" },
    conditions = { { type = "CLASS", value = "WARRIOR" }, { type = "LEVEL_AT_LEAST", value = 10 } },
  })
  eq(Rules.Matches(r, { event = "LEVEL_UP", class = "WARRIOR", level = 10 }), true)
  eq(Rules.Matches(r, { event = "LEVEL_UP", class = "MAGE", level = 10 }), false)
  eq(Rules.Matches(r, { event = "LEVEL_UP", class = "WARRIOR", level = 9 }), false)
end)

test("disabled rules and unknown types never match", function()
  eq(Rules.Matches(rule({ enabled = false, trigger = { type = "LOGIN" } }), { event = "LOGIN" }), false, "disabled")
  eq(Rules.Matches(rule({ trigger = { type = "NOPE" } }), { event = "LOGIN" }), false, "unknown trigger")
  eq(Rules.Matches(rule({ trigger = { type = "LOGIN" }, conditions = { { type = "NOPE" } } }), { event = "LOGIN" }), false, "unknown condition")
end)

test("class training is due once the level passed the last trainer visit", function()
  local c = { type = "CLASS_TRAINING_DUE" }
  eq(Rules.CONDITIONS.CLASS_TRAINING_DUE(c, { level = 12, lastClassTrainLevel = 10 }), true)
  eq(Rules.CONDITIONS.CLASS_TRAINING_DUE(c, { level = 12, lastClassTrainLevel = 12 }), false)
end)

test("profession near cap, but not at the final cap", function()
  local check = Rules.CONDITIONS.PROFESSION_NEAR_CAP
  local f = { professions = { { name = "Mining", skill = 148, max = 150 }, { name = "Herbalism", skill = 300, max = 300 } } }
  eq(check({ within = 5 }, f), true, "mining 148/150")
  eq(check({ profession = "Herbalism" }, f), false, "herbalism at final cap")
  eq(check({ within = 1 }, f), false, "not within 1")
end)

test("item count below", function()
  local check = Rules.CONDITIONS.ITEM_COUNT_BELOW
  eq(check({ itemID = 4306, value = 20 }, { itemCounts = { [4306] = 5 } }), true)
  eq(check({ itemID = 4306, value = 20 }, { itemCounts = { [4306] = 20 } }), false)
  eq(check({ itemID = 4306, value = 20 }, {}), true, "none known")
end)

test("repeat policies", function()
  local state, now = {}, 1000
  local function due(r) return #Rules.Due({ r }, { event = "LOGIN" }, state, now) end
  local every = rule({ id = "e", trigger = { type = "LOGIN" } })
  local session = rule({ id = "s", trigger = { type = "LOGIN" }, ["repeat"] = { mode = "session" } })
  local cool = rule({ id = "c", trigger = { type = "LOGIN" }, ["repeat"] = { mode = "cooldown", seconds = 60 } })
  local done = rule({ id = "d", trigger = { type = "LOGIN" }, ["repeat"] = { mode = "untilDone" } })
  for _, r in ipairs({ every, session, cool, done }) do Rules.MarkFired(state, r, now) end
  eq(due(every), 1, "every")
  eq(due(session), 0, "session, same session")
  eq(due(cool), 0, "cooldown, too soon")
  now = 1060
  eq(due(cool), 1, "cooldown, later")
  eq(due(done), 1, "untilDone, not yet done")
  Rules.MarkDone(state, done)
  eq(due(done), 0, "untilDone, done")
  Rules.NewSession(state)
  eq(due(session), 1, "session, new session")
end)

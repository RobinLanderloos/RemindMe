local ns, test, eq = ...
local Rules = ns.Rules

local function R(t) t.id = t.id or "r"; return t end
local function place(zone, prevZone, subzone, prevSubzone, extra)
  local f = { event = "PLACE", zone = zone, prevZone = prevZone, subzone = subzone, prevSubzone = prevSubzone }
  for k, v in pairs(extra or {}) do f[k] = v end
  return f
end

test("zone trigger fires on arriving from outside only", function()
  local r = R({ triggers = { { type = "ZONE", values = { "orgrimmar" } } } })
  eq(Rules.Matches(r, place("Orgrimmar", "Durotar")), true, "arrive")
  eq(Rules.Matches(r, place("Orgrimmar", nil)), true, "login inside")
  eq(Rules.Matches(r, place("Orgrimmar", "Orgrimmar", "Valley of Honor", "Valley of Strength")), false, "subzone walk")
  eq(Rules.Matches(r, place("Durotar", "Orgrimmar")), false, "other zone")
end)

test("a place trigger also names subzones: Ratchet is in The Barrens", function()
  local r = R({ triggers = { { type = "ZONE", values = { "Ratchet" } } } })
  eq(Rules.Matches(r, place("The Barrens", "The Barrens", "Ratchet", "The Crossroads")), true, "step into Ratchet")
  eq(Rules.Matches(r, place("The Barrens", "Durotar", "Ratchet", "Razor Hill")), true, "boat or flight into Ratchet")
  eq(Rules.Matches(r, place("The Barrens", "The Barrens", "Ratchet", "Ratchet")), false, "already there")
  eq(Rules.Matches(r, place("The Barrens", "The Barrens", "The Crossroads", "Ratchet")), false, "leaving")
  -- a subzone named like its zone doesn't fire a second time inside the zone
  r = R({ triggers = { { type = "ZONE", values = { "Orgrimmar" } } } })
  eq(Rules.Matches(r, place("Orgrimmar", "Orgrimmar", "Orgrimmar", "Valley of Honor")), false, "subzone named like the zone")
end)

test("old subzone trigger still fires on stepping into the subzone", function()
  local r = R({ triggers = { { type = "SUBZONE", values = { "Valley of Honor" } } } })
  eq(Rules.Matches(r, place("Orgrimmar", "Orgrimmar", "Valley of Honor", "Valley of Strength")), true)
  eq(Rules.Matches(r, place("Orgrimmar", "Orgrimmar", "Valley of Honor", "Valley of Honor")), false, "same")
end)

test("trainer city trigger uses the facts' city list", function()
  local r = R({ triggers = { { type = "TRAINER_CITY" } } })
  eq(Rules.Matches(r, place("Orgrimmar", "Durotar", nil, nil, { trainerCities = { "Orgrimmar" } })), true)
  eq(Rules.Matches(r, place("Undercity", "Tirisfal Glades", nil, nil, { trainerCities = { "Orgrimmar" } })), false)
  eq(Rules.Matches(r, place("Orgrimmar", "Durotar")), false, "no list")
end)

test("profession trainer city trigger: named profession, or any", function()
  local cities = { mining = { "Orgrimmar" }, tailoring = { "Undercity" } }
  local r = R({ triggers = { { type = "PROFESSION_TRAINER_CITY", profession = "Mining" } } })
  eq(Rules.Matches(r, place("Orgrimmar", "Durotar", nil, nil, { professionTrainerCities = cities })), true, "mining city")
  eq(Rules.Matches(r, place("Undercity", "Tirisfal Glades", nil, nil, { professionTrainerCities = cities })), false, "tailoring city")
  eq(Rules.Matches(r, place("Orgrimmar", "Orgrimmar", nil, nil, { professionTrainerCities = cities })), false, "already there")
  eq(Rules.Matches(r, place("Orgrimmar", "Durotar")), false, "nothing learned")
  r = R({ triggers = { { type = "PROFESSION_TRAINER_CITY" } } })
  eq(Rules.Matches(r, place("Undercity", "Tirisfal Glades", nil, nil, { professionTrainerCities = cities })), true, "any")
end)

test("trainer trigger: any, class, profession, named profession", function()
  local f = { event = "TRAINER", trainerKind = "PROFESSION", trainerProfession = "Mining" }
  local function m(t) return Rules.Matches(R({ triggers = { t } }), f) end
  eq(m({ type = "TRAINER" }), true, "any")
  eq(m({ type = "TRAINER", trainer = "CLASS" }), false, "class")
  eq(m({ type = "TRAINER", trainer = "PROFESSION" }), true, "profession")
  eq(m({ type = "TRAINER", trainer = "PROFESSION", profession = "mining" }), true, "mining")
  eq(m({ type = "TRAINER", trainer = "PROFESSION", profession = "Tailoring" }), false, "tailoring")
end)

test("npc, window, level up and login triggers", function()
  eq(Rules.Matches(R({ triggers = { { type = "NPC", values = { "Krazek" } } } }), { event = "NPC", npc = "krazek" }), true)
  eq(Rules.Matches(R({ triggers = { { type = "WINDOW", window = "AUCTION" } } }), { event = "WINDOW", window = "BANK" }), false)
  eq(Rules.Matches(R({ triggers = { { type = "LEVEL_UP" } } }), { event = "LEVEL_UP" }), true)
  eq(Rules.Matches(R({ triggers = { { type = "LOGIN" } } }), { event = "LOGIN" }), true)
end)

test("any trigger fires; all conditions must hold", function()
  local r = R({
    triggers = { { type = "WINDOW", window = "BANK" }, { type = "WINDOW", window = "MAIL" } },
    conditions = { { type = "LEVEL_AT_LEAST", value = 10 }, { type = "NOT_IN_INSTANCE" } },
  })
  eq(Rules.Matches(r, { event = "WINDOW", window = "MAIL", level = 10 }), true, "mail")
  eq(Rules.Matches(r, { event = "WINDOW", window = "BANK", level = 10 }), true, "bank")
  eq(Rules.Matches(r, { event = "WINDOW", window = "MAIL", level = 9 }), false, "level")
  eq(Rules.Matches(r, { event = "WINDOW", window = "MAIL", level = 10, inInstance = true }), false, "instance")
end)

test("disabled reminders and unknown types never match", function()
  eq(Rules.Matches(R({ enabled = false, triggers = { { type = "LOGIN" } } }), { event = "LOGIN" }), false)
  eq(Rules.Matches(R({ triggers = { { type = "NOPE" } } }), { event = "LOGIN" }), false)
  eq(Rules.Matches(R({ triggers = { { type = "LOGIN" } }, conditions = { { type = "NOPE" } } }), { event = "LOGIN" }), false)
end)

test("class training due and profession near cap", function()
  local C = Rules.CONDITIONS
  eq(C.CLASS_TRAINING_DUE({}, { level = 12, lastClassTrainLevel = 10 }), true)
  eq(C.CLASS_TRAINING_DUE({}, { level = 12, lastClassTrainLevel = 12 }), false)
  local f = { professions = { { name = "Mining", skill = 148, max = 150 }, { name = "Herbalism", skill = 300, max = 300 } } }
  eq(C.PROFESSION_NEAR_CAP({ within = 5 }, f), true, "mining")
  eq(C.PROFESSION_NEAR_CAP({ profession = "Herbalism" }, f), false, "final cap")
  eq(C.PROFESSION_NEAR_CAP({ within = 1 }, f), false, "within 1")
end)

test("item count below", function()
  local check = Rules.CONDITIONS.ITEM_COUNT_BELOW
  eq(check({ itemID = 4306, value = 20 }, { itemCounts = { [4306] = 5 } }), true)
  eq(check({ itemID = 4306, value = 20 }, { itemCounts = { [4306] = 20 } }), false)
  eq(check({ value = 20 }, {}), false, "no item")
end)

test("repeat modes, Done and Not now", function()
  local state, now = {}, 1000
  local f = { event = "LOGIN" }
  local function due(r) return #Rules.Due({ r }, f, state, now) end
  local every = R({ id = "e", triggers = { { type = "LOGIN" } } })
  local session = R({ id = "s", triggers = { { type = "LOGIN" } }, ["repeat"] = { mode = "session" } })
  local cool = R({ id = "c", triggers = { { type = "LOGIN" } }, ["repeat"] = { mode = "cooldown", minutes = 1 } })
  local todo = R({ id = "d", triggers = { { type = "LOGIN" } }, ["repeat"] = { mode = "untilDone" } })
  for _, r in ipairs({ every, session, cool, todo }) do Rules.MarkFired(state, r, now) end
  eq(due(every), 1, "every")
  eq(due(session), 0, "session")
  eq(due(cool), 0, "cooldown soon")
  now = 1060
  eq(due(cool), 1, "cooldown later")
  Rules.Done(state, every)
  eq(due(every), 1, "Done on every only closes the row")
  Rules.Done(state, todo)
  eq(due(todo), 0, "untilDone done")
  Rules.NotNow(state, every)
  eq(due(every), 0, "not now")
  Rules.NewSession(state)
  eq(due(every), 1, "not now ends with the session")
  eq(due(session), 1, "session again")
  eq(due(todo), 0, "done survives sessions")
  Rules.Reset(state, todo)
  eq(due(todo), 1, "reset")
end)

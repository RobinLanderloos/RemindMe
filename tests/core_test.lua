-- Store, Templates, TrainerCities and Describe.
local ns, test, eq = ...
local Store, Templates, TrainerCities, Describe, Rules = ns.Store, ns.Templates, ns.TrainerCities, ns.Describe, ns.Rules

test("store: normalize drops the scaffold's shared list; characters start empty", function()
  local db = Store.Normalize({ rules = { {} } })
  eq(db.rules, nil, "rules")
  eq(db.settings.sound, true, "sound default")
  local char = Store.Character(db, Store.Key("Robin", "Realm"))
  eq(#char.reminders, 0, "empty")
  eq(db.characters["Robin-Realm"], char, "stored")
end)

test("store: add, find, remove", function()
  local db = Store.Normalize({})
  local char = Store.Character(db, "A-R")
  local r = Store.Add(char, { text = "x", ["repeat"] = { mode = "bogus" } })
  eq(r.id, "r1", "id")
  eq(r["repeat"].mode, "every", "repeat normalized")
  eq(r.enabled, true, "enabled")
  local r2 = Store.Add(char, { text = "y" })
  eq(r2.id, "r2", "next id")
  char.state.r1 = { done = true }
  Store.Remove(char, "r1")
  eq(Store.Find(char, "r1"), nil, "removed")
  eq(char.state.r1, nil, "state removed")
  eq(#char.reminders, 1, "one left")
end)

test("store: copy gives new ids, fresh state and no shared tables", function()
  local db = Store.Normalize({})
  local a, b = Store.Character(db, "A-R"), Store.Character(db, "B-R")
  local r = Store.Add(a, { text = "x", triggers = { { type = "ZONE", values = { "Orgrimmar" } } } })
  Store.Add(a, { text = "y" })
  Store.Add(b, { text = "b's own" })
  a.state[r.id] = { done = true }
  local copied = Store.Copy(a, b, { r.id })
  eq(#copied, 1, "one copied")
  eq(copied[1].id, "r2", "new id in b")
  eq(b.state[copied[1].id], nil, "fresh state")
  copied[1].triggers[1].values[1] = "Changed"
  eq(r.triggers[1].values[1], "Orgrimmar", "no shared tables")
  eq(#Store.Copy(a, b), 2, "copy all")
  local others = Store.Others(db, "B-R")
  eq(#others, 1, "others"); eq(others[1], "A-R", "other key")
end)

test("store: known zones", function()
  local db = Store.Normalize({})
  Store.Remember(db, "Orgrimmar"); Store.Remember(db, "Booty Bay"); Store.Remember(db, "")
  local all = Store.KnownZones(db)
  eq(#all, 2, "two"); eq(all[1], "Booty Bay", "sorted")
  eq(#Store.KnownZones(db, "org"), 1, "filtered")
end)

test("templates: class spells", function()
  local r = Templates.Make("CLASS_SPELLS")
  eq(r.triggers[1].type, "TRAINER_CITY"); eq(r.conditions[1].type, "CLASS_TRAINING_DUE")
  eq(r["repeat"].mode, "every")
end)

test("templates: profession fires in trainer city or at the profession trainer", function()
  local r = Templates.Make("PROFESSION", { profession = " Mining " })
  eq(#r.triggers, 2)
  eq(r.triggers[2].profession, "Mining", "trimmed")
  eq(r.conditions[1].profession, "Mining")
  local f = { event = "TRAINER", trainerKind = "PROFESSION", trainerProfession = "Mining",
    professions = { { name = "Mining", skill = 74, max = 75 } } }
  eq(Rules.Matches(r, f), true, "fires at the mining trainer when near cap")
  eq(Templates.Make("PROFESSION", {}).conditions[1].profession, nil, "any profession")
end)

test("templates: shopping needs an item and stops once carried", function()
  local r, err = Templates.Make("SHOPPING", {})
  eq(r, nil); eq(type(err), "string")
  r = Templates.Make("SHOPPING", { itemID = "4306", itemName = "Silk Cloth", amount = "20" })
  eq(r.text, "Buy Silk Cloth x20.")
  eq(r["repeat"].mode, "untilDone")
  local f = { event = "WINDOW", window = "AUCTION", itemCounts = { [4306] = 5 } }
  eq(Rules.Matches(r, f), true, "5 of 20")
  f.itemCounts[4306] = 20
  eq(Rules.Matches(r, f), false, "enough")
  eq(Describe.Progress(r, { [4306] = 5 }), "5/20 in bags")
end)

test("templates: zone and npc messages", function()
  local r = Templates.Make("ZONE_MESSAGE", { place = "Booty Bay, Ratchet", subzone = true, text = "" })
  eq(r.triggers[1].type, "SUBZONE"); eq(#r.triggers[1].values, 2)
  eq(r.text, "You're in Booty Bay.")
  eq(r["repeat"].mode, "session")
  eq(select(2, Templates.Make("ZONE_MESSAGE", { place = " " })) ~= nil, true, "needs a place")
  r = Templates.Make("NPC_MESSAGE", { npc = "Krazek", text = "Get the quest" })
  eq(r.triggers[1].type, "NPC"); eq(r.text, "Get the quest")
end)

test("trainer cities: table plus learned, no duplicates", function()
  local saved = TrainerCities.DATA
  TrainerCities.DATA = { WARRIOR = { Horde = { "Orgrimmar", "Thunder Bluff" } } }
  local list = TrainerCities.For("WARRIOR", "Horde", { ["orgrimmar"] = true, ["Undercity"] = true })
  eq(#list, 3, "union")
  eq(#TrainerCities.For("MAGE", "Horde", { Undercity = true }), 1, "learned only")
  eq(#TrainerCities.For("WARRIOR", "Alliance", nil), 0, "other faction")
  TrainerCities.DATA = saved
end)

test("describe: summary", function()
  local r = { triggers = { { type = "WINDOW", window = "BANK" }, { type = "WINDOW", window = "MAIL" } },
    conditions = { { type = "LEVEL_AT_LEAST", value = 10 } }, ["repeat"] = { mode = "cooldown", minutes = 5 } }
  eq(Describe.Summary(r), "When the bank opens or the mailbox opens. Only if level 10 or higher. At most every 5 min.")
  eq(Describe.Trigger({ type = "NOPE" }), "(unknown)")
end)

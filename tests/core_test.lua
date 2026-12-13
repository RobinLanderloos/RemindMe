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

test("store: places grouped by continent, zone and subzone", function()
  local db = Store.Normalize({ zones = { Ratchet = true, Durotar = true } })
  eq(db.zones, nil, "old flat list moved")
  eq(type(db.places[""].Ratchet), "table", "old names kept under the unknown continent")
  Store.Remember(db, nil, "Booty Bay", "")           -- continent unknown yet
  Store.Remember(db, "Kalimdor", "Orgrimmar", "Valley of Strength")
  Store.Remember(db, "Kalimdor", "Orgrimmar", "The Drag")
  Store.Remember(db, "Eastern Kingdoms", "Booty Bay", "Old Port Authority")
  Store.Remember(db, nil, "Orgrimmar", "Valley of Honor") -- stays under Kalimdor
  Store.Remember(db, "Kalimdor", "", "x")
  eq(db.places[""]["Booty Bay"], nil, "Booty Bay moved to its continent")
  eq(db.places.Kalimdor.Orgrimmar["Valley of Honor"], true, "kept under its continent")
  eq(db.places["Eastern Kingdoms"]["Booty Bay"]["Old Port Authority"], true)
  Store.Remember(db, "Kalimdor", "Durotar")                -- the map sorts an old zone name
  Store.Remember(db, "Kalimdor", "The Barrens", "Ratchet") -- a visit sorts an old subzone name
  eq(db.places[""], nil, "nothing left unsorted")
  eq(db.places.Kalimdor["The Barrens"].Ratchet, true)
  Store.Remember(db, nil, "Deadmines")
  eq(type(db.places[""].Deadmines), "table", "unknown continent")
end)

local function labels(rows)
  local out = {}
  for _, r in ipairs(rows) do
    out[#out + 1] = string.rep(" ", r.depth) .. (r.key and (r.open and "-" or "+") or "") .. r.name .. (r.pick and "*" or "")
  end
  return table.concat(out, "|")
end

test("store: place rows, folded and searched; zones and subzones both picked", function()
  local db = Store.Normalize({})
  Store.Remember(db, "Kalimdor", "Orgrimmar", "Valley of Strength")
  Store.Remember(db, "Kalimdor", "The Barrens", "Ratchet")
  Store.Remember(db, "Kalimdor", "Durotar")
  Store.Remember(db, "Eastern Kingdoms", "Stranglethorn Vale", "Booty Bay")
  Store.Remember(db, nil, "Deadmines")
  eq(labels(Store.PlaceRows(db, {})), "+Eastern Kingdoms|+Kalimdor|+", "all folded, unknown last")
  local rows = Store.PlaceRows(db, { open = { ["c:Kalimdor"] = true, ["z:Kalimdor:The Barrens"] = true } })
  eq(labels(rows), "+Eastern Kingdoms|-Kalimdor| Durotar*| +Orgrimmar*| -The Barrens*|  Ratchet*|+")
  eq(rows[3].key, nil, "no subzones, no fold")
  eq(rows[5].key, "z:Kalimdor:The Barrens"); eq(rows[6].pick, "Ratchet")
  -- search unfolds what matches; a subzone hit shows its zone around it
  eq(labels(Store.PlaceRows(db, { filter = "ratch" })), "-Kalimdor| -The Barrens*|  Ratchet*", "subzone search")
  eq(labels(Store.PlaceRows(db, { filter = "orgr" })), "-Kalimdor| -Orgrimmar*|  Valley of Strength*", "zone search")
  eq(labels(Store.PlaceRows(db, { filter = "eastern" })), "-Eastern Kingdoms| -Stranglethorn Vale*|  Booty Bay*", "continent")
  eq(labels(Store.PlaceRows(db, { filter = "dead" })), "-| Deadmines*", "unknown continent")
  eq(#Store.PlaceRows(db, { filter = "nothing" }), 0, "no match")
end)

test("templates: one per trigger, message and session repeat", function()
  local r = Templates.Make("ZONE", { place = "Booty Bay, Ratchet", text = "" })
  eq(r.triggers[1].type, "ZONE"); eq(#r.triggers[1].values, 2)
  eq(r.text, "You're in Booty Bay.", "default text")
  eq(#r.conditions, 0, "no conditions")
  eq(r["repeat"].mode, "session")
  eq(select(2, Templates.Make("ZONE", { place = " " })) ~= nil, true, "needs a place")
  r = Templates.Make("NPC", { npc = "Krazek", text = " Get the quest " })
  eq(r.triggers[1].type, "NPC"); eq(r.text, "Get the quest", "trimmed text")
  eq(select(2, Templates.Make("NPC", {})) ~= nil, true, "needs an npc")
end)

test("templates: trainer, window, trainer city, level up, login", function()
  local r = Templates.Make("TRAINER", { trainer = "PROFESSION", profession = " Mining " })
  eq(r.triggers[1].trainer, "PROFESSION"); eq(r.triggers[1].profession, "Mining")
  eq(Templates.Make("TRAINER", { trainer = "CLASS", profession = "Mining" }).triggers[1].profession, nil, "class ignores profession")
  r = Templates.Make("WINDOW", { window = "BANK" })
  eq(r.triggers[1].window, "BANK"); eq(r.text, "The bank is open.")
  eq(Templates.Make("WINDOW", {}).triggers[1].window, "AUCTION", "default window")
  eq(Templates.Make("TRAINER_CITY").triggers[1].type, "TRAINER_CITY")
  eq(Templates.Make("LEVEL_UP")["repeat"].mode, "every", "level up every time")
  eq(Templates.Make("LOGIN").triggers[1].type, "LOGIN")
  eq(Templates.Make("NOPE"), nil, "unknown")
  for _, t in ipairs(Templates.LIST) do
    eq(type(ns.L["TPL_" .. t.key]), "string", "label for " .. t.key)
  end
end)

test("templates: a shopping list is a window template plus a condition", function()
  local r = Templates.Make("WINDOW", { window = "AUCTION", text = "Buy Silk Cloth x20" })
  r.conditions[1] = { type = "ITEM_COUNT_BELOW", itemID = 4306, value = 20 }
  local f = { event = "WINDOW", window = "AUCTION", itemCounts = { [4306] = 5 } }
  eq(Rules.Matches(r, f), true, "5 of 20")
  f.itemCounts[4306] = 20
  eq(Rules.Matches(r, f), false, "enough")
  eq(Describe.Progress(r, { [4306] = 5 }), "5/20 in bags")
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

test("templates: profession trainer city needs a profession", function()
  local r = Templates.Make("PROFESSION_TRAINER_CITY", { profession = " Mining " })
  eq(r.triggers[1].type, "PROFESSION_TRAINER_CITY"); eq(r.triggers[1].profession, "Mining")
  eq(r.text, "Your Mining trainer is in this city.")
  eq(select(2, Templates.Make("PROFESSION_TRAINER_CITY", { profession = " " })) ~= nil, true, "needs a profession")
  eq(Describe.Trigger(r.triggers[1]), "entering a city with a Mining trainer")
  eq(Describe.Trigger({ type = "PROFESSION_TRAINER_CITY" }), "entering a city with a profession trainer")
end)

test("profession trainer cities: learned per faction, by profession", function()
  local db = Store.Normalize({})
  Store.LearnProfessionTrainer(db, "Horde", "Mining", "Orgrimmar")
  Store.LearnProfessionTrainer(db, "Horde", "mining", "Undercity")
  Store.LearnProfessionTrainer(db, "Horde", "Tailoring", "Undercity")
  Store.LearnProfessionTrainer(db, "Alliance", "Mining", "Ironforge")
  Store.LearnProfessionTrainer(db, "Horde", nil, "Orgrimmar")
  Store.LearnProfessionTrainer(db, "Horde", "Mining", "")
  local map = TrainerCities.ByProfession(db.professionTrainers.Horde)
  eq(table.concat(map.mining, ","), "Orgrimmar,Undercity", "one profession, case folded")
  eq(table.concat(map.tailoring, ","), "Undercity")
  eq(map.ironforge, nil)
  eq(next(TrainerCities.ByProfession(nil)), nil, "nothing learned")
  eq(table.concat(TrainerCities.Professions(db.professionTrainers.Horde), ","), "Mining,Tailoring", "names as first seen")
  eq(Store.Normalize({ professionTrainers = 5 }).professionTrainers ~= nil, true, "normalized")
end)

test("professions: a list to pick from, never typed", function()
  local P = ns.Professions
  local list = P.List({ "Mining", "Jewelcrafting" }, { "jewelcrafting", "Archaeology" }, "Fishing")
  local function has(name) for _, v in ipairs(list) do if v == name then return true end end return false end
  eq(has("Alchemy") and has("First Aid") and has("Fishing"), true, "the standard list")
  eq(has("Jewelcrafting") and has("Archaeology"), true, "the game's names added")
  local n = 0
  for _, v in ipairs(list) do if v:lower() == "jewelcrafting" or v:lower() == "mining" then n = n + 1 end end
  eq(n, 2, "no duplicates, any case")
  for i = 2, #list do eq(list[i - 1] < list[i], true, "sorted") end
  eq(has("Herb Lore"), false)
  eq(#P.List(nil, nil, "Herb Lore") == #P.List() + 1, true, "an old typed value stays pickable")
  local items = P.Items(nil, nil, nil, "Any")
  eq(items[1].value, "", "any first"); eq(items[1].label, "Any")
  eq(P.Items()[1].value, "Alchemy", "no any when required")
end)

test("lists: search by label or detail, capped", function()
  local items = {
    { value = "Brumn Winterhoof", label = "Brumn Winterhoof", detail = "Mining Trainer - Thunder Bluff" },
    { value = "Makaru", label = "Makaru", detail = "Mining Trainer - Orgrimmar" },
    { value = "Thrall", label = "Thrall", detail = "Orgrimmar" },
  }
  local found, total = ns.Lists.Filter(items, " mining trainer ")
  eq(#found, 2, "detail"); eq(total, 2)
  eq(#ns.Lists.Filter(items, "THRALL"), 1, "label, any case")
  eq(#ns.Lists.Filter(items, ""), 3, "empty = all")
  found, total = ns.Lists.Filter(items, "", 2)
  eq(#found, 2, "capped"); eq(total, 3, "total before the cap")
end)

test("templates: place and npc lists come from pickers", function()
  local r = Templates.Make("ZONE", { place = { "Orgrimmar", "Ratchet" } })
  eq(table.concat(r.triggers[1].values, ","), "Orgrimmar,Ratchet")
  eq(r.text, "You're in Orgrimmar.")
  eq(select(2, Templates.Make("ZONE", { place = {} })) ~= nil, true, "needs a place")
  eq(Templates.Make("NPC", { npc = { "Makaru" } }).triggers[1].values[1], "Makaru")
end)

test("trainer cities: extra cities (Questie) join the table and the learned ones", function()
  local list = TrainerCities.For("WARRIOR", "Horde", { Orgrimmar = true }, { "orgrimmar", "Thunder Bluff" })
  eq(table.concat(list, ","), "Orgrimmar,Thunder Bluff")
  local m = TrainerCities.MergeProfessions({ Mining = { Orgrimmar = true } }, { mining = { Undercity = true }, Alchemy = { Undercity = true } })
  local map = TrainerCities.ByProfession(m)
  eq(table.concat(map.mining, ","), "Orgrimmar,Undercity"); eq(map.alchemy[1], "Undercity")
  eq(table.concat(TrainerCities.Professions(m), ","), "Alchemy,Mining", "one spelling per profession")
end)

test("npcs: talked-to NPCs are remembered account-wide with their zone", function()
  local db = Store.Normalize({})
  Store.LearnNpc(db, "Makaru", "Orgrimmar")
  Store.LearnNpc(db, "Makaru", "Durotar")
  Store.LearnNpc(db, "", "Durotar")
  eq(db.npcs.Makaru.zone, "Durotar", "latest zone")
  local n = 0
  for _ in pairs(db.npcs) do n = n + 1 end
  eq(n, 1)
  eq(ns.Professions.BySkill(186), "Mining"); eq(ns.Professions.BySkill(1), nil)
end)

test("describe: summary", function()
  local r = { triggers = { { type = "WINDOW", window = "BANK" }, { type = "WINDOW", window = "MAIL" } },
    conditions = { { type = "LEVEL_AT_LEAST", value = 10 } }, ["repeat"] = { mode = "cooldown", minutes = 5 } }
  eq(Describe.Summary(r), "When the bank opens or the mailbox opens. Only if level 10 or higher. At most every 5 min.")
  eq(Describe.Trigger({ type = "NOPE" }), "(unknown)")
end)

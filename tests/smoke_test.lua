-- Load check: runs every file the .toc lists, in order, against a small
-- stand-in for the game. Catches missing files, syntax errors and nil calls
-- before logging in; it does not prove the real client behaves the same.
--   luajit tests/smoke_test.lua
local ADDON = "RemindMe"

local files = {}
for line in io.lines(ADDON .. ".toc") do
  line = line:gsub("%s+$", "")
  if line ~= "" and not line:match("^#") then files[#files + 1] = (line:gsub("\\", "/")) end
end

-- Widgets: remember scripts, events, text, attributes, size, anchor and
-- shown state; Create* calls give child widgets. Like real frames, unknown
-- methods (capitalised) do nothing and unset fields are nil.
local widgets = {}
local function newWidget(parent)
  local w = { shown = true, scripts = {}, events = {}, parentWidget = parent }
  widgets[#widgets + 1] = w
  return setmetatable(w, { __index = function(self, key)
    if key == "Text" or key == "TitleText" then
      local child = newWidget(self); rawset(self, key, child); return child
    end
    if key == "SetScript" then return function(s, name, fn) s.scripts[name] = fn end end
    if key == "RegisterEvent" or key == "RegisterUnitEvent" then return function(s, name) s.events[name] = true end end
    if key == "UnregisterEvent" then return function(s, name) s.events[name] = nil end end
    if key == "SetText" then return function(s, text) rawset(s, "text", text) end end
    if key == "GetText" then return function(s) return rawget(s, "text") end end
    if key == "SetAttribute" then
      return function(s, name, v) rawset(s, "attrs", rawget(s, "attrs") or {}); s.attrs[name] = v end
    end
    if key == "IsShown" then return function(s) return s.shown end end
    if key == "Show" then return function(s) s.shown = true; if s.scripts.OnShow then s.scripts.OnShow(s) end end end
    if key == "Hide" then return function(s) s.shown = false end end
    if key == "SetShown" then return function(s, v) if v then s:Show() else s:Hide() end end end
    if key == "SetSize" then return function(s, w2, h) rawset(s, "width", w2); rawset(s, "height", h) end end
    if key == "GetWidth" then return function(s) return rawget(s, "width") or 0 end end
    if key == "GetHeight" then return function(s) return rawget(s, "height") or 0 end end
    if key == "SetPoint" then
      return function(s, ...) if not rawget(s, "point") then rawset(s, "point", { ... }) end end
    end
    if key == "ClearAllPoints" then return function(s) rawset(s, "point", nil) end end
    if type(key) == "string" and key:match("^Create") then
      return function(s, name) local c = newWidget(s); if type(name) == "string" then rawset(c, "name", name) end; return c end
    end
    if type(key) == "string" and key:match("^%u") then return function() end end
    return nil
  end })
end

local function fire(event, ...)
  for _, w in ipairs(widgets) do
    if w.events[event] and w.scripts.OnEvent then w.scripts.OnEvent(w, event, ...) end
  end
end

-- Shown only when it and every parent are shown, as in the game.
local function visible(w)
  while w do
    if not rawget(w, "shown") then return false end
    w = rawget(w, "parentWidget")
  end
  return true
end

local function shownTexts()
  local texts = {}
  for _, w in ipairs(widgets) do
    local text = rawget(w, "text")
    if visible(w) and type(text) == "string" then texts[#texts + 1] = text end
  end
  return table.concat(texts, "\n")
end

local function find(predicate)
  for _, w in ipairs(widgets) do if predicate(w) then return w end end
end

-- Timers wait until the test runs them, as the game would on later frames.
local timers = {}
local function runTimers()
  local guard = 0
  while #timers > 0 and guard < 100000 do
    table.remove(timers, 1)()
    guard = guard + 1
  end
end

-- The game globals the addon touches.
local G = { zone = "Durotar", subzone = "Razor Hill", level = 12, combat = false, npc = nil, target = nil,
  tradeskill = false, items = {}, sounds = 0, flashes = {}, cursor = { 0, 0 } }
_G.CreateFrame = function(_, name, parent)
  local w = newWidget(parent)
  rawset(w, "name", name)
  if name then _G[name] = w end
  return w
end
_G.UIParent = newWidget()
_G.Minimap = newWidget(); Minimap:SetSize(140, 140)
_G.GameTooltip = newWidget()
_G.UISpecialFrames = {}
_G.tinsert = table.insert
_G.C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
_G.InCombatLockdown = function() return G.combat end
_G.UnitAffectingCombat = function() return G.combat end
_G.SlashCmdList = {}
_G.GetBuildInfo = function() return "1.60.1", "70938", "Nov 1 2026", 16001 end
_G.time = function() return 1763100000 end
_G.GetTime = function() return 100 end
_G.GetZoneText = function() return G.zone end
_G.GetSubZoneText = function() return G.subzone end
_G.IsInInstance = function() return false end
local MAPS = {
  [947] = { mapID = 947, name = "Azeroth", mapType = 1, parentMapID = 0 },
  [1414] = { mapID = 1414, name = "Kalimdor", mapType = 2, parentMapID = 947 },
  [1415] = { mapID = 1415, name = "Eastern Kingdoms", mapType = 2, parentMapID = 947 },
  [1411] = { mapID = 1411, name = "Durotar", mapType = 3, parentMapID = 1414 },
  [1454] = { mapID = 1454, name = "Orgrimmar", mapType = 3, parentMapID = 1414 },
  [1434] = { mapID = 1434, name = "Stranglethorn Vale", mapType = 3, parentMapID = 1415 },
}
_G.C_Map = {
  GetBestMapForUnit = function() return 1454 end,
  GetMapInfo = function(id) return MAPS[id] end,
  GetMapChildrenInfo = function(id, mapType)
    local list = {}
    for _, m in pairs(MAPS) do
      if m.mapType == mapType and (m.parentMapID == id or MAPS[m.parentMapID] and MAPS[m.parentMapID].parentMapID == id) then
        list[#list + 1] = m
      end
    end
    return list
  end,
}
_G.UnitClass = function() return "Warrior", "WARRIOR" end
_G.UnitLevel = function() return G.level end
_G.UnitName = function(unit)
  if unit == "npc" then return G.npc end
  if unit == "target" then return G.target end
  return "Tester"
end
_G.UnitFullName = function() return "Tester", "Realm" end
_G.UnitFactionGroup = function() return "Horde" end
_G.GetProfessions = function() return 1, nil end
_G.GetProfessionInfo = function() return "Mining", nil, 148, 150 end
_G.IsTradeskillTrainer = function() return G.tradeskill end
_G.GetNumTrainerServices = function() return 1 end
_G.GetTrainerServiceSkillLine = function() return "Mining" end
_G.C_Item = { GetItemCount = function(id) return G.items[id] or 0 end, GetItemNameByID = function() return "Silk Cloth" end }
_G.GetCursorPosition = function() return G.cursor[1], G.cursor[2] end
_G.hooksecurefunc = function() end
_G.PlaySound = function() G.sounds = G.sounds + 1 end
_G.SOUNDKIT = { RAID_WARNING = 8959 }
_G.RaidWarningFrame = newWidget()
_G.RaidNotice_AddMessage = function(_, text) G.flashes[#G.flashes + 1] = text end
_G.ChatTypeInfo = { RAID_WARNING = { r = 1, g = 0.5, b = 0 } }
_G.RemindMeDB = { rules = { { id = "old" } } } -- the scaffold's shape, to be migrated

-- Load the addon like the client does.
local ns = {}
for _, file in ipairs(files) do
  local chunk, err = loadfile(file)
  if not chunk then error("the .toc lists a file that does not load: " .. tostring(err)) end
  chunk(ADDON, ns)
end

local failed = 0
local function check(name, condition, detail)
  if not condition then
    failed = failed + 1
    print("FAIL  " .. name .. (detail and ("\n      " .. tostring(detail)) or ""))
  end
end

-- Capture chat output.
local said = {}
local realPrint = print
local function capture(fn, ...)
  said = {}
  _G.print = function(text) said[#said + 1] = tostring(text) end
  local ok, err = pcall(fn, ...)
  _G.print = realPrint
  if not ok then failed = failed + 1; realPrint("ERROR  " .. tostring(err)) end
  return table.concat(said, "\n")
end
local function slash(msg) return capture(SlashCmdList.REMINDME, msg) end
local function event(name, ...) return capture(fire, name, ...) end
local function click(w, mouse)
  if not (w and w.scripts.OnClick) then failed = failed + 1; realPrint("ERROR  no OnClick: " .. debug.traceback()); return "" end
  return capture(w.scripts.OnClick, w, mouse or "LeftButton")
end
local function typeInto(w, text) w:SetText(text); return capture(w.scripts.OnTextChanged, w, true) end
local function hasText(text) return function(w) return rawget(w, "text") == text end end
-- Choose `label` from a select button's pick list.
local function choose(w, label)
  click(w)
  for _, row in ipairs(_G.RemindMePicker and _G.RemindMePicker.rows or {}) do
    if row:IsShown() and row.text:GetText() == label then return click(row) end
  end
  failed = failed + 1; realPrint("ERROR  no pick row " .. tostring(label) .. ": " .. debug.traceback())
end

-- Load and log in
G.level = 10
event("ADDON_LOADED", ADDON)
event("PLAYER_LOGIN")
local out = event("PLAYER_ENTERING_WORLD", true, false)
check("old shared list dropped", RemindMeDB.rules == nil)
local char = RemindMeDB.characters["Tester-Realm"]
check("character entry made, empty (no starter reminders)", char and #char.reminders == 0)
check("nothing said on an empty login", out == "", out)
check("minimap button built", _G.RemindMeMinimapButton ~= nil)
G.level = 12

-- Manager opens; "city with my class trainer" template + a condition in the editor
slash("")
local manager = ns.Manager.Frame()
check("/remindme opens the manager", manager and manager:IsShown())
click(manager.newBtn)
check("template list shown", ns.Manager.Mode() == "templates")
click(find(hasText(ns.L.TPL_TRAINER_CITY)))
check("form shown", ns.Manager.Mode() == "form")
local form = ns.Manager.Form()
form.fields.text.input:SetText("Train spells")
click(form.create)
local spells = char.reminders[1]
check("reminder created from the template", spells and spells.triggers[1].type == "TRAINER_CITY" and spells.text == "Train spells")
check("editor shows it", ns.Manager.Mode() == "editor" and ns.Editor.Top().text:GetText() == "Train spells")
click(ns.Editor.Top().addCondition)
choose(ns.Editor.ConditionRow(1).type, ns.L.CT_CLASS_TRAINING_DUE)
check("class spells due condition added", spells.conditions[1] and spells.conditions[1].type == "CLASS_TRAINING_DUE",
  spells.conditions[1] and spells.conditions[1].type)

-- No trainer city known yet: quiet. Opening the class trainer teaches it.
G.zone, G.subzone = "Orgrimmar", "Valley of Honor"
out = event("ZONE_CHANGED_NEW_AREA")
check("no trainer city known yet: quiet", out == "", out)
G.npc = "Sorek"
event("TRAINER_SHOW")
check("class trainer learned", char.trainerZones.Orgrimmar == true and char.lastClassTrainLevel == 12, tostring(char.lastClassTrainLevel))

-- Profession trainer city: the template needs a profession; opening a
-- profession trainer teaches its city, account-wide for the faction.
click(manager.newBtn)
click(find(hasText(ns.L.TPL_PROFESSION_TRAINER_CITY)))
check("profession field shown", form.fields.profession.input:IsShown() and not form.fields.place.input:IsShown())
local before = #char.reminders
click(form.create)
check("profession template needs a profession", #char.reminders == before and form.error:GetText() ~= "", form.error:GetText())
-- the profession comes from a pick list, not typed (ADR 0009)
local function pickRow(label)
  for _, row in ipairs(_G.RemindMePicker.rows) do
    if row:IsShown() and row.text:GetText() == label then return row end
  end
end
check("profession field is a pick button", form.fields.profession.input:GetText() == ns.L.E_CHOOSE, form.fields.profession.input:GetText())
click(form.fields.profession.input)
check("pick list shows professions", _G.RemindMePicker:IsShown() and pickRow("Alchemy") and pickRow("Mining") and not pickRow(ns.L.E_ANY_PROFESSION))
click(pickRow("Mining"))
check("picked", form.fields.profession.input.value == "Mining" and form.fields.profession.input:GetText() == "Mining")
click(form.create)
local mining = char.reminders[#char.reminders]
check("profession trainer city reminder created", mining.triggers[1].type == "PROFESSION_TRAINER_CITY"
  and mining.triggers[1].profession == "Mining" and mining.text == "Your Mining trainer is in this city.", mining.text)
G.tradeskill = true
event("TRAINER_SHOW")
G.tradeskill = nil
local learned = RemindMeDB.professionTrainers.Horde
check("profession trainer city learned", learned and learned.Mining and learned.Mining.Orgrimmar == true)
ns.Manager.Select(mining.id) -- redraw the editor row
click(ns.Editor.TriggerRow(1).choice)
check("editor offers any profession", pickRow(ns.L.E_ANY_PROFESSION) ~= nil)
click(pickRow(ns.L.E_ANY_PROFESSION))
check("any profession picked in the editor", mining.triggers[1].profession == nil)
click(ns.Editor.TriggerRow(1).choice)
click(pickRow("Mining"))
check("profession picked in the editor", mining.triggers[1].profession == "Mining")
check("editor row lists the learned city", (ns.Editor.TriggerRow(1).note:GetText() or ""):find("Orgrimmar", 1, true) ~= nil,
  ns.Editor.TriggerRow(1).note:GetText())
G.zone, G.subzone = "Durotar", "Razor Hill"
event("ZONE_CHANGED_NEW_AREA")
G.zone, G.subzone = "Orgrimmar", "Valley of Strength"
out = event("ZONE_CHANGED_NEW_AREA")
check("profession trainer reminder on entering Orgrimmar", out:find("Mining trainer", 1, true) ~= nil, out)
click(ns.Alert.Row(1).done)
ns.Store.Remove(char, mining.id) -- keep the rest of the run as it was
G.sounds = 0
ns.Manager.Select(spells.id)

-- Level up, leave and come back: fires once on arriving
G.level = 14
G.zone, G.subzone = "Durotar", "Razor Hill"
event("ZONE_CHANGED_NEW_AREA")
G.zone, G.subzone = "Orgrimmar", "Valley of Strength"
out = event("ZONE_CHANGED_NEW_AREA")
check("class spells reminder on entering Orgrimmar", out:find("Train spells", 1, true) ~= nil, out)
local alert = ns.Alert.Frame()
check("reminders window open with one row", alert and alert:IsShown() and #ns.Alert.Shown() == 1)
check("sound played", G.sounds == 1)
G.subzone = "Valley of Honor"
out = event("ZONE_CHANGED")
check("walking between subzones doesn't re-fire", out == "", out)

-- Not now closes the row and keeps it quiet this session
click(ns.Alert.Row(1).notNow)
check("row gone, window closed", #ns.Alert.Shown() == 0 and not alert:IsShown())
G.zone = "Durotar"; event("ZONE_CHANGED_NEW_AREA"); G.zone = "Orgrimmar"
out = event("ZONE_CHANGED_NEW_AREA")
check("Not now silences it for the session", out == "", out)

-- /reload inside the city doesn't fire; a fresh login does
ns.Main._Reset()
out = event("PLAYER_ENTERING_WORLD", false, true)
check("/reload fires nothing", out == "", out)
ns.Main._Reset()
out = event("PLAYER_ENTERING_WORLD", true, false)
check("login inside the city counts as entering", out:find("Train spells", 1, true) ~= nil, out)
click(ns.Alert.Row(1).done)

-- Shopping list: "window opens" template (AH) + an item condition in the editor
click(manager.newBtn)
click(find(hasText(ns.L.TPL_WINDOW)))
form.fields.text.input:SetText("Buy Silk Cloth x20.")
click(form.create)
local shop = char.reminders[2]
check("window reminder created", shop and shop.triggers[1].window == "AUCTION" and shop["repeat"].mode == "session")
click(ns.Editor.Top().addCondition)
choose(ns.Editor.ConditionRow(1).type, ns.L.CT_ITEM_COUNT_BELOW)
typeInto(ns.Editor.ConditionRow(1).input, "4306")
typeInto(ns.Editor.ConditionRow(1).input2, "20")
check("item condition set", shop.conditions[1].type == "ITEM_COUNT_BELOW" and shop.conditions[1].itemID == 4306 and shop.conditions[1].value == 20)
click(ns.Editor.Top()["repeat"])
check("repeat is a pick list", _G.RemindMePicker:IsShown() and _G.RemindMePicker.rows[4]:IsShown())
choose(ns.Editor.Top()["repeat"], ns.L.R_untilDone)
check("repeat until done", shop["repeat"].mode == "untilDone", shop["repeat"].mode)
G.items[4306] = 5
G.combat = true
out = event("AUCTION_HOUSE_SHOW")
check("held during combat", out == "" and #ns.Alert.Shown() == 0, out)
G.combat = false
out = event("PLAYER_REGEN_ENABLED")
check("shown after combat", out:find("Silk Cloth", 1, true) ~= nil and #ns.Alert.Shown() == 1, out)
check("row shows bag progress", ns.Alert.Row(1).note:GetText() == "5/20 in bags", ns.Alert.Row(1).note:GetText())
click(ns.Alert.Row(1).done)
out = event("AUCTION_HOUSE_SHOW")
check("Done stops an until-done reminder", out == "", out)

-- Advanced editor: add a trigger, change its type, fill it, add a condition
ns.Manager.Select(shop.id)
click(ns.Editor.Top().addTrigger)
check("trigger added", #shop.triggers == 2 and shop.triggers[2].type == "ZONE")
click(ns.Editor.TriggerRow(2).here)
check("Where I am fills the zone", shop.triggers[2].values and shop.triggers[2].values[1] == "Orgrimmar")
choose(ns.Editor.TriggerRow(2).type, ns.L.TT_TRAINER_CITY)
check("type picked", shop.triggers[2].type == "TRAINER_CITY", shop.triggers[2].type)
choose(ns.Editor.TriggerRow(2).type, ns.L.TT_TRAINER)
choose(ns.Editor.TriggerRow(2).sub, ns.L.TR_CLASS)
check("trainer kind set", shop.triggers[2].type == "TRAINER" and shop.triggers[2].trainer == "CLASS")
click(ns.Editor.Top().addCondition)
typeInto(ns.Editor.ConditionRow(2).input2, "20")
check("condition added and edited", shop.conditions[2] and shop.conditions[2].type == "LEVEL_AT_LEAST" and shop.conditions[2].value == 20)
local summary = ns.Manager.Row(2).summary:GetText() or ""
check("summary in the list", summary:find("class trainer opens", 1, true) ~= nil, summary)
click(ns.Editor.ConditionRow(2).remove)
check("condition removed", #shop.conditions == 1)
typeInto(ns.Editor.Top().text, "Buy cloth")
check("text saved", shop.text == "Buy cloth")
choose(ns.Editor.Top()["repeat"], ns.L.R_every)
check("repeat picked untilDone -> every", shop["repeat"].mode == "every", shop["repeat"].mode)

-- A template that needs a detail refuses without it
click(manager.newBtn)
click(find(hasText(ns.L.TPL_ZONE)))
local before = #char.reminders
click(form.create)
check("zone template needs a zone", #char.reminders == before and form.error:GetText() ~= "", form.error:GetText())

-- Known places: map zones by continent, a search box, pick into the field
check("map zones learned at login", RemindMeDB.places["Eastern Kingdoms"] and RemindMeDB.places["Eastern Kingdoms"]["Stranglethorn Vale"] ~= nil)
check("visited subzone under its zone", RemindMeDB.places.Kalimdor.Orgrimmar["Valley of Strength"] == true)
click(form.fields.place.extras[2])
local picker = ns.PlacePicker.Frame()
local function pickerRows()
  local list = {}
  for _, b in ipairs(picker.rows) do
    if b.shown then list[#list + 1] = (b.fold.shown and b.fold.text:GetText() or "") .. b.text:GetText() end
  end
  return table.concat(list, "|")
end
check("picker: my continent and zone unfolded",
  picker.shown and pickerRows() == "+Eastern Kingdoms|-Kalimdor|+Durotar|-Orgrimmar|Valley of Honor|Valley of Strength", pickerRows())
click(picker.rows[3].fold)
check("picker: zone unfolds", pickerRows():find("+Durotar|Razor Hill", 1, true) == nil and pickerRows():find("-Durotar|Razor Hill", 1, true) ~= nil, pickerRows())
click(picker.rows[1])
check("picker: continent unfolds", pickerRows():find("Stranglethorn Vale", 1, true) ~= nil, pickerRows())
typeInto(picker.search, "strang")
check("picker: search", pickerRows() == "-Eastern Kingdoms|Stranglethorn Vale", pickerRows())
click(picker.rows[2])
check("picker: pick fills the field", form.fields.place.input:GetText() == "Stranglethorn Vale" and not picker.shown,
  form.fields.place.input:GetText())
click(form.fields.place.extras[2])
typeInto(picker.search, "razor")
check("picker: subzone search shows its zone", pickerRows() == "-Kalimdor|-Durotar|Razor Hill", pickerRows())
click(picker.rows[3])
check("picker: a subzone is picked too", form.fields.place.input:GetText() == "Stranglethorn Vale, Razor Hill", form.fields.place.input:GetText())
-- picked names come out again with Remove..., never by typing (ADR 0009)
click(form.fields.place.extras[3])
click(pickRow("Stranglethorn Vale"))
check("remove one picked place", form.fields.place.input:GetText() == "Razor Hill", form.fields.place.input:GetText())
click(form.fields.place.extras[3])
click(pickRow("Razor Hill"))
check("none picked", #form.fields.place.input.names == 0 and form.fields.place.input:GetText() == ns.L.E_NONE_PICKED)
ns.Store.Remember(RemindMeDB, "Kalimdor", "The Barrens", "Ratchet")
click(form.fields.place.extras[2])
typeInto(picker.search, "ratchet")
click(picker.rows[3])
form.fields.text.input:SetText("Ratchet test")
click(form.create)
local ratchet = char.reminders[#char.reminders]
check("place template makes one zone/subzone trigger", ratchet.text == "Ratchet test" and ratchet.triggers[1].type == "ZONE")
local saveZone, saveSubzone = G.zone, G.subzone
G.zone, G.subzone = "The Barrens", "The Crossroads"
event("ZONE_CHANGED_NEW_AREA")
G.subzone = "Ratchet"
out = event("ZONE_CHANGED")
check("walking into Ratchet (a subzone) fires", out:find("Ratchet test", 1, true) ~= nil, out)
ns.Store.Remove(char, ratchet.id)
G.zone, G.subzone = saveZone, saveSubzone
event("ZONE_CHANGED_NEW_AREA")
ns.Manager.Refresh()
click(form.back)

-- NPCs are picked: the ones talked to are in the list with their zone
click(manager.newBtn)
click(find(hasText(ns.L.TPL_NPC)))
click(form.fields.npc.extras[2])
local sorek = pickRow("Sorek")
check("talked-to NPC in the pick list", sorek and sorek.detail:GetText() == "Orgrimmar - " .. ns.L.PICK_MET,
  sorek and sorek.detail:GetText())
click(sorek)
check("NPC picked into the form", form.fields.npc.input:GetText() == "Sorek")
click(form.fields.npc.extras[1]) -- My target with no target adds nothing
check("no target, nothing added", #form.fields.npc.input.names == 1)
click(form.back)

-- NPC reminder fires once per conversation (gossip, then vendor)
local npcR = ns.Manager.Create("NPC", { npc = "Krazek", text = "Get the quest" })
G.npc = "Krazek"
out = event("GOSSIP_SHOW")
check("talking to an NPC fires", out:find("Get the quest", 1, true) ~= nil, out)
out = event("MERCHANT_SHOW")
check("same conversation doesn't fire twice", out == "", out)

-- Toggle off and delete
ns.Manager.Select(npcR.id)
local rowN = ns.Manager.Row(3)
rowN.check:SetChecked(false); click(rowN.check)
check("tick switches it off", npcR.enabled == false)
click(ns.Editor.Top().delete)
check("delete removes it", #char.reminders == 2)

-- Copy from another character
RemindMeDB.characters["Alt-Realm"] = ns.Store.NormalizeCharacter({ reminders = { { text = "alt one", triggers = { { type = "LOGIN" } } } } })
capture(ns.Manager.CopyFrom, "Alt-Realm")
check("copied from alt", #char.reminders == 3 and char.reminders[3].text == "alt one")

-- Resize grip saves geometry
local grip = manager.grip
G.cursor = { 0, 0 }
capture(grip.scripts.OnMouseDown, grip)
G.cursor = { 100, -100 }
capture(grip.scripts.OnUpdate, grip)
capture(grip.scripts.OnMouseUp, grip)
local geo = RemindMeDB.windows.RemindMeManager
check("manager size saved", geo and geo.width == 780 and geo.height == 540, geo and (tostring(geo.width) .. "x" .. tostring(geo.height)))

-- Slash commands
out = slash("list")
check("/remindme list", out:find("Buy cloth", 1, true) ~= nil, out)
out = slash("add Sell greys")
check("/remindme add", #char.reminders == 4 and char.reminders[4].triggers[1].values[1] == "Orgrimmar", out)
slash("debug")
check("/remindme debug writes the report", type(RemindMeDB.report) == "table" and #RemindMeDB.report > 3)
out = slash("research")
check("/remindme research without Questie says so", out:find("Questie", 1, true) ~= nil, out)
slash("minimap")
check("/remindme minimap hides", RemindMeDB.settings.minimap.hide == true)

-- With Questie loaded: trainer cities and the NPC list cover what this
-- character hasn't seen. Only the fields RemindMe reads are stubbed.
local AREAS = { [1637] = "Orgrimmar", [1638] = "Thunder Bluff", [1537] = "Ironforge", [14] = "Durotar" }
_G.C_Map.GetAreaInfo = function(id) return AREAS[id] end
local NPCS = {
  [1] = { name = "Makaru", subName = "Mining Trainer", zoneID = 1637, friendlyToFaction = "H" },
  [2] = { name = "Brumn Winterhoof", subName = "Mining Trainer", zoneID = 1638, friendlyToFaction = "H" },
  [3] = { name = "Gelman Stonehand", subName = "Mining Trainer", zoneID = 1537, friendlyToFaction = "A" },
  [4] = { name = "Sorek", subName = "Warrior Trainer", zoneID = 1637, friendlyToFaction = "H" },
  [5] = { name = "Tarshaw Jaggedscar", subName = "Warrior Trainer", zoneID = 14, friendlyToFaction = "H" },
  [6] = { name = "Hogger", zoneID = 12 },
}
_G.NpcDB = {
  Get = function(id, key) return NPCS[id] and NPCS[id][key] end,
  GetAllIds = function() local ids = {} for id in pairs(NPCS) do ids[#ids + 1] = id end table.sort(ids) return ids end,
}
local townsfolk = { GetClassTrainers = function() return { WARRIOR = { 4, 5 } } end, professionTrainers = { [186] = { 1, 2, 3 } } }
_G.QuestieLoader = { ImportModule = function(_, name) if name == "Townsfolk" then return townsfolk end end }
check("Questie class trainer cities join the learned ones", table.concat(ns.Main.TrainerCities(), ", ") == "Durotar, Orgrimmar",
  table.concat(ns.Main.TrainerCities(), ", "))
local miningCities = ns.Main.ProfessionTrainers().Mining
check("Questie profession trainer cities, own faction only", miningCities and miningCities.Orgrimmar and miningCities["Thunder Bluff"] and not miningCities.Ironforge)
click(manager.newBtn)
click(find(hasText(ns.L.TPL_NPC)))
click(form.fields.npc.extras[2])
runTimers()
local makaru = pickRow("Makaru")
check("Questie NPCs in the pick list with title and zone", makaru and makaru.detail:GetText() == "<Mining Trainer> - Orgrimmar",
  makaru and makaru.detail:GetText())
check("other faction and hostile NPCs left out", not pickRow("Gelman Stonehand") and not pickRow("Hogger"))
typeInto(_G.RemindMePicker.search, "mining trainer")
check("search by title", pickRow("Makaru") and pickRow("Brumn Winterhoof") and not pickRow("Sorek"))
click(pickRow("Brumn Winterhoof"))
check("Questie NPC picked", form.fields.npc.input:GetText() == "Brumn Winterhoof")
click(form.fields.npc.extras[2])
local soreks = 0
for _, row in ipairs(_G.RemindMePicker.rows) do if row:IsShown() and row.text:GetText() == "Sorek" then soreks = soreks + 1 end end
check("a talked-to NPC Questie knows shows once, with its title", soreks == 1 and pickRow("Sorek").detail:GetText() == "<Warrior Trainer> - Orgrimmar")
_G.RemindMePicker:Hide()
click(form.back)

io.write(failed == 0 and "load check passed\n" or (failed .. " load checks failed\n"))
os.exit(failed == 0 and 0 or 1)

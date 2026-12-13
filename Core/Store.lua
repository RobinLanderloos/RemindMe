-- Saved data: one reminder list per character, kept in the account-wide
-- RemindMeDB so other characters' lists can be copied (ADR 0001). Pure Lua.
--   RemindMeDB = {
--     characters = { ["Name-Realm"] = { reminders = {}, state = {}, nextID = 1,
--       trainerZones = { [zone] = true }, lastClassTrainLevel, class, faction } },
--     settings = { sound = true, minimap = { angle, hide } },
--     professionTrainers = { [faction] = { [profession] = { [zone] = true } } }, -- learned,
--       account-wide: every character of a faction shares the same trainers
--     npcs = { [name] = { zone } }, -- NPCs talked to, for the NPC pick list
--     places = { [continent] = { [zone] = { [subzone] = true } } }, -- known places;
--       continent "" = not known (instances, or the map API failed)
--     windows = { [name] = { point, relPoint, x, y, width, height } },
--     report = { lines },
--   }
local addonName, ns = ...

local Store = {}
ns.Store = Store

local REPEAT_MODES = { every = true, session = true, cooldown = true, untilDone = true }

local function tableOr(v) return type(v) == "table" and v or {} end

function Store.Key(name, realm)
  return (name or "?") .. "-" .. (realm or "?")
end

function Store.Normalize(db)
  db = tableOr(db)
  db.rules = nil -- the scaffold's shared list (before ADR 0001)
  db.characters = tableOr(db.characters)
  db.settings = tableOr(db.settings)
  if db.settings.sound == nil then db.settings.sound = true end
  db.settings.minimap = tableOr(db.settings.minimap)
  db.places = tableOr(db.places)
  db.professionTrainers = tableOr(db.professionTrainers)
  db.npcs = tableOr(db.npcs)
  if type(db.zones) == "table" then -- the old flat list: unsorted until the map or a visit places them
    for name in pairs(db.zones) do
      if type(name) == "string" and name ~= "" then
        db.places[""] = db.places[""] or {}
        db.places[""][name] = db.places[""][name] or {}
      end
    end
  end
  db.zones = nil
  db.windows = tableOr(db.windows)
  for _, char in pairs(db.characters) do Store.NormalizeCharacter(char) end
  return db
end

function Store.NormalizeCharacter(char)
  char.reminders = tableOr(char.reminders)
  char.state = tableOr(char.state)
  char.trainerZones = tableOr(char.trainerZones)
  char.nextID = tonumber(char.nextID) or 1
  local kept = {}
  for _, r in ipairs(char.reminders) do
    if type(r) == "table" then kept[#kept + 1] = Store.NormalizeReminder(r) end
  end
  char.reminders = kept
  return char
end

function Store.NormalizeReminder(r)
  r.text = type(r.text) == "string" and r.text or ""
  if r.enabled == nil then r.enabled = true end
  r.triggers = tableOr(r.triggers)
  r.conditions = tableOr(r.conditions)
  local rep = tableOr(r["repeat"])
  if not REPEAT_MODES[rep.mode] then rep.mode = "every" end
  if rep.mode == "cooldown" then rep.minutes = tonumber(rep.minutes) or 30 end
  r["repeat"] = rep
  return r
end

-- The character's entry, created empty on first use (no starter reminders).
function Store.Character(db, key)
  local char = db.characters[key]
  if not char then
    char = Store.NormalizeCharacter({})
    db.characters[key] = char
  end
  return char
end

function Store.Add(char, reminder)
  reminder = Store.NormalizeReminder(reminder)
  reminder.id = "r" .. char.nextID
  char.nextID = char.nextID + 1
  char.reminders[#char.reminders + 1] = reminder
  return reminder
end

function Store.Find(char, id)
  for i, r in ipairs(char.reminders) do
    if r.id == id then return r, i end
  end
end

function Store.Remove(char, id)
  local _, i = Store.Find(char, id)
  if i then table.remove(char.reminders, i) end
  char.state[id] = nil
end

local function deepCopy(v)
  if type(v) ~= "table" then return v end
  local out = {}
  for k, x in pairs(v) do out[k] = deepCopy(x) end
  return out
end
Store.DeepCopy = deepCopy

-- Copy reminders (all, or those in ids) with new ids and fresh state.
function Store.Copy(from, to, ids)
  local wanted
  if ids then
    wanted = {}
    for _, id in ipairs(ids) do wanted[id] = true end
  end
  local copied = {}
  for _, r in ipairs(from.reminders) do
    if not wanted or wanted[r.id] then
      local c = deepCopy(r)
      c.id = nil
      copied[#copied + 1] = Store.Add(to, c)
    end
  end
  return copied
end

-- Other characters that have reminders, sorted by name.
function Store.Others(db, key)
  local list = {}
  for k, char in pairs(db.characters) do
    if k ~= key and #char.reminders > 0 then list[#list + 1] = k end
  end
  table.sort(list)
  return list
end

local function str(v) return type(v) == "string" and v or "" end

-- An NPC was talked to: remember it (and where) for the NPC pick list.
function Store.LearnNpc(db, name, zone)
  name, zone = str(name), str(zone)
  if name == "" then return end
  db.npcs[name] = { zone = zone ~= "" and zone or nil }
end

-- A profession trainer was opened in this zone. The profession keeps the
-- spelling it was first seen with; later spellings fold into it.
function Store.LearnProfessionTrainer(db, faction, profession, zone)
  faction, profession, zone = str(faction), str(profession), str(zone)
  if faction == "" or profession == "" or zone == "" then return end
  local byProf = db.professionTrainers[faction] or {}
  db.professionTrainers[faction] = byProf
  for name in pairs(byProf) do
    if name:lower() == profession:lower() then profession = name; break end
  end
  byProf[profession] = byProf[profession] or {}
  byProf[profession][zone] = true
end

-- Remember a place for the "Known…" picker. A zone first seen without its
-- continent moves under it once the continent is known; a zone already
-- under a continent stays there when the continent is missing.
function Store.Remember(db, continent, zone, subzone)
  continent, zone, subzone = str(continent), str(zone), str(subzone)
  if zone == "" then return end
  local places = db.places
  if continent == "" then
    for c, zones in pairs(places) do
      if c ~= "" and zones[zone] then continent = c; break end
    end
  end
  places[continent] = places[continent] or {}
  local zones = places[continent]
  zones[zone] = zones[zone] or {}
  if continent ~= "" and places[""] and places[""][zone] then
    for sub in pairs(places[""][zone]) do zones[zone][sub] = true end
    places[""][zone] = nil
    if next(places[""]) == nil then places[""] = nil end
  end
  if subzone ~= "" and subzone ~= zone then
    zones[zone][subzone] = true
    -- an old unsorted name turns out to be this subzone
    local loose = continent ~= "" and places[""] and places[""][subzone]
    if loose and next(loose) == nil then places[""][subzone] = nil end
  end
  if places[""] and next(places[""]) == nil then places[""] = nil end
end

local function sortedKeys(t)
  local list = {}
  for k in pairs(t) do list[#list + 1] = k end
  table.sort(list, function(a, b)
    if (a == "") ~= (b == "") then return b == "" end -- unknown continent last
    return a < b
  end)
  return list
end

-- Rows for the "Known…" picker: continents > zones > subzones, as
-- { kind, name, depth, key (folds), open, pick (name to pick) }. Zones and
-- subzones are both picked. opts.open = { [key] = true } unfolds;
-- opts.filter (part of a continent, zone or subzone name) shows the matches
-- unfolded, with the zone around a matching subzone.
function Store.PlaceRows(db, opts)
  opts = opts or {}
  local filter = str(opts.filter):lower():match("^%s*(.-)%s*$")
  local searching = filter ~= ""
  local open = opts.open or {}
  local function hit(name) return not searching or name:lower():find(filter, 1, true) ~= nil end
  local rows = {}
  for _, c in ipairs(sortedKeys(db.places)) do
    local cHit = searching and hit(c)
    local cKey = "c:" .. c
    local cOpen = searching or open[cKey] == true
    local children = {}
    for _, z in ipairs(sortedKeys(db.places[c])) do
      local zHit = cHit or hit(z)
      local subs = {}
      for _, sz in ipairs(sortedKeys(db.places[c][z])) do
        if zHit or hit(sz) then subs[#subs + 1] = { kind = "subzone", name = sz, depth = 2, pick = sz } end
      end
      if zHit or #subs > 0 then
        local zone = { kind = "zone", name = z, depth = 1, pick = z }
        if next(db.places[c][z]) ~= nil then
          zone.key = "z:" .. c .. ":" .. z
          zone.open = searching or open[zone.key] == true
        end
        children[#children + 1] = zone
        if zone.open then for _, r in ipairs(subs) do children[#children + 1] = r end end
      end
    end
    if #children > 0 then
      rows[#rows + 1] = { kind = "continent", name = c, depth = 0, key = cKey, open = cOpen }
      if cOpen then for _, r in ipairs(children) do rows[#rows + 1] = r end end
    end
  end
  return rows
end

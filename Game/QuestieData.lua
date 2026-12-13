-- Optional data from Questie / QuestieDB (## OptionalDeps), so pick lists and
-- trainer cities cover what this character hasn't seen yet (ADR 0003, 0008,
-- 0009). Everything is guarded: without Questie these return nothing.
-- Unverified on Forever beyond the reads /remindme research already makes.
local addonName, ns = ...

local QuestieData = {}
ns.QuestieData = QuestieData

local FACTION = { Alliance = "A", Horde = "H" }

local function npcDB() return NpcDB or (LibQuestieDB and LibQuestieDB.Npc) end

local function townsfolk()
  if not (QuestieLoader and QuestieLoader.ImportModule) then return nil end
  local ok, mod = pcall(QuestieLoader.ImportModule, QuestieLoader, "Townsfolk")
  return ok and mod or nil
end

local function get(db, id, key)
  local ok, v = pcall(db.Get, id, key)
  if ok then return v end
end

local function zoneName(db, id)
  local area = get(db, id, "zoneID")
  return area and C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(area) or nil
end

local function friendly(db, id, faction)
  local f = get(db, id, "friendlyToFaction")
  return type(f) == "string" and FACTION[faction or ""] ~= nil and f:find(FACTION[faction], 1, true) ~= nil
end

function QuestieData.Available() return npcDB() ~= nil and npcDB().Get ~= nil end

-- Zones of NPCs in `ids` friendly to `faction`: { [zone] = true }.
local function zonesOf(ids, faction)
  local db, zones = npcDB(), {}
  if not (db and db.Get) then return zones end
  for _, id in ipairs(ids or {}) do
    if friendly(db, id, faction) then
      local zone = zoneName(db, id)
      if zone and zone ~= "" then zones[zone] = true end
    end
  end
  return zones
end

local classCache = {}
-- Zones with a trainer for this class (class file name, e.g. "WARRIOR").
function QuestieData.ClassTrainerCities(class, faction)
  local key = tostring(class) .. ":" .. tostring(faction)
  if classCache[key] then return classCache[key] end
  local tf = townsfolk()
  local all = tf and tf.GetClassTrainers and tf.GetClassTrainers()
  if type(all) ~= "table" then return {} end
  local list = {}
  for zone in pairs(zonesOf(all[class], faction)) do list[#list + 1] = zone end
  table.sort(list)
  classCache[key] = list
  return list
end

local profCache = {}
-- { [profession] = { [zone] = true } }. Questie fills its trainer lists
-- shortly after login; an empty answer isn't cached.
function QuestieData.ProfessionTrainers(faction)
  if profCache[faction or ""] then return profCache[faction or ""] end
  local tf = townsfolk()
  local bySkill = tf and tf.professionTrainers
  if type(bySkill) ~= "table" then return {} end
  local out, any = {}, false
  for skill, ids in pairs(bySkill) do
    local name = ns.Professions.BySkill(skill)
    if name and type(ids) == "table" and #ids > 0 then
      local zones = zonesOf(ids, faction)
      if next(zones) then out[name] = zones; any = true end
    end
  end
  if any then profCache[faction or ""] = out end
  return out
end

-- Every NPC friendly to `faction` as pick-list items { value = name, label,
-- detail = "<title> - zone" }. Built once, a slice per frame so the game
-- doesn't stall; returns the list when ready, else nil and calls
-- onReady(list) later.
local npcItems, building, waiting = {}, {}, {}
function QuestieData.NpcItems(faction, onReady)
  faction = faction or ""
  if npcItems[faction] then return npcItems[faction] end
  local db = npcDB()
  if not (db and db.Get and db.GetAllIds) then return {} end
  waiting[faction] = onReady
  if building[faction] then return nil end
  building[faction] = true
  local ok, ids = pcall(db.GetAllIds)
  if not ok or type(ids) ~= "table" then npcItems[faction] = {}; return {} end
  local list, seen, i = {}, {}, 1
  local function step()
    local stop = math.min(i + 499, #ids)
    for n = i, stop do
      local id = ids[n]
      if friendly(db, id, faction) then
        local name = get(db, id, "name")
        if type(name) == "string" and name ~= "" and name:sub(1, 5) ~= "[DND]" then
          local sub, zone = get(db, id, "subName"), zoneName(db, id)
          local detail = (type(sub) == "string" and sub ~= "") and ("<" .. sub .. ">") or nil
          if zone then detail = detail and (detail .. " - " .. zone) or zone end
          local key = name:lower() .. "|" .. (detail or "")
          if not seen[key] then
            seen[key] = true
            list[#list + 1] = { value = name, label = name, detail = detail }
          end
        end
      end
    end
    i = stop + 1
    if i <= #ids then
      C_Timer.After(0, step)
    else
      table.sort(list, function(a, b) return a.label < b.label end)
      npcItems[faction], building[faction] = list, nil
      if waiting[faction] then waiting[faction](list); waiting[faction] = nil end
    end
  end
  step()
  return npcItems[faction]
end

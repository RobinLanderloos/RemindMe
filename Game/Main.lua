-- Game layer: saved variables, game events -> facts -> due reminders, the
-- combat hold, trainer learning and /remindme. Unverified on Forever.
local addonName, ns = ...
local L, Rules, Store, TrainerCities = ns.L, ns.Rules, ns.Store, ns.TrainerCities

local Main = {}
ns.Main = Main

local held = {}            -- fired during combat, shown afterwards
local place = {}           -- last zone/subzone, for "entering" (ADR 0006)
local lastNpc, lastNpcAt   -- one NPC conversation = one NPC event

function Main.Say(text)
  print("|cff66ccff" .. L.TITLE .. ":|r " .. tostring(text))
end

function Main.CharKey()
  local name, realm
  if UnitFullName then name, realm = UnitFullName("player") end
  if not name then name = UnitName("player") end
  if not realm or realm == "" then realm = GetNormalizedRealmName and GetNormalizedRealmName() or GetRealmName and GetRealmName() end
  return Store.Key(name, realm)
end

function Main.Char()
  return Store.Character(ns.db, Main.CharKey())
end

local function professions()
  local list = {}
  if not GetProfessions then return list end
  local ids = { GetProfessions() }
  for i = 1, select("#", GetProfessions()) do
    if ids[i] then
      local name, _, skill, max = GetProfessionInfo(ids[i])
      if name then list[#list + 1] = { name = name, skill = skill, max = max } end
    end
  end
  return list
end

function Main.ItemCounts()
  return setmetatable({}, { __index = function(t, id)
    local n = C_Item and C_Item.GetItemCount and C_Item.GetItemCount(id) or 0
    rawset(t, id, n)
    return n
  end })
end

function Main.TrainerCities()
  local char = Main.Char()
  local _, class = UnitClass("player")
  local faction = UnitFactionGroup and UnitFactionGroup("player")
  return TrainerCities.For(class, faction, char.trainerZones, ns.QuestieData.ClassTrainerCities(class, faction))
end

-- This faction's profession trainers, learned plus Questie's:
-- { [profession] = { [zone] = true } }.
function Main.ProfessionTrainers()
  local faction = UnitFactionGroup and UnitFactionGroup("player")
  return TrainerCities.MergeProfessions(ns.db.professionTrainers[faction or ""], ns.QuestieData.ProfessionTrainers(faction))
end

-- NPC pick-list items: the ones talked to, then Questie's. onUpdate(items)
-- runs when Questie's list finishes loading after the first call.
function Main.NpcItems(onUpdate)
  local function merge(questie)
    local items, inQuestie, names = {}, {}, {}
    for _, item in ipairs(questie or {}) do inQuestie[item.value:lower()] = true end
    for name in pairs(ns.db.npcs) do
      if not inQuestie[name:lower()] then names[#names + 1] = name end -- Questie's row says more
    end
    table.sort(names)
    for _, name in ipairs(names) do
      local zone = ns.db.npcs[name].zone
      items[#items + 1] = { value = name, label = name, detail = zone and (zone .. " - " .. L.PICK_MET) or L.PICK_MET }
    end
    for _, item in ipairs(questie or {}) do items[#items + 1] = item end
    return items
  end
  local faction = UnitFactionGroup and UnitFactionGroup("player")
  local questie = ns.QuestieData.NpcItems(faction, function(list) if onUpdate then onUpdate(merge(list)) end end)
  return merge(questie), questie == nil
end

-- The NPC pick list; Questie's NPCs join it once loaded.
function Main.PickNpc(anchor, onPick)
  local items, loading = Main.NpcItems(function(all) ns.UI.SetPickerItems(L.NPCS_TITLE, all) end)
  ns.UI.ShowPicker(anchor, L.NPCS_TITLE, items, onPick, { empty = L.NPCS_EMPTY, loading = loading })
end

-- Items in the bags as pick-list items { value = itemID, label, detail }.
function Main.BagItems()
  local items, seen = {}, {}
  local numSlots = C_Container and C_Container.GetContainerNumSlots or GetContainerNumSlots
  local slotInfo = C_Container and C_Container.GetContainerItemInfo
  if not numSlots then return items end
  for bag = 0, 4 do
    for slot = 1, numSlots(bag) or 0 do
      local id
      if slotInfo then
        local info = slotInfo(bag, slot)
        id = info and info.itemID
      elseif GetContainerItemID then
        id = GetContainerItemID(bag, slot)
      end
      if id and not seen[id] then
        seen[id] = true
        local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
        local count = C_Item and C_Item.GetItemCount and C_Item.GetItemCount(id) or 0
        items[#items + 1] = { value = id, label = name or ("item " .. id), detail = "x" .. count }
      end
    end
  end
  table.sort(items, function(a, b) return a.label < b.label end)
  return items
end

-- Pick-list items for a profession (ADR 0009): the standard names plus the
-- character's own and the faction's learned ones.
function Main.ProfessionItems(current, anyLabel)
  local own = {}
  for _, p in ipairs(professions()) do own[#own + 1] = p.name end
  return ns.Professions.Items(own, TrainerCities.Professions(Main.ProfessionTrainers()), current, anyLabel)
end

function Main.Facts(event, extra)
  local char = Main.Char()
  local _, class = UnitClass("player")
  local f = {
    event = event,
    zone = GetZoneText and GetZoneText(), subzone = GetSubZoneText and GetSubZoneText(),
    prevZone = place.zone, prevSubzone = place.subzone,
    class = class, level = UnitLevel("player"),
    lastClassTrainLevel = char.lastClassTrainLevel,
    inInstance = IsInInstance and IsInInstance() or false,
    trainerCities = Main.TrainerCities(),
    professionTrainerCities = TrainerCities.ByProfession(Main.ProfessionTrainers()),
    professions = professions(),
    itemCounts = Main.ItemCounts(),
  }
  for k, v in pairs(extra or {}) do f[k] = v end
  return f
end

local function inCombat()
  return InCombatLockdown() or (UnitAffectingCombat and UnitAffectingCombat("player"))
end

function Main.Check(event, extra)
  local char = Main.Char()
  local facts = Main.Facts(event, extra)
  local now = time()
  local due = Rules.Due(char.reminders, facts, char.state, now)
  if event == "PLACE" then -- for /remindme debug: the last few place checks
    Main.placeLog = Main.placeLog or {}
    local fired = {}
    for _, r in ipairs(due) do fired[#fired + 1] = r.id end
    table.insert(Main.placeLog, 1, ("%s: '%s'/'%s' from '%s'/'%s', fired [%s]"):format(date and date("%H:%M:%S") or "?",
      tostring(facts.zone), tostring(facts.subzone), tostring(facts.prevZone), tostring(facts.prevSubzone),
      table.concat(fired, ", ")))
    Main.placeLog[11] = nil
  end
  for _, r in ipairs(due) do
    Rules.MarkFired(char.state, r, now)
    if inCombat() then held[#held + 1] = r else ns.Alert.Add(r) end
  end
end

-- The map API, for grouping known places by continent (unverified on Forever;
-- everything is guarded, and places without a continent go under "Other").
local MAP_CONTINENT = Enum and Enum.UIMapType and Enum.UIMapType.Continent or 2
local MAP_ZONE = Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3

local function mapInfo(id)
  local ok, info = pcall(C_Map.GetMapInfo, id)
  return ok and type(info) == "table" and info or nil
end

local function playerMap()
  if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetMapInfo) then return nil end
  local ok, id = pcall(C_Map.GetBestMapForUnit, "player")
  return ok and id or nil
end

-- The continent the player is on, or nil (instances, no map API).
function Main.Continent()
  local id = playerMap()
  for _ = 1, 10 do
    local info = id and mapInfo(id)
    if not info then return nil end
    if info.mapType == MAP_CONTINENT then return info.name end
    id = info.parentMapID
  end
end

-- Every zone the world map knows, so the picker lists places not visited
-- yet. Returns continents and zones added (for /remindme debug).
function Main.LearnMap()
  if not (C_Map and C_Map.GetMapChildrenInfo) then return 0, 0 end
  local id, top = playerMap(), nil
  for _ = 1, 10 do
    local info = id and mapInfo(id)
    if not info then break end
    top = info
    if not info.parentMapID or info.parentMapID == 0 then break end
    id = info.parentMapID
  end
  if not top then return 0, 0 end
  local ok, continents = pcall(C_Map.GetMapChildrenInfo, top.mapID, MAP_CONTINENT, true)
  if not ok or type(continents) ~= "table" then return 0, 0 end
  if top.mapType == MAP_CONTINENT then continents[#continents + 1] = top end
  local nc, nz = 0, 0
  for _, c in ipairs(continents) do
    local okZ, zones = pcall(C_Map.GetMapChildrenInfo, c.mapID, MAP_ZONE, true)
    if okZ and type(zones) == "table" and #zones > 0 then
      nc = nc + 1
      for _, z in ipairs(zones) do
        if z.name and z.name ~= "" then Store.Remember(ns.db, c.name, z.name); nz = nz + 1 end
      end
    end
  end
  return nc, nz
end

-- Zone changes: check with the previous place, then remember the new one.
local mapLearned
local function checkPlace(fire)
  local zone, subzone = GetZoneText(), GetSubZoneText()
  Store.Remember(ns.db, Main.Continent(), zone, subzone)
  if fire then Main.Check("PLACE") end
  place.zone, place.subzone = zone, subzone
end

local function trainerInfo()
  if IsTradeskillTrainer and IsTradeskillTrainer() then
    local prof
    if GetTrainerServiceSkillLine and GetNumTrainerServices then
      for i = 1, math.min(GetNumTrainerServices() or 0, 5) do
        prof = GetTrainerServiceSkillLine(i)
        if prof and prof ~= "" then break end
      end
    end
    return "PROFESSION", prof
  end
  return "CLASS"
end

local function npcEvent()
  local npc = UnitName("npc")
  if not npc then return end
  local now = GetTime and GetTime() or time()
  if npc == lastNpc and lastNpcAt and now - lastNpcAt < 60 then return end
  lastNpc, lastNpcAt = npc, now
  Store.LearnNpc(ns.db, npc, GetZoneText())
  Main.Check("NPC", { npc = npc })
end

local WINDOWS = {
  AUCTION_HOUSE_SHOW = "AUCTION", MERCHANT_SHOW = "MERCHANT", BANKFRAME_OPENED = "BANK", MAIL_SHOW = "MAIL",
}
local NPC_EVENTS = {
  GOSSIP_SHOW = true, MERCHANT_SHOW = true, TRAINER_SHOW = true, QUEST_GREETING = true,
  QUEST_DETAIL = true, BANKFRAME_OPENED = true, AUCTION_HOUSE_SHOW = true,
}

local frame = CreateFrame("Frame")
for _, e in ipairs({ "ADDON_LOADED", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED",
  "ZONE_CHANGED_INDOORS", "PLAYER_LEVEL_UP", "PLAYER_REGEN_ENABLED", "TRAINER_SHOW", "GOSSIP_CLOSED" }) do
  frame:RegisterEvent(e)
end
for e in pairs(WINDOWS) do frame:RegisterEvent(e) end
for e in pairs(NPC_EVENTS) do frame:RegisterEvent(e) end

frame:SetScript("OnEvent", function(_, event, arg1, arg2)
  if event == "ADDON_LOADED" then
    if arg1 ~= addonName then return end
    RemindMeDB = Store.Normalize(RemindMeDB)
    ns.db = RemindMeDB
    return
  end
  if not ns.db then return end

  if event == "PLAYER_ENTERING_WORLD" then
    local char = Main.Char()
    local _, class = UnitClass("player")
    char.class, char.faction = class, UnitFactionGroup and UnitFactionGroup("player")
    char.lastClassTrainLevel = char.lastClassTrainLevel or UnitLevel("player")
    if not mapLearned then mapLearned = true; Main.LearnMap() end
    if arg2 then -- /reload: remember the place, fire nothing
      checkPlace(false)
    elseif arg1 then -- fresh login: new session, logging in inside counts as entering
      Rules.NewSession(char.state)
      place = {}
      Main.Check("LOGIN")
      checkPlace(true)
    else -- loading screen
      checkPlace(true)
    end
  elseif event == "ZONE_CHANGED_NEW_AREA" or event == "ZONE_CHANGED" or event == "ZONE_CHANGED_INDOORS" then
    checkPlace(true)
  elseif event == "PLAYER_LEVEL_UP" then
    Main.Check("LEVEL_UP", { level = arg1 })
  elseif event == "PLAYER_REGEN_ENABLED" then
    local list = held
    held = {}
    for _, r in ipairs(list) do ns.Alert.Add(r) end
  elseif event == "GOSSIP_CLOSED" then
    -- keep lastNpc: the trainer/vendor window that follows is the same talk
  else
    if event == "TRAINER_SHOW" then
      local kind, prof = trainerInfo()
      if kind == "CLASS" then
        local char = Main.Char()
        char.lastClassTrainLevel = UnitLevel("player")
        local zone = GetZoneText()
        if zone and zone ~= "" then char.trainerZones[zone] = true end
      else
        Store.LearnProfessionTrainer(ns.db, UnitFactionGroup and UnitFactionGroup("player"), prof, GetZoneText())
      end
      Main.Check("TRAINER", { trainerKind = kind, trainerProfession = prof })
    end
    if WINDOWS[event] then Main.Check("WINDOW", { window = WINDOWS[event] }) end
    if NPC_EVENTS[event] then npcEvent() end
  end
end)

-- Test hook for the smoke test: reset in-memory state.
function Main._Reset() held, place, lastNpc, lastNpcAt = {}, {}, nil, nil end

SLASH_REMINDME1 = "/remindme"
SLASH_REMINDME2 = "/rmd"
SlashCmdList.REMINDME = function(msg)
  msg = msg or ""
  local cmd, rest = msg:match("^%s*(%S*)%s*(.-)%s*$")
  cmd = (cmd or ""):lower()
  local char = Main.Char()
  if cmd == "" then
    ns.Manager.Toggle()
  elseif cmd == "add" then
    if rest == "" then return Main.Say(L.ADD_NEED_TEXT) end
    local zone = GetZoneText()
    local r = Store.Add(char, { text = rest, triggers = { { type = "ZONE", values = { zone } } },
      ["repeat"] = { mode = "session" }, sound = true })
    Main.Say(L.ADDED:format(ns.Describe.Summary(r)))
    if ns.Manager.Refresh then ns.Manager.Refresh() end
  elseif cmd == "list" then
    if #char.reminders == 0 then Main.Say(L.LIST_EMPTY) end
    for i, r in ipairs(char.reminders) do
      Main.Say(("%d. [%s] %s %s"):format(i, r.enabled and "on" or "off", r.text, ns.Describe.Summary(r)))
    end
  elseif cmd == "minimap" then
    Main.Say(ns.MinimapButton.Toggle() and L.MINIMAP_SHOWN or L.MINIMAP_HIDDEN)
  elseif cmd == "debug" then
    ns.Debug.Run()
  elseif cmd == "research" then
    ns.Research.Run()
  else
    Main.Say(L.HELP)
  end
end

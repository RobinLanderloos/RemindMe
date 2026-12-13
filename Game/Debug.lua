-- /remindme debug: what the client offers, written to the saved variables
-- (ns.Report) so it can be read after /reload.
-- /remindme research: class trainer zones from Questie, for the built-in
-- table (ADR 0003). Saved in RemindMeDB.research.
local addonName, ns = ...
local L, Report = ns.L, ns.Report

local Debug, Research = {}, {}
ns.Debug, ns.Research = Debug, Research

local function has(v) return v ~= nil and "yes" or "no" end

-- Questie's trainer lists as RemindMe reads them.
local function questieReport()
  local tf = QuestieLoader and QuestieLoader.ImportModule and select(2, pcall(QuestieLoader.ImportModule, QuestieLoader, "Townsfolk"))
  local npcDB = NpcDB or (LibQuestieDB and LibQuestieDB.Npc)
  Report.Say("Questie: Townsfolk " .. has(type(tf) == "table" and tf or nil) .. ", NPC db " .. has(npcDB))
  local bySkill = type(tf) == "table" and tf.professionTrainers
  if type(bySkill) == "table" then
    local parts = {}
    for skill, ids in pairs(bySkill) do
      parts[#parts + 1] = ("%s=%d"):format(ns.Professions.BySkill(skill) or tostring(skill), type(ids) == "table" and #ids or -1)
    end
    table.sort(parts)
    Report.Say("  Questie profession trainer ids: " .. (#parts > 0 and table.concat(parts, ", ") or "(empty)"))
  end
  local profs = ns.QuestieData.ProfessionTrainers(UnitFactionGroup and UnitFactionGroup("player"))
  local parts = {}
  for prof, zones in pairs(profs) do
    local list = {}
    for z in pairs(zones) do list[#list + 1] = z end
    table.sort(list)
    parts[#parts + 1] = prof .. " (" .. table.concat(list, ", ") .. ")"
  end
  table.sort(parts)
  Report.Say("  Questie profession trainer cities: " .. (#parts > 0 and table.concat(parts, "; ") or "(none)"))
end

-- Why does (or doesn't) each reminder fire on arriving here?
local function reminderReport(char)
  local facts = ns.Main.Facts("PLACE", { prevZone = "", prevSubzone = "" })
  for _, r in ipairs(char.reminders) do
    local st = char.state[r.id] or {}
    Report.Say(("reminder %s '%s' enabled %s repeat %s, state: session %s snoozed %s done %s, allowed now %s"):format(
      r.id, r.text, tostring(r.enabled), tostring(r["repeat"] and r["repeat"].mode), tostring(st.session),
      tostring(st.snoozed), tostring(st.done), tostring(ns.Rules.Allowed(r, char.state[r.id], time()))))
    for i, t in ipairs(r.triggers) do
      local check = ns.Rules.TRIGGERS[t.type]
      Report.Say(("  trigger %d %s profession %s: %s; on arriving here: %s"):format(i, tostring(t.type),
        tostring(t.profession), ns.Describe.Trigger(t), check and tostring(check(t, facts)) or "unknown type"))
    end
    for i, c in ipairs(r.conditions) do
      local check = ns.Rules.CONDITIONS[c.type]
      Report.Say(("  condition %d %s: holds %s"):format(i, tostring(c.type), check and tostring(check(c, facts)) or "unknown type"))
    end
  end
  local cities = {}
  for prof, list in pairs(facts.professionTrainerCities or {}) do cities[#cities + 1] = prof .. " (" .. table.concat(list, ", ") .. ")" end
  table.sort(cities)
  Report.Say("facts: profession trainer cities " .. (#cities > 0 and table.concat(cities, "; ") or "(none)"))
  Report.Say("last place checks (newest first):")
  for _, line in ipairs(ns.Main.placeLog or {}) do Report.Say("  " .. line) end
end

function Debug.Run()
  Report.Start()
  local char = ns.Main.Char()
  Report.Say("character " .. ns.Main.CharKey() .. ", reminders " .. #char.reminders)
  Report.Say(("zone '%s' subzone '%s' instance %s"):format(tostring(GetZoneText()), tostring(GetSubZoneText()),
    tostring(IsInInstance and IsInInstance())))
  Report.Say("C_Map.GetBestMapForUnit " .. has(C_Map and C_Map.GetBestMapForUnit) .. ", GetMapChildrenInfo "
    .. has(C_Map and C_Map.GetMapChildrenInfo) .. ", continent '" .. tostring(ns.Main.Continent()) .. "'")
  if C_Map and C_Map.GetBestMapForUnit and C_Map.GetMapInfo then
    local id = C_Map.GetBestMapForUnit("player")
    for _ = 1, 10 do
      local info = id and C_Map.GetMapInfo(id)
      if not info then break end
      Report.Say(("  map %s '%s' type %s parent %s"):format(tostring(info.mapID), tostring(info.name),
        tostring(info.mapType), tostring(info.parentMapID)))
      id = info.parentMapID
    end
  end
  local nc, nz = ns.Main.LearnMap()
  Report.Say(("map zones: %d continents, %d zones"):format(nc, nz))
  local known = {}
  for c, zones in pairs(ns.db.places) do
    local n = 0
    for _ in pairs(zones) do n = n + 1 end
    known[#known + 1] = ("'%s' %d"):format(c, n)
  end
  table.sort(known)
  Report.Say("known places per continent: " .. table.concat(known, ", "))
  Report.Say("faction " .. tostring(UnitFactionGroup and UnitFactionGroup("player")) .. ", class " .. tostring(select(2, UnitClass("player"))))
  Report.Say("lastClassTrainLevel " .. tostring(char.lastClassTrainLevel) .. ", trainer cities: " .. table.concat(ns.Main.TrainerCities(), ", "))
  local profs = {}
  for prof, zones in pairs(ns.Main.ProfessionTrainers()) do
    local list = {}
    for z in pairs(zones) do list[#list + 1] = z end
    table.sort(list)
    profs[#profs + 1] = prof .. " (" .. table.concat(list, ", ") .. ")"
  end
  table.sort(profs)
  Report.Say("profession trainer cities: " .. table.concat(profs, "; "))
  questieReport()
  reminderReport(char)
  Report.Say("IsTradeskillTrainer " .. has(IsTradeskillTrainer) .. ", GetTrainerServiceSkillLine " .. has(GetTrainerServiceSkillLine)
    .. ", GetNumTrainerServices " .. has(GetNumTrainerServices))
  if IsTradeskillTrainer and TrainerFrame and TrainerFrame.IsShown and TrainerFrame:IsShown() then
    Report.Say("trainer open: tradeskill " .. tostring(IsTradeskillTrainer()))
  end
  Report.Say("UnitName(npc) " .. tostring(UnitName("npc")))
  Report.Say("RaidNotice_AddMessage " .. has(RaidNotice_AddMessage) .. ", RaidWarningFrame " .. has(RaidWarningFrame)
    .. ", SOUNDKIT.RAID_WARNING " .. tostring(SOUNDKIT and SOUNDKIT.RAID_WARNING))
  Report.Say("ChatEdit_InsertLink " .. has(ChatEdit_InsertLink) .. ", C_Item.GetItemCount " .. has(C_Item and C_Item.GetItemCount)
    .. ", UnitFullName " .. has(UnitFullName))
  Report.Say("GetProfessions " .. has(GetProfessions) .. ", professions:")
  if GetProfessions then
    local ids = { GetProfessions() }
    for i = 1, select("#", GetProfessions()) do
      if ids[i] then
        local name, _, skill, max = GetProfessionInfo(ids[i])
        Report.Say(("  %s %s/%s"):format(tostring(name), tostring(skill), tostring(max)))
      end
    end
  end
  Report.Finish(ns.db)
end

local FACTIONS = { A = { "Alliance" }, H = { "Horde" }, AH = { "Alliance", "Horde" }, HA = { "Alliance", "Horde" } }

function Research.Run()
  local townsfolk = QuestieLoader and QuestieLoader.ImportModule and QuestieLoader:ImportModule("Townsfolk")
  local npcDB = NpcDB or (LibQuestieDB and LibQuestieDB.Npc)
  if not (townsfolk and townsfolk.GetClassTrainers and npcDB and npcDB.Get) then
    return ns.Main.Say(L.RESEARCH_NO_QUESTIE)
  end
  local out, classes = {}, 0
  for class, ids in pairs(townsfolk.GetClassTrainers() or {}) do
    classes = classes + 1
    out[class] = {}
    for _, id in ipairs(ids) do
      local ok, zoneID = pcall(npcDB.Get, id, "zoneID")
      local _, friendly = pcall(npcDB.Get, id, "friendlyToFaction")
      local _, npcName = pcall(npcDB.Get, id, "name")
      local _, subName = pcall(npcDB.Get, id, "subName")
      local zone = ok and zoneID and C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(zoneID)
      if zone then
        for _, faction in ipairs(FACTIONS[friendly or ""] or { "?" }) do
          out[class][faction] = out[class][faction] or {}
          local z = out[class][faction][zone] or { count = 0, npcs = {} }
          z.count = z.count + 1
          z.npcs[#z.npcs + 1] = ("%d %s <%s>"):format(id, tostring(npcName), tostring(subName))
          out[class][faction][zone] = z
        end
      end
    end
  end
  ns.db.research = out
  ns.Main.Say(L.RESEARCH_DONE:format(classes))
end

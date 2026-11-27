-- /remindme debug: what the client offers, written to the saved variables
-- (ns.Report) so it can be read after /reload.
-- /remindme research: class trainer zones from Questie, for the built-in
-- table (ADR 0003). Saved in RemindMeDB.research.
local addonName, ns = ...
local L, Report = ns.L, ns.Report

local Debug, Research = {}, {}
ns.Debug, ns.Research = Debug, Research

local function has(v) return v ~= nil and "yes" or "no" end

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

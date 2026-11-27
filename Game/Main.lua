-- Game layer: gathers facts from the client, asks Core/Rules what is due and
-- performs the action. Scaffold only: actions print to chat for now; the
-- popup window comes later (docs/prd/remindme-v1.md). Unverified on Forever.
local addonName, ns = ...
local L, Rules = ns.L, ns.Rules

local db, char -- RemindMeDB (account), RemindMeCharDB (per character)
local pending = {} -- reminders held back during combat

local function say(text)
  print("|cff66ccff" .. L.TITLE .. ":|r " .. text)
end

local function professions()
  local list = {}
  if not GetProfessions then return list end
  local ids = { GetProfessions() }
  for i = 1, select("#", GetProfessions()) do
    local index = ids[i]
    if index then
      local name, _, skill, max = GetProfessionInfo(index)
      list[#list + 1] = { name = name, skill = skill, max = max }
    end
  end
  return list
end

local function facts(event, extra)
  local f = {
    event = event,
    zone = GetZoneText and GetZoneText(),
    subzone = GetSubZoneText and GetSubZoneText(),
    class = select(2, UnitClass("player")),
    level = UnitLevel("player"),
    name = UnitName("player"),
    lastClassTrainLevel = char.lastClassTrainLevel,
    professions = professions(),
    itemCounts = setmetatable({}, { __index = function(_, id)
      return C_Item and C_Item.GetItemCount and C_Item.GetItemCount(id) or 0
    end }),
  }
  for k, v in pairs(extra or {}) do f[k] = v end
  return f
end

local function perform(rule)
  -- TODO: POPUP / SCREEN / SOUND actions. Chat for every type until then.
  say(rule.text or rule.id)
end

local function check(event, extra)
  local now = time()
  for _, rule in ipairs(Rules.Due(db.rules, facts(event, extra), char.state, now)) do
    Rules.MarkFired(char.state, rule, now)
    if InCombatLockdown() then pending[#pending + 1] = rule else perform(rule) end
  end
end

local WINDOWS = {
  AUCTION_HOUSE_SHOW = "AUCTION", MERCHANT_SHOW = "MERCHANT", TRAINER_SHOW = "TRAINER",
  BANKFRAME_OPENED = "BANK", MAIL_SHOW = "MAIL",
}

local frame = CreateFrame("Frame")
for _, e in ipairs({ "ADDON_LOADED", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED",
  "PLAYER_LEVEL_UP", "PLAYER_REGEN_ENABLED" }) do
  frame:RegisterEvent(e)
end
for e in pairs(WINDOWS) do frame:RegisterEvent(e) end

frame:SetScript("OnEvent", function(_, event, arg1)
  if event == "ADDON_LOADED" then
    if arg1 ~= addonName then return end
    RemindMeDB = RemindMeDB or {}
    RemindMeCharDB = RemindMeCharDB or {}
    db, char = RemindMeDB, RemindMeCharDB
    db.rules = db.rules or ns.Presets.Defaults()
    char.state = char.state or {}
    char.lastClassTrainLevel = char.lastClassTrainLevel or UnitLevel("player")
    Rules.NewSession(char.state)
    ns.db = db
  elseif not db then
    return
  elseif event == "PLAYER_ENTERING_WORLD" then
    if arg1 then check("LOGIN") end -- isInitialLogin
    check("ZONE_ENTER")
  elseif event == "ZONE_CHANGED_NEW_AREA" or event == "ZONE_CHANGED" then
    check("ZONE_ENTER")
  elseif event == "PLAYER_LEVEL_UP" then
    check("LEVEL_UP", { level = arg1 })
  elseif event == "PLAYER_REGEN_ENABLED" then
    local held = pending
    pending = {}
    for _, rule in ipairs(held) do perform(rule) end
  elseif WINDOWS[event] then
    -- A class trainer visit resets "class training due" (unverified:
    -- IsTradeskillTrainer may not exist on Forever).
    if event == "TRAINER_SHOW" and not (IsTradeskillTrainer and IsTradeskillTrainer()) then
      char.lastClassTrainLevel = UnitLevel("player")
    end
    check("WINDOW_OPEN", { window = WINDOWS[event] })
  end
end)

SLASH_REMINDME1 = "/remindme"
SlashCmdList.REMINDME = function(msg)
  msg = (msg or ""):lower():match("^%s*(%S*)")
  if msg == "list" then
    if #db.rules == 0 then say(L.LIST_EMPTY) end
    for i, rule in ipairs(db.rules) do
      say(("%d. [%s] %s: %s"):format(i, rule.enabled == false and "off" or "on",
        rule.trigger and rule.trigger.type or "?", rule.text or rule.id))
    end
  elseif msg == "test" then
    for _, rule in ipairs(db.rules) do perform(rule) end
  elseif msg == "reset" then
    db.rules = ns.Presets.Defaults()
    char.state = {}
    say(L.RESET_DONE)
  else
    say(L.HELP)
  end
end

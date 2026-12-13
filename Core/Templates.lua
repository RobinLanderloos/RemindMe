-- Templates only prefill an ordinary reminder (ADR 0002). One template per
-- trigger: "Remind me when <trigger>", asking for the trigger's details and
-- a message. Conditions are added afterwards in the editor. Pure Lua.
local addonName, ns = ...
local L = ns.L

local Templates = {}
ns.Templates = Templates

-- Order shown in the "New from template" list; `fields` tells the form
-- which inputs to show (every template also asks for the message).
Templates.LIST = {
  { key = "ZONE", fields = { "place" } },
  { key = "TRAINER_CITY", fields = {} },
  { key = "PROFESSION_TRAINER_CITY", fields = { "profession" } },
  { key = "NPC", fields = { "npc" } },
  { key = "TRAINER", fields = { "trainer" } },
  { key = "WINDOW", fields = { "window" } },
  { key = "LEVEL_UP", fields = {} },
  { key = "LOGIN", fields = {} },
}

local function trim(s) return type(s) == "string" and s:match("^%s*(.-)%s*$") or "" end

-- Comma-separated names into a list; a list (from a picker) is trimmed.
function Templates.SplitNames(s)
  local list = {}
  if type(s) == "table" then
    for _, v in ipairs(s) do
      v = trim(v)
      if v ~= "" then list[#list + 1] = v end
    end
    return list
  end
  for part in trim(s):gmatch("[^,]+") do
    part = trim(part)
    if part ~= "" then list[#list + 1] = part end
  end
  return list
end

-- Each maker returns the trigger and the default text, or nil and an error.
local TRIGGERS = {
  ZONE = function(p)
    local names = Templates.SplitNames(p.place)
    if #names == 0 then return nil, L.ERR_NEED_PLACE end
    return { type = "ZONE", values = names }, L.T_ZONE_TEXT:format(names[1])
  end,
  TRAINER_CITY = function()
    return { type = "TRAINER_CITY" }, L.T_TRAINER_CITY_TEXT
  end,
  PROFESSION_TRAINER_CITY = function(p)
    local prof = trim(p.profession)
    if prof == "" then return nil, L.ERR_NEED_PROFESSION end
    return { type = "PROFESSION_TRAINER_CITY", profession = prof }, L.T_PROF_TRAINER_CITY_TEXT:format(prof)
  end,
  NPC = function(p)
    local names = Templates.SplitNames(p.npc)
    if #names == 0 then return nil, L.ERR_NEED_NPC end
    return { type = "NPC", values = names }, L.T_NPC_TEXT:format(names[1])
  end,
  TRAINER = function(p)
    local kind = p.trainer or "ANY"
    local prof = trim(p.profession)
    local t = { type = "TRAINER", trainer = kind }
    if kind == "PROFESSION" and prof ~= "" then t.profession = prof end
    return t, L.T_TRAINER_TEXT
  end,
  WINDOW = function(p)
    local window = p.window or "AUCTION"
    return { type = "WINDOW", window = window }, L.T_WINDOW_TEXT:format(L["WINDOW_" .. window] or window)
  end,
  LEVEL_UP = function() return { type = "LEVEL_UP" }, L.T_LEVEL_UP_TEXT end,
  LOGIN = function() return { type = "LOGIN" }, L.T_LOGIN_TEXT end,
}

-- Level ups are rare enough to say every time; everything else once a session.
local REPEAT = { LEVEL_UP = "every" }

-- A new reminder (not yet stored), or nil and an error text.
function Templates.Make(key, params)
  local make = TRIGGERS[key]
  if not make then return nil, "unknown template " .. tostring(key) end
  params = params or {}
  local trigger, defaultText = make(params)
  if not trigger then return nil, defaultText end
  local text = trim(params.text)
  return {
    text = text ~= "" and text or defaultText,
    enabled = true,
    sound = true,
    triggers = { trigger },
    conditions = {},
    ["repeat"] = { mode = REPEAT[key] or "session" },
  }
end

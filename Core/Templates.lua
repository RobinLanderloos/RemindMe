-- Templates only prefill an ordinary reminder (ADR 0002), each with its
-- default Repeat (ADR 0005). Pure Lua.
local addonName, ns = ...
local L = ns.L

local Templates = {}
ns.Templates = Templates

-- Order shown in the "New from template" list. `fields` tells the form
-- which inputs to show.
Templates.LIST = {
  { key = "CLASS_SPELLS", fields = {} },
  { key = "PROFESSION", fields = { "profession" } },
  { key = "SHOPPING", fields = { "item", "amount" } },
  { key = "ZONE_MESSAGE", fields = { "place", "text" } },
  { key = "NPC_MESSAGE", fields = { "npc", "text" } },
}

local function trim(s) return type(s) == "string" and s:match("^%s*(.-)%s*$") or "" end

-- Comma-separated names into a list.
function Templates.SplitNames(s)
  local list = {}
  for part in trim(s):gmatch("[^,]+") do
    part = trim(part)
    if part ~= "" then list[#list + 1] = part end
  end
  return list
end

local MAKERS = {
  CLASS_SPELLS = function()
    return {
      text = L.T_CLASS_SPELLS_TEXT,
      triggers = { { type = "TRAINER_CITY" } },
      conditions = { { type = "CLASS_TRAINING_DUE" } },
      ["repeat"] = { mode = "every" },
    }
  end,
  PROFESSION = function(p)
    local prof = trim(p.profession)
    if prof == "" then prof = nil end
    return {
      text = prof and L.T_PROFESSION_TEXT_ONE:format(prof) or L.T_PROFESSION_TEXT,
      triggers = {
        { type = "TRAINER_CITY" },
        { type = "TRAINER", trainer = "PROFESSION", profession = prof },
      },
      conditions = { { type = "PROFESSION_NEAR_CAP", profession = prof, within = 5 } },
      ["repeat"] = { mode = "every" },
    }
  end,
  SHOPPING = function(p)
    local id, amount = tonumber(p.itemID), tonumber(p.amount) or 1
    if not id then return nil, L.ERR_NEED_ITEM end
    return {
      text = L.T_SHOPPING_TEXT:format(p.itemName or ("item " .. id), amount),
      triggers = { { type = "WINDOW", window = "AUCTION" } },
      conditions = { { type = "ITEM_COUNT_BELOW", itemID = id, value = amount } },
      ["repeat"] = { mode = "untilDone" },
    }
  end,
  ZONE_MESSAGE = function(p)
    local names = Templates.SplitNames(p.place)
    if #names == 0 then return nil, L.ERR_NEED_PLACE end
    return {
      text = trim(p.text) ~= "" and trim(p.text) or L.T_ZONE_TEXT:format(names[1]),
      triggers = { { type = p.subzone and "SUBZONE" or "ZONE", values = names } },
      conditions = {},
      ["repeat"] = { mode = "session" },
    }
  end,
  NPC_MESSAGE = function(p)
    local names = Templates.SplitNames(p.npc)
    if #names == 0 then return nil, L.ERR_NEED_NPC end
    return {
      text = trim(p.text) ~= "" and trim(p.text) or L.T_NPC_TEXT:format(names[1]),
      triggers = { { type = "NPC", values = names } },
      conditions = {},
      ["repeat"] = { mode = "session" },
    }
  end,
}

-- A new reminder (not yet stored), or nil and an error text.
function Templates.Make(key, params)
  local maker = MAKERS[key]
  if not maker then return nil, "unknown template " .. tostring(key) end
  local reminder, err = maker(params or {})
  if reminder then
    reminder.enabled = true
    reminder.sound = true
  end
  return reminder, err
end

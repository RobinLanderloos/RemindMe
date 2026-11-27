-- The advanced editor for the selected reminder (ADR 0002, 0004): text,
-- on/off, repeat, sound, flash, any-of triggers and all-of conditions.
-- Every change saves at once. Type choices are cycle buttons.
local addonName, ns = ...
local L, UI, Store, Templates = ns.L, ns.UI, ns.Store, ns.Templates

local Editor = {}
ns.Editor = Editor

local ROW_H = 28
local TRIGGER_TYPES = { "ZONE", "SUBZONE", "TRAINER_CITY", "TRAINER", "NPC", "WINDOW", "LEVEL_UP", "LOGIN" }
local CONDITION_TYPES = { "CLASS_TRAINING_DUE", "PROFESSION_NEAR_CAP", "ITEM_COUNT_BELOW", "LEVEL_AT_LEAST",
  "LEVEL_BELOW", "NOT_IN_INSTANCE" }
local REPEATS = { "every", "session", "cooldown", "untilDone" }

local function options(list, prefix)
  local out = {}
  for _, v in ipairs(list) do out[#out + 1] = { value = v, label = L[prefix .. v] or v } end
  return out
end

local panel, scroll, child, current
local top = {}
local triggerRows, conditionRows = {}, {}

local function changed(full)
  if full then ns.Manager.Refresh() else ns.Manager.RefreshList() end
end

local function wipe(t) for k in pairs(t) do t[k] = nil end end

local function names(list) return type(list) == "table" and table.concat(list, ", ") or "" end

-- One row widget used for both triggers and conditions; configure() shows
-- the parts a type needs and binds them to the entry.
local function newRow(isTrigger)
  local row = CreateFrame("Frame", nil, child)
  row:SetHeight(ROW_H)
  row.type = UI.Cycle(row, 150, options(isTrigger and TRIGGER_TYPES or CONDITION_TYPES, isTrigger and "TT_" or "CT_"),
    function(v) row.onType(v) end)
  row.type:SetPoint("LEFT", 0, 0)
  row.sub = UI.Cycle(row, 120, {}, function(v) row.onSub(v) end)
  row.input = UI.Input(row, 150, function(text) row.onInput(text) end)
  row.input2 = UI.Input(row, 40, function(text) row.onInput2(text) end)
  row.label2 = UI.Label(row, nil, "GameFontDisableSmall")
  row.here = UI.Button(row, L.E_HERE, 76, function() row.onHere() end)
  row.known = UI.Button(row, L.E_KNOWN, 64, function(self) row.onKnown(self) end)
  row.target = UI.Button(row, L.E_TARGET, 70, function() row.onTarget() end)
  row.note = UI.Label(row, nil, "GameFontDisableSmall")
  row.note:SetWordWrap(false)
  row.remove = UI.Button(row, L.E_REMOVE, 24, function() row.onRemove() end)
  row.remove:SetPoint("RIGHT", 0, 0)
  UI.AcceptItemLinks(row.input, function(id) if row.acceptItem then row.input:SetText(tostring(id)); row.onInput(tostring(id)) end end)
  return row
end

local PARTS = { "sub", "input", "input2", "label2", "here", "known", "target", "note" }

-- Lay out visible parts left to right after the type button.
local function place(row, list)
  for _, p in ipairs(PARTS) do row[p]:Hide() end
  local prev = row.type
  for _, p in ipairs(list) do
    local w = row[p]
    w:ClearAllPoints()
    w:SetPoint("LEFT", prev, "RIGHT", 6, 0)
    if p == "note" then w:SetPoint("RIGHT", row.remove, "LEFT", -6, 0) end
    w:Show()
    prev = w
  end
end

local function addName(entry, name)
  if not name or name == "" then return end
  entry.values = type(entry.values) == "table" and entry.values or {}
  for _, v in ipairs(entry.values) do if v:lower() == name:lower() then return end end
  entry.values[#entry.values + 1] = name
end

local function configure(row, entry, list, index, isTrigger)
  row.type:SetValue(entry.type)
  row.acceptItem = false
  row.onType = function(v) wipe(entry); entry.type = v
    if v == "WINDOW" then entry.window = "AUCTION" elseif v == "TRAINER" then entry.trainer = "ANY" end
    changed(true)
  end
  row.onRemove = function() table.remove(list, index); changed(true) end
  local t = entry.type
  if t == "ZONE" or t == "SUBZONE" or t == "NPC" then
    row.input:SetText(names(entry.values))
    row.onInput = function(text) entry.values = Templates.SplitNames(text); changed() end
    if t == "NPC" then
      row.onTarget = function() addName(entry, UnitName("target")); changed(true) end
      place(row, { "input", "target" })
    else
      row.onHere = function() addName(entry, t == "SUBZONE" and GetSubZoneText() or GetZoneText()); changed(true) end
      row.onKnown = function(anchor)
        local items = {}
        for _, n in ipairs(Store.KnownZones(ns.db)) do items[#items + 1] = { value = n, label = n } end
        UI.ShowPicker(anchor, L.E_KNOWN, items, function(n) addName(entry, n); changed(true) end)
      end
      place(row, { "input", "here", "known" })
    end
  elseif t == "TRAINER_CITY" then
    local cities = ns.Main.TrainerCities()
    row.note:SetText(#cities > 0 and table.concat(cities, ", ") or L.D_TRAINER_CITY)
    place(row, { "note" })
  elseif t == "TRAINER" then
    row.sub.options = options({ "ANY", "CLASS", "PROFESSION" }, "TR_")
    row.sub:SetValue(entry.trainer or "ANY")
    row.onSub = function(v) entry.trainer = v; if v ~= "PROFESSION" then entry.profession = nil end; changed(true) end
    if entry.trainer == "PROFESSION" then
      row.input:SetText(entry.profession or "")
      row.onInput = function(text) entry.profession = text ~= "" and text or nil; changed() end
      place(row, { "sub", "input" })
    else
      place(row, { "sub" })
    end
  elseif t == "WINDOW" then
    row.sub.options = { { value = "AUCTION", label = L.WINDOW_AUCTION }, { value = "MERCHANT", label = L.WINDOW_MERCHANT },
      { value = "BANK", label = L.WINDOW_BANK }, { value = "MAIL", label = L.WINDOW_MAIL } }
    row.sub:SetValue(entry.window or "AUCTION")
    row.onSub = function(v) entry.window = v; changed() end
    place(row, { "sub" })
  elseif t == "PROFESSION_NEAR_CAP" then
    row.input:SetText(entry.profession or "")
    row.onInput = function(text) entry.profession = text ~= "" and text or nil; changed() end
    row.label2:SetText(L.E_WITHIN)
    row.input2:SetText(tostring(entry.within or 5))
    row.onInput2 = function(text) entry.within = tonumber(text) or 5; changed() end
    place(row, { "input", "label2", "input2" })
  elseif t == "ITEM_COUNT_BELOW" then
    row.acceptItem = true
    row.input:SetText(entry.itemID and tostring(entry.itemID) or "")
    local function itemNote()
      local n = entry.itemID and C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(entry.itemID)
      row.note:SetText(n or "")
    end
    row.onInput = function(text) entry.itemID = UI.ItemID(text); itemNote(); changed() end
    row.label2:SetText(L.E_AMOUNT)
    row.input2:SetText(tostring(entry.value or 1))
    row.onInput2 = function(text) entry.value = tonumber(text) or 1; changed() end
    place(row, { "input", "label2", "input2", "note" })
    itemNote()
  elseif t == "LEVEL_AT_LEAST" or t == "LEVEL_BELOW" then
    row.input2:SetText(tostring(entry.value or ""))
    row.onInput2 = function(text) entry.value = tonumber(text); changed() end
    place(row, { "input2" })
  else
    place(row, {})
  end
end

local function build(parent)
  panel = CreateFrame("Frame", nil, parent)
  panel:SetAllPoints(parent)
  scroll, child = UI.Scroll(panel, "RemindMeEditorScroll")
  scroll:SetPoint("TOPLEFT", 0, 0)
  scroll:SetPoint("BOTTOMRIGHT", -UI.SCROLLBAR, 0)

  top.enabled = UI.Check(child, L.E_ENABLED, function(on) current.enabled = on and true or false; changed() end)
  top.enabled:SetPoint("TOPLEFT", 0, -2)
  top.test = UI.Button(child, L.TEST, 60, function() ns.Alert.Add(current) end)
  top.test:SetPoint("TOPRIGHT", -84, -2)
  top.delete = UI.Button(child, L.DELETE, 76, function()
    Store.Remove(ns.Main.Char(), current.id)
    ns.Manager.Select(nil)
  end)
  top.delete:SetPoint("TOPRIGHT", 0, -2)

  top.textLabel = UI.Label(child, L.E_TEXT)
  top.textLabel:SetPoint("TOPLEFT", 0, -30)
  top.text = UI.Input(child, 200, function(text) current.text = text; changed() end)
  top.text:SetPoint("TOPLEFT", 4, -44)
  top.text:SetPoint("RIGHT", child, "RIGHT", -4, 0)

  top.repeatLabel = UI.Label(child, L.E_REPEAT)
  top.repeatLabel:SetPoint("TOPLEFT", 0, -72)
  top["repeat"] = UI.Cycle(child, 170, options(REPEATS, "R_"), function(v)
    current["repeat"] = { mode = v, minutes = v == "cooldown" and 30 or nil }
    changed(true)
  end)
  top["repeat"]:SetPoint("TOPLEFT", 0, -86)
  top.minutes = UI.Input(child, 40, function(text)
    current["repeat"].minutes = tonumber(text) or 30; changed()
  end)
  top.minutes:SetPoint("LEFT", top["repeat"], "RIGHT", 8, 0)
  top.minutesLabel = UI.Label(child, L.E_MINUTES)
  top.minutesLabel:SetPoint("LEFT", top.minutes, "RIGHT", 4, 0)

  top.sound = UI.Check(child, L.E_SOUND, function(on) current.sound = on and true or false end)
  top.sound:SetPoint("TOPLEFT", 0, -112)
  top.flash = UI.Check(child, L.E_FLASH, function(on) current.flash = on and true or false end)
  top.flash:SetPoint("LEFT", top.sound, "RIGHT", 110, 0)

  top.when = ns.Skin.Heading(child, L.E_TRIGGERS, true)
  top.addTrigger = UI.Button(child, L.E_ADD_TRIGGER, 90, function()
    current.triggers[#current.triggers + 1] = { type = "ZONE", values = {} }; changed(true)
  end)
  top.onlyIf = ns.Skin.Heading(child, L.E_CONDITIONS, true)
  top.addCondition = UI.Button(child, L.E_ADD_CONDITION, 100, function()
    current.conditions[#current.conditions + 1] = { type = "LEVEL_AT_LEAST", value = 10 }; changed(true)
  end)
end

local function layoutRows(pool, list, isTrigger, y)
  for i, entry in ipairs(list) do
    local row = pool[i] or newRow(isTrigger)
    pool[i] = row
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", child, "TOPLEFT", 0, y)
    row:SetPoint("RIGHT", child, "RIGHT", -4, 0)
    configure(row, entry, list, i, isTrigger)
    row:Show()
    y = y - ROW_H
  end
  for i = #list + 1, #pool do pool[i]:Hide() end
  return y
end

function Editor.Show(parent, reminder)
  current = reminder
  if not reminder then
    if panel then panel:Hide() end
    return
  end
  if not panel then build(parent) end
  panel:Show()
  top.enabled:SetChecked(reminder.enabled ~= false)
  if not top.text:HasFocus() then top.text:SetText(reminder.text or "") end
  local rep = reminder["repeat"] or {}
  top["repeat"]:SetValue(rep.mode or "every")
  local cooldown = rep.mode == "cooldown"
  top.minutes:SetShown(cooldown); top.minutesLabel:SetShown(cooldown)
  if cooldown then top.minutes:SetText(tostring(rep.minutes or 30)) end
  top.sound:SetChecked(reminder.sound and true or false)
  top.flash:SetChecked(reminder.flash and true or false)

  local y = -142
  top.when:ClearAllPoints(); top.when:SetPoint("TOPLEFT", child, "TOPLEFT", 0, y)
  y = layoutRows(triggerRows, reminder.triggers, true, y - 18)
  top.addTrigger:ClearAllPoints(); top.addTrigger:SetPoint("TOPLEFT", child, "TOPLEFT", 0, y - 2)
  y = y - 34
  top.onlyIf:ClearAllPoints(); top.onlyIf:SetPoint("TOPLEFT", child, "TOPLEFT", 0, y)
  y = layoutRows(conditionRows, reminder.conditions, false, y - 18)
  top.addCondition:ClearAllPoints(); top.addCondition:SetPoint("TOPLEFT", child, "TOPLEFT", 0, y - 2)
  UI.FitChild(scroll, -(y - 30))
end

function Editor.TriggerRow(i) return triggerRows[i] end
function Editor.ConditionRow(i) return conditionRows[i] end
function Editor.Top() return top end

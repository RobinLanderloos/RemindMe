-- The manager window: this character's reminders on the left (tick = on,
-- summary under the text), the editor, template list or template form on
-- the right, and Copy from / options at the bottom.
local addonName, ns = ...
local L, UI, Skin, Store, Templates, Describe = ns.L, ns.UI, ns.Skin, ns.Store, ns.Templates, ns.Describe

local Manager = {}
ns.Manager = Manager

local LIST_W, ROW_H = 230, 38
local frame, listScroll, right
local rows = {}
local selectedID
local mode = "empty" -- "editor" | "templates" | "form" | "empty"
local formKey

local function char() return ns.Main.Char() end

function Manager.Selected()
  return selectedID and Store.Find(char(), selectedID) or nil
end

function Manager.Select(id)
  selectedID = id
  mode = id and "editor" or "empty"
  Manager.Refresh()
end

-- Left list --------------------------------------------------------------

local function listRow(i)
  local r = rows[i]
  if r then return r end
  r = Skin.Row(CreateFrame("Button", nil, listScroll.child), i)
  r:SetHeight(ROW_H - 2)
  r.check = UI.Check(r, "")
  r.check:SetPoint("TOPLEFT", 0, -1)
  r.text = UI.Label(r, nil, "GameFontHighlightSmall")
  r.text:SetPoint("TOPLEFT", 24, -4)
  r.text:SetPoint("RIGHT", -4, 0)
  r.text:SetWordWrap(false)
  r.summary = UI.Label(r, nil, "GameFontDisableSmall")
  r.summary:SetPoint("TOPLEFT", 24, -19)
  r.summary:SetPoint("RIGHT", -4, 0)
  r.summary:SetWordWrap(false)
  r.selected = r:CreateTexture(nil, "BACKGROUND")
  r.selected:SetAllPoints()
  r.selected:SetColorTexture(Skin.accent[1], Skin.accent[2], Skin.accent[3], 0.25)
  rows[i] = r
  return r
end

function Manager.RefreshList()
  if not frame then return end
  local list = char().reminders
  for i, reminder in ipairs(list) do
    local r = listRow(i)
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", listScroll.child, "TOPLEFT", 0, -(i - 1) * ROW_H)
    r:SetPoint("RIGHT", listScroll.child, "RIGHT")
    r.text:SetText(reminder.text ~= "" and reminder.text or "(no text)")
    r.summary:SetText(Describe.Summary(reminder))
    r.check:SetChecked(reminder.enabled ~= false)
    r.check:SetScript("OnClick", function(self) reminder.enabled = self:GetChecked() and true or false end)
    r:SetScript("OnClick", function() Manager.Select(reminder.id) end)
    r.selected:SetShown(reminder.id == selectedID)
    r:Show()
  end
  for i = #list + 1, #rows do rows[i]:Hide() end
  UI.FitChild(listScroll, #list * ROW_H)
  frame.empty:SetShown(#list == 0)
end

-- Right side: template list and template form ------------------------------

local tplButtons = {}
local form = {}

local function showTemplates()
  for i, t in ipairs(Templates.LIST) do
    local b = tplButtons[i]
    if not b then
      b = UI.Button(right, L["TPL_" .. t.key], 300)
      b:SetPoint("TOPLEFT", right, "TOPLEFT", 0, -6 - (i - 1) * 28)
      b:SetPoint("RIGHT", right, "RIGHT", -4, 0)
      b:SetScript("OnClick", function()
        if #t.fields == 0 then
          Manager.Create(t.key, {})
        else
          formKey, mode = t.key, "form"
          form.reset = true
          Manager.Refresh()
        end
      end)
      tplButtons[i] = b
    end
    b:Show()
  end
  form.cancelTpl = form.cancelTpl or UI.Button(right, L.CANCEL, 80, function() Manager.Select(selectedID) end)
  form.cancelTpl:ClearAllPoints()
  form.cancelTpl:SetPoint("TOPLEFT", right, "TOPLEFT", 0, -6 - #Templates.LIST * 28 - 6)
  form.cancelTpl:Show()
end

local function hideTemplates()
  for _, b in ipairs(tplButtons) do b:Hide() end
  if form.cancelTpl then form.cancelTpl:Hide() end
end

local FIELD_ORDER = { "profession", "item", "amount", "place", "npc", "text" }

local function buildForm()
  form.title = UI.Label(right, nil, "GameFontNormal")
  form.title:SetPoint("TOPLEFT", 0, -6)
  form.title:SetPoint("RIGHT", right, "RIGHT", -4, 0)
  form.fields = {}
  local function field(key, label, width)
    local f = { label = UI.Label(right, label), input = UI.Input(right, width) }
    form.fields[key] = f
    return f
  end
  field("profession", L.F_PROFESSION, 160)
  local item = field("item", L.F_ITEM, 160)
  item.input:SetScript("OnTextChanged", function(self)
    local id = UI.ItemID(self:GetText())
    form.itemID = id
    form.itemName = id and C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id) or nil
    item.note:SetText(form.itemName or (id and ("#" .. id)) or "")
  end)
  item.note = UI.Label(right, nil, "GameFontDisableSmall")
  item.note:SetPoint("LEFT", item.input, "RIGHT", 8, 0)
  UI.AcceptItemLinks(item.input, function(id, link) item.input:SetText(link:match("%[(.-)%]") and tostring(id) or tostring(id)) end)
  field("amount", L.F_AMOUNT, 60)
  local placeF = field("place", L.F_PLACE, 200)
  placeF.here = UI.Button(right, L.E_HERE, 80, function()
    local sub = form.subzone:GetChecked()
    placeF.input:SetText((sub and GetSubZoneText() or GetZoneText()) or "")
  end)
  placeF.here:SetPoint("LEFT", placeF.input, "RIGHT", 6, 0)
  placeF.known = UI.Button(right, L.E_KNOWN, 70, function(self)
    local items = {}
    for _, name in ipairs(Store.KnownZones(ns.db)) do items[#items + 1] = { value = name, label = name } end
    UI.ShowPicker(self, L.E_KNOWN, items, function(name)
      local cur = placeF.input:GetText() or ""
      placeF.input:SetText(cur ~= "" and (cur .. ", " .. name) or name)
    end)
  end)
  placeF.known:SetPoint("LEFT", placeF.here, "RIGHT", 4, 0)
  form.subzone = UI.Check(right, L.F_SUBZONE)
  local npcF = field("npc", L.F_NPC, 200)
  npcF.target = UI.Button(right, L.E_TARGET, 80, function()
    local name = UnitName("target")
    if name then npcF.input:SetText(name) end
  end)
  npcF.target:SetPoint("LEFT", npcF.input, "RIGHT", 6, 0)
  field("text", L.F_TEXT, 300)
  form.error = UI.Label(right, nil, "GameFontRedSmall")
  form.create = UI.Button(right, L.CREATE, 90, function()
    local p = {
      profession = form.fields.profession.input:GetText(),
      itemID = form.itemID, itemName = form.itemName,
      amount = form.fields.amount.input:GetText(),
      place = form.fields.place.input:GetText(), subzone = form.subzone:GetChecked(),
      npc = form.fields.npc.input:GetText(),
      text = form.fields.text.input:GetText(),
    }
    Manager.Create(formKey, p)
  end)
  form.back = UI.Button(right, L.BACK, 80, function() mode = "templates"; Manager.Refresh() end)
end

local function showForm()
  if not form.fields then buildForm() end
  local tpl
  for _, t in ipairs(Templates.LIST) do if t.key == formKey then tpl = t end end
  local wanted = {}
  for _, k in ipairs(tpl.fields) do wanted[k] = true end
  if wanted.place or wanted.npc then wanted.text = true end
  form.title:SetText(L["TPL_" .. formKey])
  form.title:Show()
  local y = -30
  for _, key in ipairs(FIELD_ORDER) do
    local f = form.fields[key]
    local on = wanted[key] or false
    f.label:SetShown(on); f.input:SetShown(on)
    if f.here then f.here:SetShown(on); f.known:SetShown(on) end
    if f.target then f.target:SetShown(on) end
    if f.note then f.note:SetShown(on) end
    if form.reset then f.input:SetText(key == "amount" and "1" or "") end
    if on then
      f.label:ClearAllPoints(); f.label:SetPoint("TOPLEFT", right, "TOPLEFT", 0, y)
      f.input:ClearAllPoints(); f.input:SetPoint("TOPLEFT", right, "TOPLEFT", 4, y - 14)
      y = y - 42
      if key == "place" then
        form.subzone:ClearAllPoints(); form.subzone:SetPoint("TOPLEFT", right, "TOPLEFT", 0, y + 4)
        y = y - 22
      end
    end
  end
  form.subzone:SetShown(wanted.place or false)
  if form.reset then form.subzone:SetChecked(false); form.error:SetText(""); form.reset = nil end
  form.error:ClearAllPoints(); form.error:SetPoint("TOPLEFT", right, "TOPLEFT", 0, y)
  form.error:Show()
  form.create:ClearAllPoints(); form.create:SetPoint("TOPLEFT", right, "TOPLEFT", 0, y - 18)
  form.back:ClearAllPoints(); form.back:SetPoint("LEFT", form.create, "RIGHT", 6, 0)
  form.create:Show(); form.back:Show()
end

local function hideForm()
  if not form.fields then return end
  form.title:Hide(); form.subzone:Hide(); form.error:Hide(); form.create:Hide(); form.back:Hide()
  for _, f in pairs(form.fields) do
    f.label:Hide(); f.input:Hide()
    if f.here then f.here:Hide(); f.known:Hide() end
    if f.target then f.target:Hide() end
    if f.note then f.note:Hide() end
  end
end

function Manager.Create(key, params)
  local reminder, err = Templates.Make(key, params)
  if not reminder then
    if form.error then form.error:SetText(err or "") end
    return nil, err
  end
  reminder = Store.Add(char(), reminder)
  Manager.Select(reminder.id)
  return reminder
end

function Manager.NewEmpty()
  local r = Store.Add(char(), { text = "", triggers = { { type = "ZONE", values = {} } } })
  Manager.Select(r.id)
  return r
end

-- Copy from another character -------------------------------------------

function Manager.CopyFrom(key)
  local from = ns.db.characters[key]
  if not from then return end
  local copied = Store.Copy(from, char())
  ns.Main.Say(L.COPIED:format(#copied, key))
  Manager.Refresh()
  return copied
end

local function showCopy(anchor)
  local others = Store.Others(ns.db, ns.Main.CharKey())
  if #others == 0 then return ns.Main.Say(L.NO_OTHERS) end
  local items = {}
  for _, key in ipairs(others) do
    items[#items + 1] = { value = key, label = ("%s (%d)"):format(key, #ns.db.characters[key].reminders) }
  end
  UI.ShowPicker(anchor, L.COPY, items, Manager.CopyFrom)
end

-- Window -----------------------------------------------------------------

local function build()
  frame = UI.Window("RemindMeManager", { title = L.TITLE, width = 680, height = 440,
    minW = 600, minH = 320, maxW = 1200, maxH = 1000 })

  local newBtn = UI.Button(frame, L.NEW, 150, function() mode = "templates"; Manager.Refresh() end)
  newBtn:SetPoint("TOPLEFT", UI.PAD, -28)
  local emptyBtn = UI.Button(frame, L.NEW_EMPTY, 90, function() Manager.NewEmpty() end)
  emptyBtn:SetPoint("LEFT", newBtn, "RIGHT", 4, 0)
  frame.newBtn, frame.emptyBtn = newBtn, emptyBtn

  listScroll = UI.Scroll(frame, "RemindMeManagerList")
  listScroll:SetPoint("TOPLEFT", UI.PAD, -56)
  listScroll:SetPoint("BOTTOMLEFT", UI.PAD, 40)
  listScroll:SetWidth(LIST_W)
  frame.empty = UI.Label(frame, L.LIST_EMPTY, "GameFontDisableSmall")
  frame.empty:SetPoint("TOPLEFT", listScroll, "TOPLEFT", 4, -4)

  right = CreateFrame("Frame", nil, frame)
  right:SetPoint("TOPLEFT", listScroll, "TOPRIGHT", UI.SCROLLBAR + 12, 28)
  right:SetPoint("BOTTOMRIGHT", -UI.PAD, 40)
  frame.right = right
  frame.hint = UI.Label(right, L.NO_SELECTION, "GameFontDisableSmall")
  frame.hint:SetPoint("TOPLEFT", 0, -8)

  local copyBtn = UI.Button(frame, L.COPY, 100, function(self) showCopy(self) end)
  copyBtn:SetPoint("BOTTOMLEFT", UI.PAD, 12)
  frame.copyBtn = copyBtn
  local sound = UI.Check(frame, L.SOUND_OPTION, function(on) ns.db.settings.sound = on and true or false end)
  sound:SetPoint("LEFT", copyBtn, "RIGHT", 12, 0)
  local minimap = UI.Check(frame, L.MINIMAP_OPTION, function() ns.MinimapButton.Toggle() end)
  minimap:SetPoint("LEFT", sound, "RIGHT", 80, 0)
  frame.sound, frame.minimap = sound, minimap

  frame:SetScript("OnShow", function() Manager.Refresh() end)
  frame:SetScript("OnSizeChanged", function() if frame:IsShown() then Manager.Refresh() end end)
  UI.RestoreGeometry(frame)
end

function Manager.Refresh()
  if not frame or not frame:IsShown() then return end
  if selectedID and not Store.Find(char(), selectedID) then selectedID = nil end
  if mode == "editor" and not selectedID then mode = "empty" end
  frame.sound:SetChecked(ns.db.settings.sound)
  frame.minimap:SetChecked(not ns.db.settings.minimap.hide)
  Manager.RefreshList()
  frame.hint:SetShown(mode == "empty")
  if mode == "templates" then showTemplates() else hideTemplates() end
  if mode == "form" then showForm() else hideForm() end
  ns.Editor.Show(right, mode == "editor" and Manager.Selected() or nil)
end

function Manager.Toggle()
  if not frame then build() end
  frame:SetShown(not frame:IsShown())
end

function Manager.Frame() return frame end
function Manager.Mode() return mode end
function Manager.Form() return form end
function Manager.Row(i) return rows[i] end

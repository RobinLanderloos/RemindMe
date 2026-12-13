-- Small widget helpers on top of the shared stock-UI Skin: windows that
-- move, resize (by hand, see the wow-forever-addon skill) and remember their
-- geometry; scroll areas; buttons, inputs, ticks (no dropdowns: none
-- verified on Forever), one shared searchable pick list and the select /
-- pick buttons / picked-name lists built on it.
local addonName, ns = ...
local Skin = ns.Skin

local UI = {}
ns.UI = UI

UI.SCROLLBAR = 22
UI.PAD = 10

local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end

function UI.SaveGeometry(frame)
  if not ns.db or not frame.geometryKey then return end
  local point, _, relPoint, x, y = frame:GetPoint()
  ns.db.windows[frame.geometryKey] = { point = point, relPoint = relPoint, x = x, y = y,
    width = frame:GetWidth(), height = frame:GetHeight() }
end

function UI.RestoreGeometry(frame)
  local g = ns.db and ns.db.windows[frame.geometryKey]
  local b = frame.bounds
  frame:ClearAllPoints()
  if type(g) == "table" and g.point then
    frame:SetPoint(g.point, UIParent, g.relPoint or g.point, tonumber(g.x) or 0, tonumber(g.y) or 0)
  else
    frame:SetPoint(b.point or "CENTER", UIParent, b.point or "CENTER", b.x or 0, b.y or 0)
  end
  local w = type(g) == "table" and tonumber(g.width) or b.width
  local h = type(g) == "table" and tonumber(g.height) or b.height
  frame:SetSize(clamp(w, b.minW, b.maxW), clamp(h, b.minH, b.maxH))
end

-- opts: title, width, height, minW, minH, maxW, maxH, point, x, y
function UI.Window(name, opts)
  local frame = Skin.Create("Frame", name, UIParent, Skin.TEMPLATES.Window)
  Skin.Window(frame)
  frame.TitleText:SetText(opts.title or addonName)
  frame.geometryKey = name
  frame.bounds = opts
  frame:SetFrameStrata(opts.strata or "DIALOG")
  frame:SetToplevel(true)
  frame:SetMovable(true)
  frame:SetResizable(true)
  if frame.SetResizeBounds then frame:SetResizeBounds(opts.minW, opts.minH, opts.maxW, opts.maxH) end
  frame:SetClampedToScreen(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
  frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    UI.SaveGeometry(self)
  end)
  frame:SetSize(opts.width, opts.height)
  frame:SetPoint("CENTER")
  frame:Hide()
  tinsert(UISpecialFrames, name)

  -- Bottom-right grip, sized by hand (StartSizing doubled heights).
  local grip = Skin.Grip(CreateFrame("Button", nil, frame))
  grip:SetPoint("BOTTOMRIGHT", -3, 3)
  if grip.SetFrameLevel and frame.GetFrameLevel then grip:SetFrameLevel((frame:GetFrameLevel() or 0) + 10) end
  grip:SetScript("OnMouseDown", function()
    local left, top = frame:GetLeft(), frame:GetTop()
    if left and top then
      frame:ClearAllPoints()
      frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
    end
    local scale = frame:GetEffectiveScale() or 1
    local startX, startY = GetCursorPosition()
    local startW, startH = frame:GetWidth(), frame:GetHeight()
    grip:SetScript("OnUpdate", function()
      local x, y = GetCursorPosition()
      frame:SetSize(clamp(startW + (x - startX) / scale, opts.minW, opts.maxW),
        clamp(startH + (startY - y) / scale, opts.minH, opts.maxH))
    end)
  end)
  grip:SetScript("OnMouseUp", function()
    grip:SetScript("OnUpdate", nil)
    UI.SaveGeometry(frame)
  end)
  frame.grip = grip
  return frame
end

-- A scroll area filling `parent` between the given insets; returns the
-- scroll frame and its child. Call UI.FitChild(scroll, height) after drawing.
function UI.Scroll(parent, name)
  local scroll = CreateFrame("ScrollFrame", name, parent, "UIPanelScrollFrameTemplate")
  local child = CreateFrame("Frame", nil, scroll)
  child:SetSize(1, 1)
  scroll:SetScrollChild(child)
  scroll:SetScript("OnSizeChanged", function(self, w)
    if w and w > 0 then child:SetWidth(w) end
  end)
  scroll.child = child
  return scroll, child
end

function UI.FitChild(scroll, height)
  local w = scroll:GetWidth()
  if w and w > 0 then scroll.child:SetWidth(w) end
  scroll.child:SetHeight(math.max(1, height))
end

function UI.Label(parent, text, font)
  local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
  fs:SetJustifyH("LEFT")
  if text then fs:SetText(text) end
  return fs
end

function UI.Button(parent, text, width, onClick)
  local b = Skin.Button(Skin.Create("Button", nil, parent, Skin.TEMPLATES.Button))
  b:SetSize(width or 80, 22)
  b:SetText(text)
  if onClick then b:SetScript("OnClick", onClick) end
  return b
end

-- Text box; onChange(text) runs on the player's own typing only.
function UI.Input(parent, width, onChange)
  local eb = Skin.Input(Skin.Create("EditBox", nil, parent, Skin.TEMPLATES.Input))
  eb:SetSize(width or 120, 20)
  eb:SetAutoFocus(false)
  eb:SetScript("OnTextChanged", function(self, userInput)
    if userInput and onChange then onChange(self:GetText()) end
  end)
  eb:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  return eb
end

function UI.Check(parent, text, onClick)
  local cb = Skin.Check(Skin.Create("CheckButton", nil, parent, Skin.TEMPLATES.Check), 22)
  cb.Text:SetText(text or "")
  cb.Text:SetFontObject("GameFontHighlightSmall")
  if onClick then cb:SetScript("OnClick", function(self) onClick(self:GetChecked()) end) end
  return cb
end

-- A button that shows its value and picks a new one from the shared pick
-- list (ADR 0009: lists, not clicking through options).
-- options = { { value, label } }; onChange(value) after a pick.
function UI.Select(parent, width, title, options, onChange)
  local b = UI.Button(parent, "", width)
  b.options, b.title = options, title
  function b:SetValue(value)
    self.value = value
    for _, o in ipairs(self.options) do
      if o.value == value then self:SetText(o.label); return end
    end
    self:SetText(self.options[1] and self.options[1].label or "?")
  end
  b:SetScript("OnClick", function(self)
    UI.ShowPicker(self, self.title, self.options, function(v)
      self:SetValue(v)
      if onChange then onChange(self.value) end
    end)
  end)
  return b
end

-- One shared pick list (ADR 0009): a searchable, resizable window next to
-- `anchor` listing items = { { value, label, detail } }; the search matches
-- label or detail. onPick(value) then closes. Long lists show the first
-- PICK_MAX matches; typing narrows them.
local PICK_ROW, PICK_MAX = 18, 200
local picker
local drawPicker

local function buildPicker()
  picker = UI.Window("RemindMePicker", { title = "", width = 260, height = 320,
    minW = 200, minH = 180, maxW = 600, maxH = 900, strata = "FULLSCREEN_DIALOG" })
  picker.search = UI.Input(picker, 100, function()
    picker.scroll:SetVerticalScroll(0)
    drawPicker()
  end)
  picker.search:SetPoint("TOPLEFT", 16, -30)
  picker.search:SetPoint("RIGHT", picker, "RIGHT", -12, 0)
  picker.search:SetScript("OnEscapePressed", function(self)
    if self:GetText() ~= "" then self:SetText(""); drawPicker() else self:ClearFocus(); picker:Hide() end
  end)
  local scroll = UI.Scroll(picker, "RemindMePickerScroll")
  scroll:SetPoint("TOPLEFT", 10, -56)
  scroll:SetPoint("BOTTOMRIGHT", -10 - UI.SCROLLBAR, 14)
  picker.scroll = scroll
  picker.more = UI.Label(picker, nil, "GameFontDisableSmall")
  picker.rows = {}
  picker:SetScript("OnSizeChanged", function() if picker:IsShown() then drawPicker() end end)
end

function drawPicker()
  local items = picker.items or {}
  local found, total = ns.Lists.Filter(items, picker.search:GetText(), PICK_MAX)
  local child = picker.scroll.child
  for i, item in ipairs(found) do
    local row = picker.rows[i]
    if not row then
      row = Skin.Row(CreateFrame("Button", nil, child), i)
      row:SetHeight(PICK_ROW)
      row.text = UI.Label(row, nil)
      row.text:SetPoint("LEFT", 4, 0)
      row.detail = UI.Label(row, nil, "GameFontDisableSmall")
      row.detail:SetPoint("LEFT", row.text, "RIGHT", 6, 0)
      row.detail:SetPoint("RIGHT", -4, 0)
      row.detail:SetWordWrap(false)
      picker.rows[i] = row
    end
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -(i - 1) * PICK_ROW)
    row:SetPoint("RIGHT", child, "RIGHT")
    row.text:SetText(item.label)
    row.detail:SetText(item.detail or "")
    row:SetScript("OnClick", function()
      picker:Hide()
      picker.onPick(item.value)
    end)
    row:Show()
  end
  for i = #found + 1, #picker.rows do picker.rows[i]:Hide() end
  local height = #found * PICK_ROW
  local note
  if total > #found then note = ns.L.PICK_MORE:format(total - #found)
  elseif #items == 0 then note = picker.emptyText or ns.L.PICK_EMPTY
  elseif total == 0 then note = ns.L.PICK_NONE end
  if picker.loading then note = note and (note .. " " .. ns.L.PICK_LOADING) or ns.L.PICK_LOADING end
  picker.more:SetText(note or "")
  picker.more:ClearAllPoints()
  picker.more:SetPoint("TOPLEFT", child, "TOPLEFT", 4, -height - 4)
  picker.more:SetShown(note ~= nil)
  UI.FitChild(picker.scroll, height + (note and 24 or 0))
end

-- opts.empty: text when there is nothing to pick yet; opts.loading: more
-- items are on the way (UI.SetPickerItems brings them).
function UI.ShowPicker(anchor, title, items, onPick, opts)
  if not picker then buildPicker() end
  picker.TitleText:SetText(title or "")
  picker.title, picker.items, picker.onPick = title, items, onPick
  picker.emptyText = opts and opts.empty
  picker.loading = opts and opts.loading
  UI.RestoreGeometry(picker)
  picker:ClearAllPoints()
  picker:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
  picker.search:SetText("")
  picker.scroll:SetVerticalScroll(0)
  picker:Show()
  drawPicker()
  picker.search:SetFocus()
  return picker
end

-- New items for the open pick list titled `title` (a list that finished loading).
function UI.SetPickerItems(title, items)
  if picker and picker:IsShown() and picker.title == title then
    picker.items, picker.loading = items, nil
    drawPicker()
  end
end

-- Add a name to a list unless it's there already (any case).
function UI.AddName(list, name)
  if type(name) ~= "string" or name == "" then return false end
  for _, v in ipairs(list) do if v:lower() == name:lower() then return false end end
  list[#list + 1] = name
  return true
end

-- Pick one of `list` to remove; onRemoved() after.
function UI.PickRemove(anchor, list, onRemoved)
  local items = {}
  for i, v in ipairs(list) do items[#items + 1] = { value = i, label = v } end
  UI.ShowPicker(anchor, ns.L.REMOVE_TITLE, items, function(i)
    table.remove(list, i)
    onRemoved()
  end)
end

-- Picked names shown as text, never typed: :SetNames(list) / .names.
function UI.Names(parent, width)
  local fs = UI.Label(parent, nil, "GameFontHighlightSmall")
  fs:SetWidth(width)
  fs:SetHeight(20)
  fs:SetWordWrap(false)
  function fs:SetNames(list)
    self.names = list
    self:SetText(#list > 0 and table.concat(list, ", ") or ns.L.E_NONE_PICKED)
  end
  fs:SetNames({})
  return fs
end

-- A button that shows its value and picks a new one from a list (ADR 0009:
-- lists over typing). items(current) returns { { value, label } }; the
-- value "" means none/any and is stored as nil. emptyLabel shows for nil.
function UI.Choice(parent, width, title, items, onChange, emptyLabel)
  local b = UI.Button(parent, "", width)
  b.emptyLabel = emptyLabel
  function b:SetValue(value)
    self.value = value ~= "" and value or nil
    self:SetText(self.value or self.emptyLabel or "?")
  end
  b:SetScript("OnClick", function(self)
    UI.ShowPicker(self, title, items(self.value), function(v)
      self:SetValue(v)
      if onChange then onChange(self.value) end
    end)
  end)
  b:SetValue(nil)
  return b
end

-- Item ID from a link ("|Hitem:4306:...") or a plain number.
function UI.ItemID(text)
  if type(text) ~= "string" then return nil end
  return tonumber(text:match("item:(%d+)") or text:match("^%s*(%d+)%s*$"))
end

-- Shift-clicking an item while one of our item boxes has focus puts the
-- link's item into that box (the game sends links to the chat box otherwise).
local itemBoxes = {}
function UI.AcceptItemLinks(eb, onItem)
  itemBoxes[eb] = onItem
end
if hooksecurefunc and ChatEdit_InsertLink then
  hooksecurefunc("ChatEdit_InsertLink", function(link)
    for eb, onItem in pairs(itemBoxes) do
      if eb:HasFocus() and type(link) == "string" then
        local id = UI.ItemID(link)
        if id then onItem(id, link) end
      end
    end
  end)
end

-- Small widget helpers on top of the shared stock-UI Skin: windows that
-- move, resize (by hand, see the wow-forever-addon skill) and remember their
-- geometry; scroll areas; buttons, inputs, ticks, cycle buttons (no
-- dropdowns: none verified on Forever) and one shared pick list.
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

-- A button that steps through options = { { value, label } } on click
-- (right-click steps back). onChange(value) after each step.
function UI.Cycle(parent, width, options, onChange)
  local b = UI.Button(parent, "", width)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b.options = options
  function b:SetValue(value)
    self.value = value
    for _, o in ipairs(self.options) do
      if o.value == value then self:SetText(o.label); return end
    end
    self:SetText(self.options[1] and self.options[1].label or "?")
  end
  b:SetScript("OnClick", function(self, mouse)
    local n, at = #self.options, 1
    for i, o in ipairs(self.options) do if o.value == self.value then at = i end end
    at = mouse == "RightButton" and ((at - 2) % n + 1) or (at % n + 1)
    self:SetValue(self.options[at].value)
    if onChange then onChange(self.value) end
  end)
  return b
end

-- One shared pick list: a small scrolling window next to `anchor` listing
-- items = { { value, label } }; onPick(value) then closes.
local picker
local function buildPicker()
  picker = Skin.Create("Frame", "RemindMePicker", UIParent, Skin.TEMPLATES.Window)
  Skin.Window(picker)
  picker:SetSize(220, 260)
  picker:SetFrameStrata("FULLSCREEN_DIALOG")
  picker:EnableMouse(true)
  picker:Hide()
  tinsert(UISpecialFrames, "RemindMePicker")
  local scroll = UI.Scroll(picker, "RemindMePickerScroll")
  scroll:SetPoint("TOPLEFT", 10, -28)
  scroll:SetPoint("BOTTOMRIGHT", -10 - UI.SCROLLBAR, 10)
  picker.scroll = scroll
  picker.rows = {}
end

function UI.ShowPicker(anchor, title, items, onPick)
  if not picker then buildPicker() end
  picker.TitleText:SetText(title or "")
  local child = picker.scroll.child
  for i, item in ipairs(items) do
    local row = picker.rows[i]
    if not row then
      row = Skin.Row(CreateFrame("Button", nil, child), i)
      row:SetHeight(18)
      row.text = UI.Label(row, nil)
      row.text:SetPoint("LEFT", 4, 0)
      row.text:SetPoint("RIGHT", -4, 0)
      picker.rows[i] = row
    end
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -(i - 1) * 18)
    row:SetPoint("RIGHT", child, "RIGHT")
    row.text:SetText(item.label)
    row:SetScript("OnClick", function()
      picker:Hide()
      onPick(item.value)
    end)
    row:Show()
  end
  for i = #items + 1, #picker.rows do picker.rows[i]:Hide() end
  UI.FitChild(picker.scroll, #items * 18)
  picker:ClearAllPoints()
  picker:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
  picker:Show()
  return picker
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

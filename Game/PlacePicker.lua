-- The "Known…" place picker: a search box over a folding tree of
-- continents > zones (> subzones). Only zones are picked, or only subzones
-- when the trigger is a subzone trigger. Rows come from Store.PlaceRows.
local addonName, ns = ...
local L, UI, Store = ns.L, ns.UI, ns.Store

local PlacePicker = {}
ns.PlacePicker = PlacePicker

local ROW = 18
local INDENT = 14
local frame, state

local function label(row)
  local name = row.name ~= "" and row.name or L.PLACES_OTHER
  if row.key then name = (row.open and "- " or "+ ") .. name end
  return name
end

local function draw()
  local rows = Store.PlaceRows(ns.db, { subzones = state.subzones, filter = frame.search:GetText(), open = state.open })
  local child = frame.scroll.child
  for i, r in ipairs(rows) do
    local b = frame.rows[i]
    if not b then
      b = ns.Skin.Row(CreateFrame("Button", nil, child), i)
      b:SetHeight(ROW)
      b.text = UI.Label(b, nil)
      b.text:SetPoint("RIGHT", -4, 0)
      frame.rows[i] = b
    end
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -(i - 1) * ROW)
    b:SetPoint("RIGHT", child, "RIGHT")
    b.text:ClearAllPoints()
    b.text:SetPoint("LEFT", 4 + r.depth * INDENT, 0)
    b.text:SetPoint("RIGHT", -4, 0)
    b.text:SetFontObject(r.pick and "GameFontHighlightSmall" or "GameFontNormalSmall")
    b.text:SetText(label(r))
    b.row = r
    b:SetScript("OnClick", function(self)
      local row = self.row
      if row.pick then
        frame:Hide()
        state.onPick(row.pick)
      elseif row.key and frame.search:GetText() == "" then
        state.open[row.key] = not row.open or nil
        draw()
      end
    end)
    b:Show()
  end
  for i = #rows + 1, #frame.rows do frame.rows[i]:Hide() end
  frame.empty:SetShown(#rows == 0)
  UI.FitChild(frame.scroll, #rows * ROW)
end

local function build()
  frame = UI.Window("RemindMePlaces", { title = L.E_KNOWN, width = 280, height = 380,
    minW = 220, minH = 200, maxW = 520, maxH = 800, strata = "FULLSCREEN_DIALOG" })
  frame.search = UI.Input(frame, 100, function()
    frame.scroll:SetVerticalScroll(0)
    draw()
  end)
  frame.search:SetPoint("TOPLEFT", 16, -30)
  frame.search:SetPoint("RIGHT", frame, "RIGHT", -12, 0)
  frame.search:SetScript("OnEscapePressed", function(self)
    if self:GetText() ~= "" then self:SetText(""); draw() else self:ClearFocus() end
  end)
  local scroll = UI.Scroll(frame, "RemindMePlacesScroll")
  scroll:SetPoint("TOPLEFT", 10, -56)
  scroll:SetPoint("BOTTOMRIGHT", -10 - UI.SCROLLBAR, 14)
  frame.scroll = scroll
  frame.empty = UI.Label(frame, L.PLACES_NONE, "GameFontDisableSmall")
  frame.empty:SetPoint("TOPLEFT", scroll, "TOPLEFT", 4, -4)
  frame.rows = {}
  frame:SetScript("OnSizeChanged", function() if frame:IsShown() then draw() end end)
end

-- subzones: pick subzones instead of zones. onPick(name).
function PlacePicker.Show(anchor, subzones, onPick)
  if not frame then build() end
  local continent = ns.Main.Continent() or ""
  local zone = GetZoneText() or ""
  state = { subzones = subzones, onPick = onPick,
    open = { ["c:" .. continent] = true, ["z:" .. continent .. ":" .. zone] = true } }
  frame.TitleText:SetText(subzones and L.PLACES_SUBZONE or L.PLACES_ZONE)
  UI.RestoreGeometry(frame)
  frame:ClearAllPoints()
  frame:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
  frame.search:SetText("")
  frame.scroll:SetVerticalScroll(0)
  frame:Show()
  draw()
  frame.search:SetFocus()
  return frame
end

function PlacePicker.Frame() return frame end

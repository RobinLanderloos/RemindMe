-- The "Known…" place picker: a search box over a folding tree of
-- continents > zones > subzones; zones and subzones are both picked (a
-- place trigger matches either). Rows come from Store.PlaceRows.
local addonName, ns = ...
local L, UI, Store = ns.L, ns.UI, ns.Store

local PlacePicker = {}
ns.PlacePicker = PlacePicker

local ROW = 18
local INDENT = 14
local frame, state
local draw

local function pick(row)
  frame:Hide()
  state.onPick(row.pick)
end

local function toggle(row)
  if not row.key or frame.search:GetText() ~= "" then return end
  state.open[row.key] = not row.open or nil
  draw()
end

-- One row: a +/- fold button (continents, zones with subzones) and a name
-- that picks it (zones and subzones) or folds it (continents).
local function makeRow(i)
  local b = ns.Skin.Row(CreateFrame("Button", nil, frame.scroll.child), i)
  b:SetHeight(ROW)
  b.fold = CreateFrame("Button", nil, b)
  b.fold:SetSize(ROW, ROW)
  b.fold.text = UI.Label(b.fold, nil, "GameFontNormalSmall")
  b.fold.text:SetPoint("CENTER")
  b.fold:SetScript("OnClick", function() toggle(b.row) end)
  b.text = UI.Label(b, nil)
  b:SetScript("OnClick", function(self)
    if self.row.pick then pick(self.row) else toggle(self.row) end
  end)
  return b
end

function draw()
  local rows = Store.PlaceRows(ns.db, { filter = frame.search:GetText(), open = state.open })
  local child = frame.scroll.child
  for i, r in ipairs(rows) do
    local b = frame.rows[i] or makeRow(i)
    frame.rows[i] = b
    b.row = r
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -(i - 1) * ROW)
    b:SetPoint("RIGHT", child, "RIGHT")
    local x = 2 + r.depth * INDENT
    b.fold:ClearAllPoints()
    b.fold:SetPoint("LEFT", x, 0)
    b.fold.text:SetText(r.key and (r.open and "-" or "+") or "")
    b.fold:SetShown(r.key ~= nil)
    b.text:ClearAllPoints()
    b.text:SetPoint("LEFT", x + ROW, 0)
    b.text:SetPoint("RIGHT", -4, 0)
    b.text:SetFontObject(r.kind == "continent" and "GameFontNormalSmall" or "GameFontHighlightSmall")
    b.text:SetText(r.name ~= "" and r.name or L.PLACES_OTHER)
    b:Show()
  end
  for i = #rows + 1, #frame.rows do frame.rows[i]:Hide() end
  frame.empty:SetShown(#rows == 0)
  UI.FitChild(frame.scroll, #rows * ROW)
end

local function build()
  frame = UI.Window("RemindMePlaces", { title = L.PLACES_TITLE, width = 280, height = 380,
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

-- onPick(name) with a zone or subzone name.
function PlacePicker.Show(anchor, onPick)
  if not frame then build() end
  local continent = ns.Main.Continent() or ""
  local zone = GetZoneText() or ""
  state = { onPick = onPick,
    open = { ["c:" .. continent] = true, ["z:" .. continent .. ":" .. zone] = true } }
  frame.TitleText:SetText(L.PLACES_TITLE)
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

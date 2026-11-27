-- The Reminders window: one row per fired reminder with Done and Not now;
-- opens when something fires, closes when the last row is gone. Optional
-- sound and screen flash per reminder; a chat line always (ADR 0005, PRD).
local addonName, ns = ...
local L, UI, Rules, Skin = ns.L, ns.UI, ns.Rules, ns.Skin

local Alert = {}
ns.Alert = Alert

local ROW_H = 44
local frame, scroll
local shown = {} -- reminders on screen, in order
local rows = {}

local function char() return ns.Main.Char() end

local function remove(reminder)
  for i, r in ipairs(shown) do
    if r == reminder then table.remove(shown, i) break end
  end
  Alert.Refresh()
end

local function build()
  frame = UI.Window("RemindMeAlert", { title = L.ALERT_TITLE, width = 340, height = 160,
    minW = 260, minH = 110, maxW = 700, maxH = 600, point = "TOP", x = 0, y = -140 })
  scroll = UI.Scroll(frame, "RemindMeAlertScroll")
  scroll:SetPoint("TOPLEFT", UI.PAD, -30)
  scroll:SetPoint("BOTTOMRIGHT", -UI.PAD - UI.SCROLLBAR, 22)
  frame:SetScript("OnSizeChanged", function() Alert.Refresh() end)
  frame:SetScript("OnHide", function()
    -- Closing the window is "seen": rows go, nothing is marked.
    shown = {}
  end)
  UI.RestoreGeometry(frame)
end

local function row(i)
  local r = rows[i]
  if r then return r end
  r = Skin.Row(CreateFrame("Frame", nil, scroll.child), i)
  r:SetHeight(ROW_H - 4)
  r.text = UI.Label(r, nil, "GameFontHighlight")
  r.text:SetPoint("TOPLEFT", 4, -4)
  r.text:SetPoint("RIGHT", r, "RIGHT", -4, 0)
  r.text:SetWordWrap(false)
  r.note = UI.Label(r, nil, "GameFontDisableSmall")
  r.note:SetPoint("BOTTOMLEFT", 4, 5)
  r.done = UI.Button(r, L.DONE, 60)
  r.done:SetPoint("BOTTOMRIGHT", -2, 2)
  r.notNow = UI.Button(r, L.NOT_NOW, 70)
  r.notNow:SetPoint("RIGHT", r.done, "LEFT", -4, 0)
  rows[i] = r
  return r
end

function Alert.Refresh()
  if not frame then return end
  if #shown == 0 then
    if frame:IsShown() then frame:Hide() end
    return
  end
  local counts = ns.Main.ItemCounts()
  for i, reminder in ipairs(shown) do
    local r = row(i)
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", scroll.child, "TOPLEFT", 0, -(i - 1) * ROW_H)
    r:SetPoint("RIGHT", scroll.child, "RIGHT")
    r.text:SetText(reminder.text ~= "" and reminder.text or ns.Describe.Summary(reminder))
    r.note:SetText(ns.Describe.Progress(reminder, counts) or ns.Describe.Repeat(reminder))
    r.done:SetScript("OnClick", function()
      Rules.Done(char().state, reminder)
      remove(reminder)
    end)
    r.notNow:SetScript("OnClick", function()
      Rules.NotNow(char().state, reminder)
      remove(reminder)
    end)
    r:Show()
  end
  for i = #shown + 1, #rows do rows[i]:Hide() end
  UI.FitChild(scroll, #shown * ROW_H)
end

local function flash(text)
  if RaidNotice_AddMessage and RaidWarningFrame then
    local ok = pcall(RaidNotice_AddMessage, RaidWarningFrame, text,
      ChatTypeInfo and ChatTypeInfo.RAID_WARNING or { r = 1, g = 0.8, b = 0.2 })
    if ok then return end
  end
  if UIErrorsFrame then UIErrorsFrame:AddMessage(text, 1, 0.82, 0) end
end

function Alert.Add(reminder)
  if not frame then build() end
  local text = reminder.text ~= "" and reminder.text or ns.Describe.Summary(reminder)
  ns.Main.Say(text)
  if reminder.flash then flash(text) end
  if reminder.sound and ns.db.settings.sound and PlaySound then
    pcall(PlaySound, SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959, "Master")
  end
  for _, r in ipairs(shown) do
    if r == reminder then Alert.Refresh() return end
  end
  shown[#shown + 1] = reminder
  if not frame:IsShown() then frame:Show() end
  Alert.Refresh()
end

-- For tests and the manager: what is on screen.
function Alert.Shown() return shown end
function Alert.Row(i) return rows[i] end
function Alert.Frame() return frame end

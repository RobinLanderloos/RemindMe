# Advanced editor: triggers, conditions, repeat, text, sound, flash

Type: AFK

## Parent

docs/prd/remindme-v1.md

## State

Completed (outside the game; in-game checks in 008)

## What to build

Editor pane for the selected reminder: text, list of triggers with + Add / remove, list of conditions with + Add / remove, Repeat (cycle button + minutes), sound and flash ticks. Type choices are cycle buttons (no dropdowns). Zone fields accept typing, "Use where I am" and a "Known…" picker from `RemindMeDB.places`: a search box over continents > zones (> subzones for subzone triggers). Zones come from the world map (`C_Map`) and visits; subzones from visits.

## Acceptance criteria

- [x] Every trigger and condition type can be added, edited and removed
- [x] Changes save immediately and show in the list summary
- [x] Editor scrolls when the trigger/condition lists grow

## Blocked by

003

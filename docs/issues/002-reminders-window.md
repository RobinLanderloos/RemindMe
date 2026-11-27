# Reminders window with Done / Not now, sound, flash, combat hold

Type: AFK

## Parent

docs/prd/remindme-v1.md

## State

Completed (outside the game; in-game checks in 008)

## What to build

The alert side: one stock-UI Reminders window listing fired reminders (one row each, Done and Not now), opening when something fires and closing when the last row is gone. Optional sound and mid-screen flash per reminder; a chat line always. Reminders that fire in combat queue until `PLAYER_REGEN_ENABLED`. The window scrolls, resizes and remembers size and position.

## Acceptance criteria

- [x] Rows for every due reminder; firing the same reminder twice doesn't duplicate its row
- [x] Done marks untilDone reminders done; Not now snoozes for the session; both remove the row
- [x] Sound (if the reminder and the global setting allow) and flash when set
- [x] Combat hold verified in the smoke test
- [x] Scroll, resize grip, saved geometry, Escape closes

## Blocked by

001

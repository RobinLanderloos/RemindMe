# Manager window: list, toggle, delete, minimap button, options

Type: AFK

## Parent

docs/prd/remindme-v1.md

## State

Completed (outside the game; in-game checks in 008)

## What to build

The manager window opened by `/remindme` and a minimap button: this character's reminders with on/off ticks and a summary line each, Delete, and options (sound on/off, minimap button on/off). Scrolls, resizes, remembers geometry.

## Acceptance criteria

- [x] `/remindme` toggles the manager; minimap button left-click toggles it, drag moves it
- [x] Each row: tick (enabled), text, one-line summary of triggers and conditions (Core `Describe`)
- [x] Delete removes the reminder and its state
- [x] Sound and minimap options saved account-wide

## Blocked by

001

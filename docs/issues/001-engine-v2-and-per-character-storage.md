# Engine v2 and per-character storage (tracer bullet)

Type: AFK

## Parent

docs/prd/remindme-v1.md

## State

Completed (outside the game; in-game checks in 008)

## What to build

Rework the scaffold to the agreed model end to end: per-character lists in `RemindMeDB.characters`, several triggers per reminder (any fires), the new trigger types (ZONE, SUBZONE, TRAINER_CITY, TRAINER, NPC, WINDOW, LEVEL_UP, LOGIN), entering semantics, repeat with Done / Not now state. Remove starter presets. Fired reminders still print to chat (window comes in 002). `/remindme add <text>` makes a quick zone reminder for the current zone so the slice is usable.

## Acceptance criteria

- [x] `Rules.Matches` fires on any trigger, all conditions; unknown types never match
- [x] Zone/subzone/trainer-city triggers fire only when arriving from outside (prevZone/prevSubzone in facts); /reload records the place without firing; login counts
- [x] Repeat modes every/session/cooldown(minutes)/untilDone; `Rules.Done` and `Rules.NotNow` (session snooze)
- [x] `Store` creates the character's entry, normalizes reminders, assigns ids; lists start empty
- [x] Unit and smoke tests pass

## Blocked by

None - can start immediately

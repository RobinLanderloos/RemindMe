# Copy reminders from another character

Type: AFK

## Parent

docs/prd/remindme-v1.md

## State

Open

## What to build

"Copy from…" in the manager: cycle through other characters that have reminders, then copy all or the selected one. Copies get new ids and fresh state.

## Acceptance criteria

- [ ] `Store.Copy(from, to, ids)` unit tested (new ids, no shared tables)
- [ ] Manager button works in the smoke test

## Blocked by

003

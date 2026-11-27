# Templates: create a reminder in a few clicks

Type: AFK

## Parent

docs/prd/remindme-v1.md

## State

Completed (outside the game; in-game checks in 008)

## What to build

"New from template" in the manager, one template per trigger: enter a zone/subzone ("Where I am", "Known…"), enter a city with my class trainer, talk to an NPC ("My target"), a trainer window opens (any / class / profession), a window opens (AH, vendor, bank, mail), level up, log in. Each asks for the trigger's details and a message, fills an ordinary rule (ADR 0002) with Repeat once per session (level up: every time), and opens it in the editor, where conditions are added.

Changed on 2026-11-27 from five specific templates (class spells, profession, shopping list…) at the user's request: templates should be "Do X when entering a zone", not fixed cases.

## Acceptance criteria

- [x] Core `Templates.Make(kind, params)` produces valid rules; unit tested per template
- [x] A shopping list = window template + item condition; row shows "have/need in bags" and stops once enough is carried
- [x] "Where I am" and "My target" fill the fields

## Blocked by

003

# Templates: create a reminder in a few clicks

Type: AFK

## Parent

docs/prd/remindme-v1.md

## State

Completed (outside the game; in-game checks in 008)

## What to build

"New from template" in the manager: class spells in a trainer city; profession near cap (trainer city or profession trainer); shopping list at the AH (item by ID, link or shift-click, amount); message on entering a zone/subzone ("Use where I am"); message when talking to an NPC ("Use my target"). Each template fills an ordinary rule (ADR 0002) with its default Repeat (ADR 0005), then opens it in the editor.

## Acceptance criteria

- [x] Core `Templates.Make(kind, params)` produces valid rules; unit tested per template
- [x] Shopping row text shows "have/need in bags"; the reminder stops once enough is carried
- [x] "Use where I am" and "Use my target" fill the fields

## Blocked by

003

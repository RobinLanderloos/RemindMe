# Trainer cities: researched table plus learning

Type: AFK

## Parent

docs/prd/remindme-v1.md

## State

In progress: `/remindme research` and learning are built; the table is empty until the research has been run in the client and pasted in.

## What to build

`Core/TrainerCities.lua` with class + faction → cities, from research (Questie's NPC data or a Chrome session), not memory (ADR 0003). Learning: opening a class trainer adds the current zone to the character's `trainerZones` and resets `lastClassTrainLevel`. `TRAINER` trigger tells class/profession trainers apart.

## Acceptance criteria

- [ ] Table source documented in the file header
- [x] `TrainerCities.For(class, faction, learned)` = table ∪ learned; unit tested
- [x] Trainer kind detection guarded (`IsTradeskillTrainer` may be missing)

## Blocked by

001

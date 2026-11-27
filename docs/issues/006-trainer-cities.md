# Trainer cities: researched table plus learning

Type: AFK

## Parent

docs/prd/remindme-v1.md

## State

Open

## What to build

`Core/TrainerCities.lua` with class + faction → cities, from research (Questie's NPC data or a Chrome session), not memory (ADR 0003). Learning: opening a class trainer adds the current zone to the character's `trainerZones` and resets `lastClassTrainLevel`. `TRAINER` trigger tells class/profession trainers apart.

## Acceptance criteria

- [ ] Table source documented in the file header
- [ ] `Places.TrainerCities(class, faction, learned)` = table ∪ learned; unit tested
- [ ] Trainer kind detection guarded (`IsTradeskillTrainer` may be missing)

## Blocked by

001

# In-game verification

Type: HITL

## Parent

docs/prd/remindme-v1.md

## State

Open

## What to build

Check in the live client what only passed outside it, using `/remindme debug` (written to the saved variables, read after /reload).

## Acceptance criteria

- [ ] Known… picker: `C_Map` gives continents and zones (check `/remindme debug`: map chain, "map zones: N continents"); map zone names match `GetZoneText()`
- [ ] Zone change events and entering semantics (subzones in Orgrimmar, login vs /reload, flight path)
- [ ] `IsTradeskillTrainer` and trainer skill line on Forever; class trainer learning
- [ ] AH / vendor / bank / mail / gossip events; `UnitName("npc")`
- [ ] Window templates, scroll, resize, sound, flash (`RaidNotice_AddMessage`)
- [ ] Minimap button

## Blocked by

001-007

# In-game verification

Type: HITL

## Parent

docs/prd/remindme-v1.md

## State

Open

## What to build

Check in the live client what only passed outside it, using `/remindme debug` (written to the saved variables, read after /reload).

## Acceptance criteria

- [x] `C_Map` gives continents and zones (2026-11-27 save: Kalimdor 23 zones, Eastern Kingdoms 26; Ratchet filed under The Barrens)
- [ ] Known… picker in game: search, folding, picking a subzone; map zone names match `GetZoneText()`
- [ ] A place trigger naming a subzone (Ratchet) fires on walking in
- [ ] Zone change events and entering semantics (subzones in Orgrimmar, login vs /reload, flight path)
- [ ] `IsTradeskillTrainer` and trainer skill line on Forever; class trainer learning
- [ ] AH / vendor / bank / mail / gossip events; `UnitName("npc")`
- [ ] Window templates, scroll, resize, sound, flash (`RaidNotice_AddMessage`)
- [ ] Minimap button

## Blocked by

001-007

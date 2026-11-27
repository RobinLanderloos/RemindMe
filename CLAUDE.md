# CLAUDE.md

RemindMe is a WoW Forever addon (`## Interface: 16001`, retail-style API): per-character reminders built from triggers (any fires) and conditions (all must hold). Plan: `docs/prd/remindme-v1.md`, issues in `docs/issues/`. Follow the `wow-forever-addon` skill.

## Commands

```
luajit tests/run.lua          # unit tests for Core/ (exit 1 on failure)
luajit tests/smoke_test.lua   # loads every .toc file in order against a stub game API and drives the UI
pwsh scripts/package.ps1      # dist/RemindMe-<version>.zip + release.json
```

A new Core file goes in the `.toc` and in the load list at the top of `tests/run.lua`; a new test file in the list at the bottom of `tests/run.lua`.

## Architecture

- `Core/` is pure Lua (no WoW globals). `Rules` matches reminders against facts (`TRIGGERS`/`CONDITIONS` tables; unknown types never match) and owns repeat/Done/Not now state. `Store` is the saved data (per-character lists, copy, known places by continent/zone/subzone). `Templates` has one template per trigger type and turns it + params into a plain reminder (conditions are added in the editor). `TrainerCities` = researched table ∪ learned zones. `Describe` makes summaries.
- `Game/Main.lua` turns events into facts (`PLACE`, `TRAINER`, `NPC`, `WINDOW`, `LEVEL_UP`, `LOGIN`), tracks the previous place for "entering", learns class trainer cities, holds reminders during combat, owns `/remindme`.
- `Game/Alert.lua` is the Reminders window; `Manager.lua` the manager (list, templates, form, copy, options); `Editor.lua` the advanced editor; `UI.lua` widget helpers (window geometry + grip, scroll, cycle buttons, picker); `PlacePicker.lua` the searchable continent > zone > subzone picker (rows from `Store.PlaceRows`); `Debug.lua` `/remindme debug` and `/remindme research`.
- `Game/Skin.lua` is shared with the author's other addons; keep the copies identical.
- Saved variables: `RemindMeDB` = { characters = { ["Name-Realm"] = { reminders, state, nextID, trainerZones, lastClassTrainLevel, class, faction } }, settings = { sound, minimap }, places = { [continent] = { [zone] = { [subzone] = true } } }, windows, report, research }.

## Design rules (docs/adr/)

- One list per character, stored account-wide; lists start empty (0001).
- Templates only prefill a plain reminder, no link back (0002).
- "City with my class trainer" = researched table ∪ learned visits, resolved live (0003).
- Any trigger fires, all conditions hold, no nested logic (0004).
- Repeat every/session/cooldown/untilDone; Done and Not now; self-clearing conditions (0005).
- "Entering" = arriving from outside; login counts, /reload doesn't (0006).
- Reminders only tell; never buy, train or search (0007).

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

- `Core/` is pure Lua (no WoW globals). `Rules` matches reminders against facts (`TRIGGERS`/`CONDITIONS` tables; unknown types never match) and owns repeat/Done/Not now state. `Store` is the saved data (per-character lists, copy, known places by continent/zone/subzone). `Templates` has one template per trigger type and turns it + params into a plain reminder (conditions are added in the editor). `TrainerCities` = researched table ∪ learned zones. `Professions` builds the profession pick list; `Lists.Filter` searches pick lists. `Describe` makes summaries.
- `Game/Main.lua` turns events into facts (`PLACE`, `TRAINER`, `NPC`, `WINDOW`, `LEVEL_UP`, `LOGIN`), tracks the previous place for "entering", learns class and profession trainer cities, holds reminders during combat, owns `/remindme`.
- `Game/Alert.lua` is the Reminders window; `Manager.lua` the manager (list, templates, form, copy, options); `Editor.lua` the advanced editor; `UI.lua` widget helpers (window geometry + grip, scroll, pick list, `UI.Select` / `UI.Choice` pick buttons); `PlacePicker.lua` the searchable continent > zone > subzone picker (rows from `Store.PlaceRows`); `QuestieData.lua` optional Questie reads (trainer cities, the NPC list, built a slice per frame); `Debug.lua` `/remindme debug` and `/remindme research`.
- `Game/Skin.lua` is shared with the author's other addons; keep the copies identical.
- Saved variables: `RemindMeDB` = { characters = { ["Name-Realm"] = { reminders, state, nextID, trainerZones, lastClassTrainLevel, class, faction } }, settings = { sound, minimap }, professionTrainers = { [faction] = { [profession] = { [zone] = true } } }, npcs = { [name] = { zone } }, places = { [continent] = { [zone] = { [subzone] = true } } }, windows, report, research }.

## Design rules (docs/adr/)

- One list per character, stored account-wide; lists start empty (0001).
- Templates only prefill a plain reminder, no link back (0002).
- "City with my class trainer" = researched table ∪ learned visits ∪ Questie, resolved live (0003).
- "City with a <profession> trainer" = learned visits ∪ Questie, learned ones shared by the faction's characters (0008).
- Any trigger fires, all conditions hold, no nested logic (0004).
- Repeat every/session/cooldown/untilDone; Done and Not now; self-clearing conditions (0005).
- "Entering" = arriving from outside; login counts, /reload doesn't (0006).
- Reminders only tell; never buy, train or search (0007).
- Pick from lists or take from the game, don't type: professions, places, NPCs, items; only the message is free text (0009).

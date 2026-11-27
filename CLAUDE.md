# CLAUDE.md

RemindMe is a WoW Forever addon (`## Interface: 16001`, retail-style API): reminders built from a trigger, conditions and an action. Plan: `docs/prd/remindme-v1.md`. Follow the `wow-forever-addon` skill.

## Commands

```
luajit tests/run.lua          # unit tests for Core/ (exit 1 on failure)
luajit tests/smoke_test.lua   # loads every .toc file in order against a stub game API
```

A new Core file goes in the `.toc` and in the load list at the top of `tests/run.lua`; a new test file in the list at the bottom of `tests/run.lua`.

## Architecture

- `Core/Rules.lua` is pure Lua (no WoW globals): `Rules.Due(rules, facts, state, now)` returns the rules to fire. `TRIGGERS` and `CONDITIONS` are tables of small match functions; unknown types never match.
- `Core/Presets.lua` holds the starter rules (plain data).
- `Game/Main.lua` gathers facts from game events, performs actions (chat only so far), holds reminders back during combat, and owns `/remindme`.
- Saved variables: `RemindMeDB` (account) = { rules, report }; `RemindMeCharDB` (per character) = { state = { [ruleID] = { lastFired, session, done } }, lastClassTrainLevel }.
- Reminders only tell; they never buy, train or click for the player.

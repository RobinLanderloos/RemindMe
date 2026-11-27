# RemindMe v1

Status: agreed in a grilling session on 2026-11-27 (ADRs 0001-0007); templates made generic (one per trigger) the same day. Nothing seen in the live client yet.

## Problem Statement

Small chores get forgotten while playing on WoW Forever: training new class spells after levelling, training the next profession rank, buying a particular item when the auction house is open. The game never reminds me, and by the time I remember I've left the city.

## Solution

RemindMe lets each character keep its own list of reminders, made on purpose, quickly from a template or in full in an advanced editor. A reminder has one or more **triggers** (any one fires it), zero or more **conditions** (all must hold), a **Repeat** setting, a text, and optional sound and screen flash. When a reminder fires it appears as a row in one small Reminders window with **Done** and **Not now**, and a chat line is printed as a record. Reminders that fire in combat wait until combat ends. RemindMe only tells; it never buys, trains or searches.

## Vocabulary

- **Reminder**: one rule on one character's list.
- **Trigger** kinds and types:
  - **Place**: `ZONE` (entering a zone or subzone: each name is compared with both, so "Ratchet" works although the game calls it a subzone of The Barrens), `TRAINER_CITY` (entering a city with my class trainer). `SUBZONE` (subzone names only) still matches in old reminders but is no longer offered.
  - **NPC**: `TRAINER` (trainer window opens: class, any profession, or a named profession), `NPC` (talking to a named NPC: gossip, vendor, trainer, quest window).
  - **Window**: `WINDOW` (auction house, vendor, bank, mailbox).
  - **Character**: `LEVEL_UP`, `LOGIN`.
- **Condition** types: `CLASS_TRAINING_DUE`, `PROFESSION_NEAR_CAP` (optionally one profession), `ITEM_COUNT_BELOW` (item ID + amount), `LEVEL_AT_LEAST`, `LEVEL_BELOW`, `NOT_IN_INSTANCE`.
- **Repeat**: `every` (every time), `session` (once per session), `cooldown` (at most every N minutes), `untilDone` (until I mark it done).
- **Entering** a place means arriving from outside it (ADR 0006).

## User Stories

1. As a player, I want each character to have its own reminder list, so that my tailor's shopping list doesn't nag my warrior.
2. As a player, I want a new character's list to start empty, so that only reminders I chose ever appear.
3. As a player, I want to create a reminder from a template in a few clicks, so that common reminders take seconds.
4. As a player, I want one template per trigger ("Remind me when I enter a zone", "…when I enter a city with my class trainer", "…when I talk to an NPC", "…when a trainer window opens", "…when a window opens", "…when I level up", "…when I log in"), each asking only for the trigger's details and a message, so that templates stay general instead of covering a few fixed cases.
5. As a player, I want to add conditions such as "class spells due", "profession near cap" or "fewer than N of an item" in the editor after using a template, so that "train spells" or "shopping list" are a template plus one condition.
6. As a player, I want a shopping reminder (AH window + "fewer than N in bags") to show how many I already carry ("5/20 in bags") and stop once I have enough, so that it's never stale.
7. (merged into 4)
8. (merged into 4)
9. (merged into 4)
10. As a player, I want every reminder to open in the same advanced editor, so that I can change anything a template set up.
11. As a player, I want to add several triggers to one reminder (any fires it), so that "bank or mailbox" is one reminder.
12. As a player, I want to add several conditions (all must hold), so that I can narrow when it fires.
13. As a player, I want to pick zones by typing, by "Use where I am", or from a searchable list of known places grouped by continent, then zone, then subzone (zones and subzones both pickable), so that names always match and long lists stay usable.
14. As a player, I want to pick an NPC by typing or "Use my target", so that I don't misspell names.
15. As a player, I want to choose how a reminder repeats, so that self-clearing reminders fire every time and to-dos stay until done.
16. As a player, I want a Done button on each fired reminder, so that a to-do reminder stops for good.
17. As a player, I want a Not now button, so that a reminder stays quiet for the rest of the session.
18. As a player, I want all reminders that fire together listed in one window, so that entering a city doesn't stack dialogs.
19. As a player, I want an optional sound and an optional mid-screen flash per reminder, so that important ones get noticed.
20. As a player, I want a chat line for every fired reminder, so that I can scroll back if I closed the window.
21. As a player, I want reminders held during combat and shown afterwards, so that nothing pops up mid-fight.
22. As a player, I want walking around inside a city not to re-fire "entering" reminders, so that I'm not nagged at every border.
23. As a player, I want logging in inside a city to count as entering it, but not a /reload, so that UI fixes don't re-nag me.
24. As a player, I want a manager window (`/remindme` and a minimap button) listing this character's reminders with on/off ticks, so that I can see and switch them.
25. As a player, I want to delete a reminder, so that the list stays clean.
26. As a player, I want to copy reminders from another character, so that I don't rebuild a useful reminder on each alt.
27. As a player, I want "city with my class trainer" to work on a new character right away and correct itself from my trainer visits, so that it's right on Forever.
28. As a player, I want the windows to scroll, resize and remember their size and place, so that long lists stay usable.
29. As a player, I want options for sound and the minimap button in the manager window, so that I can quiet the addon.

## Implementation Decisions

- **Storage** (ADR 0001): `RemindMeDB = { characters = { ["Name-Realm"] = { reminders, state, trainerZones, lastClassTrainLevel, class, faction } }, settings = { sound, minimap }, places = { [continent] = { [zone] = { [subzone] = true } } }, windows = {...}, report }`. No per-character saved variables file.
- **Reminder data**: `{ id, text, enabled, triggers = { {type, ...} }, conditions = { {type, ...} }, ["repeat"] = { mode, minutes }, sound, flash }`. Unknown types never match (forward compatible).
- **Core (pure, tested)**: `Rules` (matching, entering semantics, repeat, Done/Not now state), `Templates` (one per trigger type → rule), `TrainerCities` (data table), `Store` (character lists, copy, ids, normalize), `Describe` (human-readable summaries of triggers/conditions).
- **Game**: `Main` (saved variables, events → facts → due reminders, combat hold), `Alert` (Reminders window, sound, flash, chat), `Manager` (list + editor + templates + copy + options), `MinimapButton`, `Report`. Shared `Skin.lua` copied unchanged from the other addons.
- **Editor controls**: no dropdowns (none verified on Forever); choices are buttons that cycle through options, plus text inputs and "Use where I am / Use my target" buttons.
- **Trainer detection**: `TRAINER_SHOW` + `IsTradeskillTrainer()` when present; profession from the trainer's skill line when available (unverified on Forever).
- **Entering** (ADR 0006): Main remembers the previous zone/subzone; facts carry `prevZone`/`prevSubzone`. On `/reload` the current place is recorded without firing.

## Testing Decisions

- Core logic test-first with LuaJIT (`tests/run.lua`): matching per trigger/condition type, entering semantics, repeat and Done/Not now, templates produce valid rules, store copy/normalize.
- `tests/smoke_test.lua` loads every .toc file against a game stand-in, walks into a city, opens the AH, fights, clicks Done/Not now, drives the manager (create from template, toggle, delete) and drags the window grips.
- In-game verification is a separate HITL issue: what passed only outside the game is listed there.

## Out of Scope

- Searching the auction house or Auctionator shopping lists (ADR 0007).
- And/or groups of triggers or conditions (ADR 0004).
- Timers / real-time alarms; sharing reminders as import strings.
- A page in the game's Settings window.

## Further Notes

- CurseForge name "RemindMe" is probably taken; check before publishing, keep the in-game name.
- Trainer city table is to be researched (Questie's NPC data or a Chrome session), not written from memory (ADR 0003).

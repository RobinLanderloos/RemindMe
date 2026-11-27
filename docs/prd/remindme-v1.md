# RemindMe v1: reminders built from triggers, conditions and actions

Status: idea / scaffold (2026-11-27). Nothing seen in the live client yet.

## Problem

Small chores get forgotten while playing: training new class spells after levelling, training the next profession rank, buying a specific item when the auction house is open, emptying the bank of a reagent. The game never reminds you, and by the time you remember you have left the city.

## Idea

A reminder is a small rule with three parts:

| Part | Question it answers | Examples |
|---|---|---|
| **Trigger** | *When* do we check? (a game event) | entering a zone, opening the auction house / a vendor / a trainer / the bank / the mailbox, levelling up, logging in |
| **Conditions** | *Should* it fire now? (all must hold) | class is Warrior, level ≥ 20, new class spells since the last trainer visit, a profession is near its rank cap, fewer than 20 of an item in the bags |
| **Action** | *What* happens? | a popup with Done / Snooze, a chat line, a big message mid-screen, a sound |

Plus a **repeat policy**: every time, once per session, at most every N minutes, or until marked done.

### The user's first examples, as rules

1. **Train class spells** — trigger: enter a capital city; condition: class spells are due (level went up since the last class-trainer visit); action: popup "New spells to train".
2. **Train professions** — trigger: enter a capital city; condition: a profession is within N points of its rank cap (75/150/225/300); action: popup "Mining 148/150 — visit the trainer".
3. **Buy something on the AH** — trigger: auction house opened; condition: none (or "fewer than N of item X in the bags"); action: popup "Buy: Silk Thread x20". Later: a button that searches for it.

## Building blocks (v1 candidates)

**Triggers** (game events, unverified on Forever unless noted)
- `ZONE_ENTER` — `ZONE_CHANGED_NEW_AREA` / `ZONE_CHANGED`, `GetZoneText()`, `GetSubZoneText()`; match on zone or subzone name.
- `WINDOW_OPEN` — `AUCTION_HOUSE_SHOW`, `MERCHANT_SHOW`, `TRAINER_SHOW`, `BANKFRAME_OPENED`, `MAIL_SHOW`.
- `LEVEL_UP` — `PLAYER_LEVEL_UP`.
- `LOGIN` — `PLAYER_ENTERING_WORLD` (first time).
- Later: resting starts (`PLAYER_UPDATE_RESTING`), target an NPC by name, bags full, gold above X.

**Conditions**
- `CLASS`, `LEVEL_AT_LEAST`, `LEVEL_BELOW`, `CHARACTER` (name).
- `CLASS_TRAINING_DUE` — level > level at the last class-trainer visit (recorded on `TRAINER_SHOW` when it is not a profession trainer; needs a check that `IsTradeskillTrainer()` exists on Forever).
- `PROFESSION_NEAR_CAP` — `GetProfessions()` / `GetProfessionInfo()` skill vs max, within N points.
- `ITEM_COUNT_BELOW` — `C_Item.GetItemCount(itemID)`.

**Actions**
- `POPUP` — small stock-UI window (title, text, Done / Snooze / Disable), several reminders stacked in one list.
- `CHAT` — a coloured chat line.
- `SCREEN` — big text mid-screen (`RaidNotice_AddMessage` or `UIErrorsFrame`).
- `SOUND` — `PlaySound` with a picked kit ID.

## Where rules come from

- **Presets** for the common cases (class training, profession training, "shopping list on AH open"), so most players never build a rule by hand.
- **A rule editor window** (stock UI): list of rules with on/off ticks (scrolling, resizable), and an edit pane with a dropdown per part. Per-character vs account-wide per rule.
- `/remindme` commands for listing, testing and toggling.

## Design rules (proposed, to become ADRs)

- Core is pure Lua: a rule is plain data; `Core/Rules.lua` decides which rules are due from a *facts* table (event + player state). The game layer only gathers facts and performs actions. Tested outside the game with LuaJIT.
- A trigger never fires an action during combat; due reminders wait until `PLAYER_REGEN_ENABLED`.
- Reminders never act for the player (no auto-buying, no auto-training) — they only tell.

## Open questions

- Name: "RemindMe" is probably taken on CurseForge; check before publishing (keep the in-game name either way).
- Class trainer cities: one list of capitals for every class, or the real cities per class/faction (e.g. no Hunter trainer in Undercity in vanilla)?
- Popup vs chat as the default action?
- Shopping-list rules: just a reminder, or also run an auction search (Auctionator shopping list as an optional dependency)?
- Account-wide rules with per-character state (e.g. "last trained at level" is per character) — probably yes.

## Out of scope for v1

- Rules that combine triggers with OR, or nested condition logic (all conditions are AND; make two rules instead).
- Timers / real-time alarms ("remind me in 20 minutes") — maybe v2.
- Sharing rules as import strings — maybe v2, FieldGuide's `!guide v1` format is the model.

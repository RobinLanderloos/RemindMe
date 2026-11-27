# RemindMe

Made mainly for me and my friends. It's shared in case it's useful to others too, but expect it to follow our needs first.

A WoW Forever addon that reminds you of things at the right moment: train new class spells when you enter a city with your class trainer, train your profession when it nears its cap, buy that one item when you open the auction house, or leave yourself a note for a place or an NPC.

Each character has its own list. Make a reminder from a template ("Remind me when I enter a zone", "…when I talk to an NPC", "…when the auction house opens"…), then add conditions if you want. A reminder has:

- **Triggers** (any one fires it): entering a zone or subzone, entering a city with your class trainer, a trainer window opening, talking to an NPC, the auction house / vendor / bank / mailbox opening, levelling up, logging in.
- **Conditions** (all must hold): class spells due, a profession near its cap, fewer than N of an item in your bags, level at least / below, not in an instance.
- **Repeat**: every time, once per session, at most every N minutes, or until you mark it done.

Fired reminders appear in one small window with **Done** and **Not now**, with an optional sound and on-screen flash. Nothing pops up in combat; it waits until the fight is over. RemindMe only reminds: it never buys, trains or clicks for you.

## Commands

- `/remindme` (or `/rmd`) opens the manager: make reminders from templates, edit them, copy them from another character
- `/remindme add <text>` reminds you with that text whenever you enter the current zone
- `/remindme list`, `/remindme minimap`, `/remindme debug`

## Picking places

Type zone or subzone names (comma separated), use **Where I am**, or click **Known…** for a searchable list grouped by continent, zone and subzone. Zones come from the world map; subzones appear once you've been there. A place reminder matches either a zone or a subzone, so "Ratchet" works even though the game files it under The Barrens.

## Install

- **CurseForge / WowUp:** search for "RemindMe - Smart Reminders".
- **By hand:** download the zip from the [releases](https://github.com/RobinLanderloos/RemindMe/releases) and unpack it into `World of Warcraft\_forever_\Interface\AddOns`, so you get `AddOns\RemindMe\RemindMe.toc`.

## Status

Early version (0.1.0). It is tested outside the game and in early use in WoW Forever; some trainer details (profession trainers, the built-in list of class trainer cities) are still being checked. Until that list is filled in, "a city with my class trainer" learns cities from your own visits to your class trainer.

## Feedback

Questions and bugs: [GitHub issues](https://github.com/RobinLanderloos/RemindMe/issues) or the CurseForge comments.

## License

MIT

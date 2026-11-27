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

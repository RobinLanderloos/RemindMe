---
status: accepted
---

# "City with my class trainer" is a live place: built-in table plus learning

The game cannot tell which cities hold a class's trainer, and Forever may differ from vanilla. A Place trigger can therefore be "city with my class trainer", resolved when it is checked: a built-in table (class + faction → cities) plus every zone where this character opened a class trainer. A learned city counts even if the table lacks it.

The table's first contents come from research (a Claude in Chrome session, or NPC data from installed addons such as Questie), not from memory.

## Consequences

- Table fixes and newly learned cities apply to existing reminders: a deliberate exception to ADR 0002.
- Learning depends on telling a class trainer from a profession trainer when the trainer window opens; unverified on Forever.

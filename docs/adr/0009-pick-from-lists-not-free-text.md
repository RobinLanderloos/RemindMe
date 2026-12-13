---
status: accepted
---

# Pick from lists, not free text

Wherever a reminder needs a name the game knows (a profession, a place, an NPC, an item, a window, a trainer kind), the user picks it from a list or takes it from the game (Where I am, My target, a shift-clicked item link). Typing is the last resort. Typed names break silently on a typo or a different spelling, and the user doesn't know every trainer, city or zone by name. A reminder that never fires looks just like one whose moment hasn't come.

Lists are as complete as we can make them, so the user can find things they haven't seen yet:

- **Professions**: the standard names (`Locales`), the character's own, the ones with a known trainer, and the saved value.
- **Places**: every zone from the world map, plus subzones once visited (the client has no subzone list).
- **NPCs**: those talked to (account-wide, with their zone), plus every NPC friendly to the faction from QuestieDB when it's installed, searchable by name, title (`<Mining Trainer>`) or zone.
- **Items**: what's in the bags, or a shift-clicked link.
- **Fixed choices** (trigger and condition type, trainer kind, window, repeat): the same pick list (`UI.Select`), not a button that cycles through them.

Every pick list is searchable and resizable (`UI.ShowPicker`). Picked names show as text with Add... / Remove... buttons; there is no text box for them.

## Consequences

- The reminder's message is the one field that stays free text. Small numbers (level, amount, minutes) stay typed.
- The item field still accepts a typed ID, because it is also the drop target for shift-clicked links.
- Reminders saved with typed names keep working: lists include the saved value.

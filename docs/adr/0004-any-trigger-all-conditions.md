---
status: accepted
---

# Any trigger fires, all conditions must hold, no nested logic

A reminder has one or more triggers and zero or more conditions. It fires when any of its triggers happens and every condition holds. There are no and/or groups. Trigger kinds: Place (zone, subzone, city with my class trainer), NPC (trainer window opens: class / any profession / a chosen profession; talking to a named NPC), Window (auction house, vendor, bank, mailbox), Character (level up, login).

## Considered Options

- One trigger per reminder: rejected, real cases mix kinds (bank or mailbox; city or level up).
- Full boolean logic: rejected, the editor gets hard to use for cases two reminders can cover.

---
status: accepted
---

# One reminder list per character, stored account-wide

Every character has its own list of reminders; nothing is shared between characters and nothing is created automatically (lists start empty). The lists live in the account-wide `RemindMeDB.characters["Name-Realm"]`, not in `SavedVariablesPerCharacter`, because the client only loads the logged-in character's per-character file and "Copy from character…" needs the others.

## Considered Options

- One shared list with a "For: all / this character / this class" field: rejected, the user wants each character's reminders deliberate and separate.
- Starter reminders on first login: rejected, reminders are created on purpose; templates make that quick.

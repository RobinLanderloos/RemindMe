---
status: accepted
---

# Repeat settings, with conditions that clear themselves instead of a Done button

Every reminder has a Repeat setting: every time, once per session, at most every N minutes, or until marked done. Each fired reminder is a row with **Done** (switches an until-done reminder off until reset; just closes the row otherwise) and **Not now** (quiet for the rest of the session). Templates default to once per session (level up: every time); a reminder with a self-clearing condition such as "class spells due" or "fewer than N in bags" can safely be set to every time, because the condition stops holding once the player has acted.

## Considered Options

- Done always meaning "never again": rejected, the class-training reminder would have to be recreated after every trainer visit.

---
status: accepted
---

# Repeat settings, with conditions that clear themselves instead of a Done button

Every reminder has a Repeat setting: every time, once per session, at most every N minutes, or until marked done. Each fired reminder is a row with **Done** (switches an until-done reminder off until reset; just closes the row otherwise) and **Not now** (quiet for the rest of the session). Templates choose the default: class training and profession near cap fire every time, because their conditions stop holding once the player has trained; the shopping list repeats until done; zone/NPC messages once per session.

## Considered Options

- Done always meaning "never again": rejected, the class-training reminder would have to be recreated after every trainer visit.

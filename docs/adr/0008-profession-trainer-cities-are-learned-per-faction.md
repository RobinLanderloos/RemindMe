---
status: accepted
---

# "City with a profession trainer" is learned, shared by the faction

A Place trigger can be "city with a <profession> trainer" (empty profession = any). Like ADR 0003 it is resolved live, but from learning only: when a profession trainer window opens, its zone is stored under the profession for the player's faction. There is no built-in table yet.

Profession trainers are the same for every character of a faction, so the learned cities are account-wide per faction (`RemindMeDB.professionTrainers[faction][profession][zone]`), unlike class trainer zones, which are per character. A fresh alt that wants to learn Mining then benefits from the main's visits.

## Consequences

- Learning depends on `IsTradeskillTrainer` and `GetTrainerServiceSkillLine` naming the profession when the window opens; unverified on Forever. A trainer whose profession can't be read teaches nothing.
- The city is the zone (`GetZoneText`): a trainer in Ratchet makes The Barrens count.
- When Questie is installed, its profession trainer lists (own faction) are read live and joined with the learned cities, so the trigger works before any visit (ADR 0009). Questie lists every trainer, including those outside cities, so a zone like Durotar can count.

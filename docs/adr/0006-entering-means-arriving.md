---
status: accepted
---

# "Entering" a place means arriving from outside

A Place trigger fires only on the change from outside the place to inside it. Moving between subzones of a matched zone does not fire it again; a subzone trigger fires on stepping into that subzone. Logging in inside the place counts as entering; a `/reload` does not (`PLAYER_ENTERING_WORLD`'s isInitialLogin / isReloadingUi). Flight paths and hearthstones count. Leaving and coming straight back counts again.

Without this, an "every time" reminder would repeat at every subzone border inside a city, because the client sends `ZONE_CHANGED` for each.

## Amendment (2026-11-27)

Players don't know which names the game treats as subzones (Ratchet is a subzone of The Barrens), and a zone trigger naming "Ratchet" silently never fired. A place trigger now compares each name with both the zone and the subzone; entering still means arriving from outside that name (a subzone named like its zone doesn't fire again). The separate subzone trigger is no longer offered.

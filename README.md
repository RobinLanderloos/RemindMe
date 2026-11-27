# RemindMe

Made mainly for me and my friends. It's shared in case it's useful to others too, but expect it to follow our needs first.

A WoW Forever addon that reminds you of things at the right moment: train new class spells when you enter a capital, train your profession when it nears its cap, buy that one item when you open the auction house.

Every reminder is a small rule:

- **Trigger**: when to check (enter a zone, open the auction house / vendor / trainer / bank / mailbox, level up, log in)
- **Conditions**: whether it applies now (class, level, spells due, profession near cap, item count)
- **Action**: what you see (popup, chat line, on-screen text, sound)

Status: early scaffold. Two starter rules (class training, profession training) print to chat. See `docs/prd/remindme-v1.md` for the plan.

## Commands

- `/remindme list` shows the rules
- `/remindme test` shows every reminder once
- `/remindme reset` restores the starter rules

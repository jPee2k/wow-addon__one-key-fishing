# Verification: Honest Misses

Code built on an assumption only the game can confirm carries `-- VERIFY(<id>): <what>`; a marker leaves only after
the author confirms the behaviour in game or accepts the assumption (the row then says "Accepted" and what happens if
it is wrong). The spike of 2026-11-30 ([forever-api.md](../../docs/forever-api.md), "How a Fishing cast ends")
already confirmed the facts the rule rests on.

| ID | Where | Assumption | How to check | Status |
|---|---|---|---|---|
| V86 | `Catch/Catch.lua`, the judgment | The spike's rule holds in everyday play: a press without a catch always shows a fish line before the stop, a channel that runs out stops no earlier than 1 s before its end, and every other early stop is the player's (other characters, lag, pools) | `docs/checklists/honest-misses.md` steps 1 to 5, read from `/okf debug` "Casts" | Confirmed 2026-11-30: a catch, a press too early (fish line, miss), the line run out (+2645, +1886 ms, miss), a step and a recast (cut), the sum and the miss share with recasts as expected |
| V87 | `Catch/Catch.lua`, the fish lines | "Your fish got away!" (`ERR_FISH_ESCAPED`), never seen in Forever, is still a miss if a client sends it | none | Accepted: if it never comes, nothing changes; if it comes for a cast the player ended, that cast is counted a miss as in 1.8.0 |
| V88 | `Catch/Catch.lua`, `UNIT_SPELLCAST_CHANNEL_UPDATE` (review round 1) | A hit that shortens the Fishing channel (pushback) sends `UNIT_SPELLCAST_CHANNEL_UPDATE` for the player, and `UnitChannelInfo` then gives the new end, so a channel that then runs out is a miss | `docs/checklists/honest-misses.md` step 5, the hits and a line left until it runs out (`/okf debug` "Casts": `miss`, a stop near the end) | Accepted 2026-11-30: a mob's hits sent no `UNIT_SPELLCAST_CHANNEL_UPDATE` (no pushback for Fishing) and the channel ran out at its first end, a miss; if the game ever sends one, the end is read again |

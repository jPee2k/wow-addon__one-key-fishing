# Checklist: honest misses

**Feature**: a cast without loot is a miss only when the game ended it (no fish hooked, or the line left until it ran
out); a cast the player cut short (a recast, a step, another spell) counts in its own **Cut short** row, shows no
"Nothing caught" notice and leaves the "Nothing caught" share of "What can be caught here"
([specs/032-honest-misses](../../specs/032-honest-misses/spec.md)).

**Closes**: SC-001 (no false misses), SC-002 (the seven spike cases), V86, V88
([verification](../../specs/032-honest-misses/verification.md)); the game facts were seen in the spike of 2026-11-30
([forever-api.md](../forever-api.md), "How a Fishing cast ends").

**Needs**: one character with Fishing, open water (a pool helps for step 6), a macro `/cast Fishing` (the spell's
name in the client's language) or Fishing on an action bar, a mob for step 5, about 20 minutes.

## Setup

- [ ] `npm run install-addon` (or `npm run link` once), then `/reload` (no file was added to the TOC).
- [ ] Log in, fishing mode on, notifications on (**Show catch notifications**), the statistics window open on the
  **Statistics** tab, **Session** column. Note Casts, Catches, Nothing caught and Cut short: ____
- [ ] `/okf debug`: the report has a **Casts** section ("none" before the first cast of the session).

After each step, open `/okf debug` and copy the newest line of **Casts**.

## Steps

1. **A catch** (SC-002 case 1)
   - [ ] Cast, hook a fish. Catches + 1; **Casts** line `cast <n>: catch, ...`. Noted: ____
2. **A press too early** (case 2, V86)
   - [ ] Cast, press the key before the bite: "No fish are hooked." Nothing caught + 1, the notice "Nothing caught"
     shows; line `miss, stop -2xxxx ms to the end, fish line`. Noted: ____
3. **A press after the bite** (case 3, V86)
   - [ ] Cast, wait for the splash, press 4 to 5 s later: Nothing caught + 1, the notice; line `miss, ..., fish line`.
     Noted: ____
4. **The line left until it runs out** (case 4, V86)
   - [ ] Cast, press nothing for 30 s. Nothing caught + 1, the notice; line `miss, stop +1xxx ms to the end` (no fish
     line). Noted: ____
5. **Casts cut short** (cases 5 to 7, V86)
   - [ ] Cast, take a step before the bite: **Cut short** + 1, Nothing caught unchanged, no notice; line `cut, stop
     -2xxxx ms to the end`. Noted: ____
   - [ ] Cast, recast at once with the macro or the action bar before the bite: the first cast is `cut` (Cut short +
     1), the second is judged on its own. Noted: ____
   - [ ] Cast, let a mob hit you: the channel goes on (no line yet); then use another spell or a shapeshift before the
     bite: `cut`, Cut short + 1, no notice. Noted: ____
   - [ ] Cast, let a mob hit you a few times and leave the line until it runs out by itself: `miss` (a stop near the
     end, also when the hits shortened the channel: V88), Nothing caught + 1. Noted: ____
   - [ ] If a mob stuns, fears or knocks you back during a cast: the cast is `cut` (by design, a fight is among the
     casts cut short: the place's miss rate counts the water, not the mobs). Noted: ____
6. **The sum and the pool** (SC-001)
   - [ ] For the session's finished casts: Casts = Catches + Nothing caught + Cut short. Noted: ____
   - [ ] At a pool (or any water), "What can be caught here" with **Source: Only mine**: note the "Nothing caught"
     share. Recast five times before a bite (five `cut` lines), then look again: the share has not risen (with fewer than 50 own casts there it reads "little data": note that and skip). Noted:
     ____
7. **The tooltips and a second language**
   - [ ] Hover **Nothing caught** and **Cut short**: the two new tooltips. Switch the interface language (German or
     Ukrainian): the row and both tooltips are translated and fit. Noted: ____

## Results

- Date: 2026-11-30 Client language: enUS client, Ukrainian interface Build: 1.60.1.71139
- Passed: step 1 (catch, the stop shown), 2 (miss, fish line), 4 (+2645 and +1886 ms, miss), 5 (a step, a recast with
  `/cast`: cut; the hits and a line run out: miss, no `UNIT_SPELLCAST_CHANNEL_UPDATE` came, V88 accepted), 6 (the sums
  4 = 1 + 2 + 1 and 6 = 1 + 3 + 2; Only mine stayed 37 % after five steps away, and rose to 38 % after five presses of
  the fishing key during the channel, which are hook presses: misses by rule A), 7 (Ukrainian, both tooltips fit).
- Skipped: step 3 (a press after the bite takes the code path of step 2, and the spike saw its fish line); the mob's
  hit then another spell (the code path of the step in 5).
- Problems found: none. V86 confirmed.

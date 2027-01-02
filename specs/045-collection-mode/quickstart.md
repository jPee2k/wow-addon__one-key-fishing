# Quickstart: proving spec 045

## Without the game

```text
npm run check                      Collect/ is covered; the open VERIFY list is unchanged
npm test -- collect                the mode, the reminder, the page, the texts, the cost, the rate, the build
```

| Shown by | Proves |
|---|---|
| `tests/tools/collect_build_test.mjs` | FR-001 to FR-004, SC-001 |
| `tests/collect/mode_state_test.lua` | FR-005 to FR-011, FR-016, FR-018 |
| `tests/collect/away_call_test.lua` | FR-012 to FR-014 |
| `tests/collect/sound_settings_test.lua` | FR-015, SC-006 (each end of the mode, both orders with fishing mode) |
| `tests/collect/toggle_page_test.lua` | FR-006, FR-011, FR-020 (the page is made at its first show) |
| `tests/collect/texts_test.lua` | FR-017, SC-007: every language, every key, the same `%` marks |
| `tests/collect/idle_cost_test.lua` | FR-020: off, no timer, no hook, no call of `UnitIsAFK` |
| `tests/collect/rate_test.lua` | FR-008, FR-009, SC-003: 2.5 times the ordinary rate; 500 records held, one hour, no message dropped for the budget and room for a session at the end, no peer ignores the node, also with an own record of 25 KB or more |
| `tests/exchange/share/` (the rule and the list) | FR-009, FR-021: an ordinary node's `DIFF` is unchanged; with `offerOthers = false` it has the own units only, in both roles, and the peer's records still come; an own record goes only while at least half of the budget stays free, and a peer that lacks only that record gets no session until there is room or either side's data changed |
| `tests/exchange/comm/` (the budget) | FR-009: the raised budget lets more out at the same pace, its bounds, the ordinary one back at once |

By hand: with `OKF_COLLECT=1` in `.env`, `npm run dev`; `dist/` holds no `Collect`. `git diff --stat --
OneKeyFishing` shows the five files of `Exchange/` that plan.md names and no other.

## In the game

The steps go to `docs/checklists/collection-mode.md`, one per message to the author:

1. `OKF_COLLECT=1`, `npm run install-addon`, restart. No Lua error; `/okf` lists `collect`; the menu ends with "Start
   collecting".
2. The page: complete at its first show, in the language in use; the checkbox and the menu agree.
3. `/okf collect 30`, `/okf share`, `/reload`, `/okf share`: on, with less time left.
4. `/okf collect alarm`, the game in the background: the icon flashes, three rings, the volume is back.
5. Stay away once until the game's countdown, then press Cancel and move: the log has `away`, `reminder` 20 minutes
   later, `countdown` at least 4 minutes after that (SC-005), a second `reminder` and `back`.
6. `/okf collect stop`: the sound settings are the player's; `/okf debug` shows the ordinary gap of 120 s.
7. An hour with the mode on, on the realm where 50 KB ended after 20 minutes: the records gained (an ordinary hour brings
   100 to 150); `/okf debug`: traffic under 204,800 bytes and still sending, "send results" with `0` only (`3` or `8` is
   the game's throttle).
8. SC-004: the mode off, two quiet minutes at the place of `docs/checklists/performance.md`; note its numbers.
9. Without the switch, installed again, restart: no command, no entry, no page; the same two minutes at the same place:
   no fewer slow moments than in step 8.

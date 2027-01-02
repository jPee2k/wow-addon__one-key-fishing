# Verification: A Lighter Addon (Performance)

These are assumptions only the game can confirm. The code carries a `-- VERIFY(<id>)` marker for each one until the
author confirms it in game or accepts it without a check. The steps are in `docs/checklists/performance.md`, "After the
build". Everything else of the feature is proved outside the game by the tests of [quickstart.md](quickstart.md); the
times and the memory (SC-001 to SC-006) are measured by the same checklist and need no marker.

| ID | Where | Assumption | How to check | Status |
|---|---|---|---|---|
| V132 | `CatchDB/CatchDB.lua`, `Seed` (the file is `CatchDB/SeedData.lua`) | The game's Lua 5.1 loads the seed in its shared layout: one local table `P` of 1,793 entries and about 16,000 references `P[n]` to it (research R5; the tests load it in Lua 5.3). If wrong: the file raises an error while it loads, `ns.SeedData` stays nil and the addon works without the bundled data (only the own and the received catches); the harvest would then write the entries out again. | The checklist's step 1: after the `/reload` with the build `/okf debug` says `seed epoch 26` and no error, and the catalog and "What can be caught here" show the numbers of the screenshots taken with 1.12.0 | Confirmed 2027-01-02: `seed epoch 26`, no error, the same numbers as 1.12.0 in every view and on the contest map |
| V133 | `UI/Settings.lua`, `SettingsUI.CreatePage` | The game shows a registered canvas page by `SetParent` and `Show`, so the first `OnShow` of a page created hidden comes each time it is opened first, and what is built inside it appears at once and complete, also when a command opens the page (research R11). If wrong: a page is empty, or a checkbox shows no check mark, until the page is opened a second time; the saved settings are not touched. | The checklist's step 9: after a `/reload` every page of the addon opened once, one of them by `/okf sound` and one by `/okf share import`, each complete at its first show with every checkbox as saved | Confirmed 2027-01-02: every page complete at its first show |

# Verification: Best Catches and the Compact Statistics Window

The assumptions only the game can confirm; the code carries a `-- VERIFY(<id>)` marker for each until the author
confirms it in game or accepts it without a check. Steps: [quickstart.md](quickstart.md), "In game", and
`docs/checklists/best-catches.md`.

| ID | Where | Assumption | How to check | Status |
|---|---|---|---|---|
| V105 | `UI/StatsFrame.lua`, the fold and unfold (`UISpecialFrames`) | With the window's global name taken out of `UISpecialFrames` while folded, Escape leaves the compact view open and opens the game menu; put back on unfold, Escape closes the full window; editing the table from addon code leaves nothing tainted for a later fight | checklist step 5 | Confirmed 2026-12-08 (client 1.60.1, build 71309): Escape closes the full window and leaves the compact view open with the game menu; a fight with the compact view open (a raid marker from the unit menu, spells, fold, unfold, close) showed no "Interface action failed", and `/okf debug` listed no error or blocked action |
| V106 | `UI/StatsCompact.lua`, `UI/StatsFrame.lua`, the compact size and the arrows | `BasicFrameTemplateWithInset` draws right at about 420 x 120 (title bar, inset, close button), and the scroll bar's arrow textures (`Interface\Buttons\UI-ScrollBar-ScrollUpButton-*`, `-ScrollDownButton-*`) show on the fold button and the row's arrows | checklist step 3 | Confirmed 2026-12-08 for the template at the compact size (title bar, inset, close button drawn right, in Ukrainian and French) and the fold button's arrows (they showed, too small at first: the textures' empty margins are now cut, and the arrow matches the close button). Accepted 2026-12-08 for the row's arrows turned by `SetRotation` (they show only with more than 11 items in a session, not reached): if the turn does not apply, the arrows point up, and the mouse wheel and a click still scroll the row |

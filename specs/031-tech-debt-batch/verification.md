# Verification: Tech Debt Batch for 1.8.1

The code built on assumptions only the game can confirm carries `-- VERIFY(<id>): <what>`; the IDs continue the V
series (V83 was spec 030's; this spec has V84 and V85, both added by the review of 2026-11-29). A marker is removed
after the author confirms the behaviour in game, or when the author accepts the assumption without a check (the row
then says "Accepted" and what happens if it is wrong).

Already used in game, no marker: `SetBackdrop` on a `BackdropTemplate` frame (the copy window's fallback),
`GET_ITEM_INFO_RECEIVED` with the item ID and the success flag (the statistics window), `ClearAllPoints` and
`SetPoint` of the window's buttons (the wrap row of 1.4.0).

To close an item: run its check, record the answer in `docs/forever-api.md`, adjust the code if the game differs (with
a test), remove the marker.

| ID | What is assumed | Where | If wrong | Check | Status |
|---|---|---|---|---|---|
| V84 | After `StopMovingOrSizing`, the statistics window's `GetLeft()` and `GetTop()` give the place it was dropped at in the coordinates `SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)` takes (the window has UIParent's scale) | `UI/StatsFrame.lua` (`StopMoving`) | The window jumps to another place when it is dropped; nothing else changes (its content and the counts are not affected) | [docs/checklists/tech-debt-batch.md](../../docs/checklists/tech-debt-batch.md), step 3 | **Checked** 2026-11-29 (build 71139, ukUA): the window dragged to another place stayed where it was dropped, also after it was closed and opened again; marker removed |
| V85 | A settings page left selected when the settings panel closes is not visible (`IsVisible()` false while its own shown flag stays true), and it gets `OnShow` again when the panel reopens on it | `UI/Settings.lua` (`CreateAuctionPage`, `Sync`) | Not visible but `IsVisible()` true: the page counts the catches on new prices while nobody sees it (time, no wrong number). No `OnShow` on reopen: the counts stay as they were until the next catch, price change or switch | [docs/checklists/tech-debt-batch.md](../../docs/checklists/tech-debt-batch.md), step 6, checked through step 8 | **Checked** 2026-11-29 (build 71139): with the page left selected, the settings closed, Auctionator's update notice hidden by a `/run` (no event the page listens to) and the settings opened again, the page showed "This version of Auctionator is not supported." at once: it got `OnShow` on the reopen. The other half (no count while the panel is closed) has no visible effect and rests on the game's `IsVisible`; marker removed |

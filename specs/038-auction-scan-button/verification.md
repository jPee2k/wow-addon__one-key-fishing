# Verification: The Scan Button on the Auction House

The assumptions only the game can confirm; the code carries a `-- VERIFY(<id>)` marker for each until the author
confirms it in game or accepts it without a check. Steps: [quickstart.md](quickstart.md), "In game", and
`docs/checklists/auction-scan-button.md`.

| ID | Where | Assumption | How to check | Status |
|---|---|---|---|---|
| V116 | `UI/AuctionButton.lua`, the drag | The drag registered in a press's own `OnMouseDown` (only with Shift, read once at that press: a Shift let go before the mouse moves still drags) applies to that press, and a plain click that moves the mouse a little still clicks; dropped over the item list the button stays in front (frame level +100; the auction house's dialogs, at 1000 and more, stay above it). A Shift drag of the button (a child of `AuctionHouseFrame`, made movable) moves it with the mouse; the click that may follow the release is swallowed by the press's own Shift (`shiftPress`, read again at the next left press), so no scan starts and the next plain click scans; after `StopMovingOrSizing` the re-anchor to the window's top right corner keeps it where it was released; the button is not left drawn pressed after the drag (the game sends `OnMouseUp` after `StartMoving`); noted, not relied on: whether a disabled button (a scan running) can be dragged, which is why the tooltip names the drag only while the button is usable | checklist step 3 | Open |
| V117 | `UI/AuctionButton.lua`, the clamp | With `SetClampedToScreen(true)` (set only at a chosen place and while dragging; the default place is not clamped, as in 1.9.0), a saved offset that would put the button off a smaller screen or UI scale leaves it on the screen | checklist step 6 | Open |

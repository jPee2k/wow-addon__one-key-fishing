# Verification: The "Fish" Tab on the Auction House

The assumptions only the game can confirm; the code carries a `-- VERIFY(<id>)` marker for each until the author
confirms it in game or accepts it without a check. Steps: [quickstart.md](quickstart.md), "In game", and
`docs/checklists/auction-scan-button.md`.

| ID | Where | Assumption | How to check | Status |
|---|---|---|---|---|
| V116 | the first design's Shift drag | (see `tasks.md`, "As built") | checklist of the first design, step 3 | Withdrawn: the drag failed in game on 2026-12-09 (after a plain press released outside the button, Shift drags stopped until the auction house closed); the design was replaced by the tab and the code removed |
| V117 | the first design's clamp | (see `tasks.md`, "As built") | not checked | Withdrawn with the first design |
| V118 | `UI/AuctionTab.lua`, making the tab | With `## OptionalDeps: Auctionator` and the tab made one frame after `PLAYER_INTERACTION_MANAGER_FRAME_SHOW` (Auctioneer), "Fish" comes after Auctionator's tabs, in the same row and look; without Auctionator, right after "Auctions" | checklist step 1 | Confirmed 2026-12-09: the row reads Buy, Sell, Auctions, Shopping, Selling, Cancelling, Auctionator, then "Fish" (in the Ukrainian translation) in the same look and line; the auction house opened on Buy with nothing above the window. Without Auctionator not checked (optional) |
| V119 | `UI/AuctionTab.lua`, the panel | LibAHTab's `SetSelected` (from the tab's click) hides the game's views, shows the panel and sets the title; a game tab brings its view back and hides the panel; using the tab leaves no taint: after a reopening, the bags, selling and a fight raise no blocked action | checklist steps 2 and 4 | Confirmed 2026-12-09: the click showed the panel with the title "OneKeyFishing", the game's tabs brought their views back; a scan ran across the tab switches; after the tab was used, the auction house reopened on Buy, an item was listed from the bags and a fight followed with nothing blocked (`/okf debug`: no error or blocked action, "auction tab: on, made") |
| V120 | `UI/AuctionTab.lua`, hiding while selected | (the first plan: `AuctionHouseFrame:SetDisplayMode(AuctionHouseFrameDisplayMode.Buy)` from addon code when the tab hides while selected) | none | Withdrawn in the review of 2026-12-09, before any check: that function runs `PanelTemplates_SetTab`, the bag taint of research R3; the tab now stays until its panel hides, and the call is gone |

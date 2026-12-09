# Quickstart: The "Fish" Tab on the Auction House

**Feature**: [spec.md](spec.md) | **Contract**: [contracts/auction-tab.md](contracts/auction-tab.md) | **Data**:
[data-model.md](data-model.md)

## Run

```text
npm run check
npm test -- fish_tab             # while building; the full npm test once at the end (constitution V)
npm run dev                      # package the working folder; restart the game (new files, a TOC change)
```

## What the tests prove

| Test | Proves (spec) |
|---|---|
| `tests/ui/fish_tab_test.lua` (named after its subject: a name after `UI/AuctionTab.lua` is reserved for the module's own test file by `npm run check`) | the real LibAHTab loads from the TOC; the first opening makes the tab "Fish" one frame after the interaction event, never a second one; nothing is written into `AuctionHouseFrame.Tabs`; the setting off or Auctionator's prices: no tab made, or the made tab hidden (FR-001, FR-009, FR-010) |
| same | a click on the tab: the game's views hidden, the panel shown, the title "OneKeyFishing"; another tab's mode back: the panel hidden; the addon never selects the tab by itself (FR-002, FR-004) |
| same | the panel's button scans and follows `Auction.CanScan`; the status line shows the progress, "not answering" and the reason; the source and counts lines are the page's texts; all redrawn on `AUCTION_STATE` / `PRICES_CHANGED` while shown (FR-003) |
| same | the tab that must hide while selected (Auctionator's prices turned on, the setting off) stays until the player picks another tab, and the addon changes no view (R7); the setting switched with the auction house open hides or shows the tab at once; a library that raises an error leaves a log entry and no broken panel (U1 of the analysis) |
| `tests/ui/scan_buttons_test.lua` | the statistics window's scan button, the minimap entry and `/okf scan` unchanged with the setting off (FR-008); a pointer resting on a scan button as a scan ends gets its tooltip, a frame over the button keeps its own (kept from the first design's review, no FR of its own) |
| `tests/ui/auction_page_test.lua` | the checkbox (default on), the line only with the checkbox off and no Auctionator; the checkbox disabled with Auctionator's prices, keeping its value, active again when they are off; no "Reset position" (FR-005, FR-006, FR-007, FR-009) |
| `tests/core/report_sections_test.lua` | `/okf debug` names the tab's state |

## In game (`docs/checklists/auction-scan-button.md`)

1. Open the auction house: it shows "Buy"; the last tab is "Fish", after Auctionator's; nothing above the window (V118).
2. Click "Fish": the panel, the title "OneKeyFishing", the button, the status, the last scan, the counts; click "Buy":
   the game's view back (V119).
3. Scan from the panel: the progress, then the new scan time.
4. Close and reopen: "Buy" again. Open the bags, sell an item, then a fight: no "Interface action failed" (SC-005, V119).
5. Untick the checkbox: the line shows; reopen the auction house: no tab; tick: the tab is back.
6. Auctionator's prices on: no tab, the checkbox grey; off again: the tab at the next opening. (V120, the addon's own
   call back to Buy, is withdrawn: the addon no longer makes it.)

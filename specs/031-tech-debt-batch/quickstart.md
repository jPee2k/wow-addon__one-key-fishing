# Quickstart: Tech Debt Batch for 1.8.1

## Run

```sh
npm run check
npm test
```

Both pass. Each test below fails on 1.8.0 (`git stash` the addon change, keep the test) and passes with the fix.

## What the tests prove

| Item | Test | Proves |
|---|---|---|
| FR-001 to FR-003 rows | `tests/ui/stats_layout_test.lua` (new), `tests/ui/stats_window_test.lua` | no camp bonus cast and no proc: the Results rows follow each other without gaps, Money too; 8 "Top catches" lines, the 8th shown with 8 items; after the first bonus cast and the first proc: today's places (the layout test of spec 028 stands), 6 lines; a reset hides them and lays out again |
| FR-004 bottom row | `tests/ui/stats_buttons_test.lua` (new) | a scan button wide enough to wrap: shown, the window is 764 high and the left buttons sit at 40; with Auctionator's prices it is hidden, the window is 736 and they sit at 12; back again |
| FR-005 fallback | `tests/ui/windows_fallback_test.lua` | without the template both windows call `SetBackdrop` with the dialog backdrop |
| FR-006 page follows Stats | `tests/ui/auction_page_test.lua` | page shown, a catch counted: after the page's one-second tick the counts include it; a reset: they drop |
| FR-007 item data | `tests/ui/auction_page_test.lua` | a caught item without data counts as "without a price"; `GET_ITEM_INFO_RECEIVED` for it redraws, and it moves to its source; the event for another item does not redraw |
| FR-008 label | `tests/ui/auction_page_test.lua`, `npm run check` | the checkbox reads `L["Use auction prices for catch value"]` and switches `settings.auctionPrices`; the locales check finds the key in all ten files and the old one in none |
| FR-009 status | `tests/catch/prices_auctionator_test.lua` and `tests/ui/auction_page_test.lua` | `AuctionatorStatus` for no `Auctionator` table, a table without `API.v1`, an API without `RegisterForDBUpdate`, a working one, a failed call; the page's note for each |
| FR-010 stack | `tests/core/blocked_saved_test.lua` (new) | a saved blocked-action entry of this version and the same block before `ADDON_LOADED`: the entry has count 2 and the newer stack; a saved Lua error entry and the same error before the load: count 2 and the first stack |
| FR-011 restore | `tests/catalog/best_places_ranking_test.lua`, `tests/ui/best_tab_test.lua` | `with` puts the values back after a failing body and raises the error; the faction tests use it and the files pass in any single-test run order |
| FR-012 harvest | `tests/tools/harvest_test.mjs` | an item only in one contribution's `l`: a lone-item line; an item's extra pieces per extra catch 3 times the others': a pieces line; a rank's extra pieces per catch 3 times the others': its line; no `l`: no new line |
| FR-013 helpers | `tests/ui/stats_window_test.lua`, `tests/ui/auction_page_test.lua`, `tests/ui/minimap_menu_test.lua`, `tests/catch/auction_price_test.lua` | both places show the same date text; with Auctionator's prices the scan button is hidden, the minimap menu has no scan entry, `CanScan` is false and `WhyNot` names Auctionator |

## In game (author, before the release)

Two `VERIFY` markers from the review, V84 and V85 ([verification.md](verification.md)). With the release build, the
author walks
[docs/checklists/tech-debt-batch.md](../../docs/checklists/tech-debt-batch.md): the statistics window on a character
without a camp bonus or Luremaster (8 "Top catches", no gaps) and on one with them, the bottom row and a drag, and the
"Auction prices" page while fishing (the counts follow the catches) with its notes.

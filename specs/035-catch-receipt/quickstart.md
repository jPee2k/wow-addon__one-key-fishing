# Quickstart: The Catch's Value as a Receipt

**Feature**: [spec.md](spec.md) | **Contract**: [contracts/receipt.md](contracts/receipt.md)

## Automated (`npm test`, `npm run check`)

| Test file | What it proves |
|---|---|
| `tests/catch/receipt_record_test.lua` (new) | a catch adds pieces times `Prices.Get` to `worth` and `worthItems` of the session, the zone and the total; a later price (a new scan, another source, auction prices off) changes none of them; a new catch adds at the new price; `Σ worthItems = worth`; Gold per hour's input is the recorded sum; an item without any price adds 0 (story 1) |
| `tests/catch/receipt_talent_test.lua` (new) | the Luremaster extras' value goes into `talentWorth` and stays inside `worth`; it does not move with prices (FR-004). `tests/catch/stats_talent_test.lua` keeps passing through `Stats.GetTalentValue` |
| `tests/catch/receipt_open_test.lua` (new) | open or closed at the catch by research R6 (fresh price, old price, no price, few lots, auction prices off, a bound item, a poor item); one re-pricing by a newer reliable own price, up and down, and no second one; few lots and "nothing on sale" leave the group open; 7 days close it at the recorded value; groups by item, zone, day and session; a re-pricing changes the zone and the total always, the session only for its own catches; the zone is the catch's, not the current one; a price learned while the character was away re-prices the group 2 s after the login; no auction request is sent (story 2, FR-011, FR-023) |
| `tests/catch/receipt_auctionator_test.lua` (new) | `Prices.IsFresh` and `IsNewer` with Auctionator's age: age 0 and 1 are fresh, age 2 is not; a week-old price refreshed is newer at a later day; an age that only grew is not; a changed price is newer whatever the age; no price at the catch: any later price is newer; no age function: fresh, the catch closes at once; a failing age call is logged once and leaves Auctionator's prices in use |
| `tests/catch/receipt_unknown_test.lua` (new) | a catch of an item without data is open with `u`, the data is asked for (`item_load_requests`); when it comes the catch takes the vendor price and is closed or left open by R6; it survives a reload of the saved tables and is asked for again; after 7 days it closes as it is (story 4) |
| `tests/catch/receipt_snapshot_test.lua` (new) | buckets with counts and no sums become `"pending"` with `unpriced`; the values read at today's prices until the run; catches made meanwhile are not valued twice; the run waits for the items' data, values every bucket and the Luremaster extras, removes the tables and stamps the time; after it prices move nothing; 30 s without the data values what is known and lists the item in `missing`; a character without items is marked done with no request; a second login does nothing; the run sends no auction request (story 3) |
| `tests/catch/receipt_snapshot_wait_test.lua` (new) | a `"pending"` snapshot loaded from the saved tables is not copied again; the unknown items are asked for 20 per frame step; 30 s without the data values the known items and leaves the unknown ones apart, read at today's prices and listed in `missing`; when an item's data comes it is valued once and leaves the list; "Reset all" drops the list |
| `tests/catch/receipt_snapshot_later_test.lua` (new) | at a later login, an old item that waits and that the client has cached by then is valued at once, one still unknown is asked for and valued when its data comes; the tables and the report line go when nothing waits |
| `tests/catch/receipt_unloaded_test.lua` (new) | an open group whose item the client has not loaded waits for the data (asked for once per session) instead of taking a price without the vendor price; a group past its 7 days closes all the same; when the data comes it is re-priced at the higher of vendor and auction |
| `tests/catch/receipt_missing_file_test.lua` (new) | without `Catch/Receipt.lua` (an update without a game restart): a catch with two loot slots counts both, the values read at today's prices, the statistics window opens, the report's section asks for a game restart, no error is logged, and the snapshot state stays nil for the next full login |
| `tests/catch/receipt_robust_test.lua` (new) | an error while one item of a catch is valued leaves every count of the catch and is logged once; a known catch that joins the group of an unknown one values the earlier pieces too; a session reset in the second of a catch keeps the sessions apart; the last wait of an unknown item past its 7 days closes it even when its timer runs a moment early; a catch closed at once of an item whose earlier catch waits for its data values that earlier catch too; without `C_Item.IsItemDataCachedByID` the item's data answers (no unknown item, no error); with `Receipt.lua` loaded a nil snapshot state counts a catch once |
| `tests/catch/receipt_early_test.lua` (new) | an item data event before the addon's own ADDON_LOADED raises no error; an item data event, a price notice and a catch of a known item before the login's run change no open catch; the run then does it |
| `tests/catch/receipt_reset_test.lua` (new) | a character without catches is `"none"` at the login with no data request; "Reset session" empties the session's sums and leaves the zone, the total and the groups; "Reset all" empties the sums and the groups and sets the snapshot to `"none"` |
| `tests/ui/stats_value_test.lua` (new) | the Value and Gold per hour cells show the recorded value; a Top catches line shows the item's recorded sum without the "few lots" mark; the Value row's tooltip has the price rule and the receipt line, and the open line only while pieces are open |
| `tests/core/report_sections_test.lua` | the "Catch value" section: the snapshot's three states, the missing items, the open groups |
| `tests/catch/prices_*_test.lua`, `tests/catch/auction_*_test.lua`, `tests/ui/here_*`, `tests/ui/catalog_*`, `tests/ui/best_tab_*` | unchanged and passing: the price rule and the other price views do not change (FR-022) |

Each new behaviour test fails on 1.8.3 (the value there follows today's prices).

## In game (`docs/checklists/catch-receipt.md`, after the build)

A game restart first (a new file in the TOC). `/okf debug` section "Catch value" beside the statistics window.

1. **The snapshot.** Before the update note the all-time Value. After the first login with the update the report
   says `snapshot: done`, the all-time Value agrees with the noted one at that day's prices, and a scan (or
   Auctionator's scan) does not change it. (V98)
2. **A closed catch.** Scan, then catch a fish: Value goes up by its price; the report says `open: none`. Scan again
   later: Value does not move.
3. **An open catch, the own scan.** With auction prices on and a price older than a day (or an item never scanned),
   catch it: the report shows a group, the Value row's tooltip the waiting line. Press the addon's scan: Value changes
   once to the fresh price, the group and the line are gone. A second scan changes nothing.
4. **An open catch, Auctionator.** The same with Auctionator's prices in use and its search of the item; the report's
   "Auction prices" section shows the age function present. (V97)
5. **Few lots.** Catch an item that is on sale in few lots, then scan: the group stays open.
6. **Another character.** With an open catch on the fisher, scan on another character, log the fisher in: the catch
   is re-priced at the login.
7. **An unknown item**, when one turns up (a first catch of a hidden item): the report counts it under "unknown
   items" until its data comes. (V96)
8. **Resets.** "Reset session": the session's Value is 0, the total stays. On a test character "Reset all": every
   Value is 0 and `open: none`.
9. Top catches lines add up to the all-time Value when the list shows every item (a character with few items).

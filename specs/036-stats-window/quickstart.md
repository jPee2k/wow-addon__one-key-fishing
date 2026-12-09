# Quickstart: Best Catches and the Compact Statistics Window

**Feature**: [spec.md](spec.md) | **Contract**: [contracts/stats-window.md](contracts/stats-window.md)

## Automated (`npm test`, `npm run check`)

| Test file | What it proves |
|---|---|
| `tests/catalog/best_catches_orders_test.lua` (new) | the three orders in both buckets: a blue item caught once above a common fish caught 600 times (Quality), inside a quality the higher price per piece first, an unknown quality last; a 5 g item caught once above a 2 c fish caught 1000 times and its price per piece, not its sum (Price); reliable chances lower first, then the little-data items lower first, then the items not in the index (Rarity); ties by name, then ID; no junk in any order, quest items and containers kept; a Luremaster extra counts as a piece; the price per piece follows `Stats.GetItemValue` (an open catch re-priced moves it); an empty bucket gives no rows (story 1, FR-003 to FR-008) |
| `tests/catalog/best_catches_building_test.lua` (new) | under Rarity before the default index is ready: `"building"` and the rows in the Quality order; ready: the Rarity order; the other orders never ask the catalog for its state or a chance (FR-006, R5) |
| `tests/catalog/best_catches_settings_test.lua` (new) | the defaults; `SetOrder` / `SetBucket` save a known value once and fire `SETTINGS_CHANGED` with the key, an unknown or the same value does nothing; a saved unknown value reads as the default; the choice is in the account's table (another character reads it) (FR-010) |
| `tests/ui/stats_best_list_test.lua` (new) | the title names the bucket; the two buttons open the addon's radio menus with the choices marked, a click calls the setter and the list redraws; the right column: the price per piece, "-" for 0, the catalog's chance text; the tooltip's three lines; Shift-click gives the link; the grey lines (empty session, also a session of junk only; empty all time; building) and the list by itself once the index is ready; the menus in a fight (story 1, FR-026) |
| `tests/ui/stats_layout_test.lua` (changed) | with every optional row shown 5 lines and Zones in their place of 1.8.4; each hidden row adds a line, 9 with all four hidden; no line below Zones' header; the Scan button's wrap moves neither the list nor Zones; fewer items than lines leave the rest empty; `ListLines` (story 2, FR-011, SC-002) |
| `tests/ui/stats_compact_fold_test.lua` (new) | the fold button on every tab folds in place (the top left corner kept) and unfolds to the tab that was open; the compact size (at most three quarters of the width, a quarter of the height); the four numbers follow a catch, a miss, the time each second, a price change and "Reset session"; the icons in the chosen order with their counts ("12k" above 9999), junk left out; the grey line with nothing caught (also a session of junk only); the wheel and the arrows move by one icon, an arrow only while there is more on its side, the offset kept while items come and 0 when the view shows again; the icon's tooltip and Shift-click; a long label widens the window; fold, unfold, the wheel, the arrows and close in a fight (story 3, FR-013 to FR-017, FR-021, FR-026, SC-003, SC-004) |
| `tests/ui/stats_compact_saved_test.lua` (new) | the fold state and the dragged place survive a reload of the saved tables and serve another character; `Toggle` opens in the saved state; a named tab (`OpenStats`, `OpenCatalog`, `OpenBest`) unfolds and saves it, also on a closed window saved folded; the window's name leaves `UISpecialFrames` while folded and comes back once on unfold; a place off the screen is moved back on, and an unfold near the bottom keeps the window on it (`OnScreen`) (FR-018 to FR-020a, SC-005) |
| `tests/ui/stats_compact_mode_test.lua` (new) | the switch's default; `MODE_CHANGED(true)` opens a closed window folded and leaves `statsFolded` as it was; `MODE_CHANGED(false)` closes only that window, not one the player opened, unfolded (by the button or a named tab) or closed and reopened; the next `MODE_CHANGED(true)` opens it again after the player closed it; a second `MODE_CHANGED(true)` opens nothing more; the resume after a `/reload` opens it; the switch off: nothing opens or closes; the open and the close in a fight (`InCombatLockdown` true) (story 4, FR-022 to FR-024, FR-026, SC-006) |
| `tests/ui/settings_main_test.lua` (new) | the switch is in the second column right after the session timer, checked by default, and fires `SETTINGS_CHANGED("compactWithMode")` (FR-024) |
| `npm run check` (the locale check) | the eleven new texts in all nine translations, the removed one gone everywhere; the layers (`Catalog/BestCatches.lua` names no UI module) |
| `tests/ui/stats_*`, `tests/ui/windows_*`, `tests/ui/minimap_*` | unchanged and passing: the table, the value cells (spec 035), the window's tabs and fallbacks, the minimap menu |

Each new behaviour test fails on 1.8.4 (the list there is by count, all time only; no compact view).

## In game (`docs/checklists/best-catches.md`, after the build)

A game restart first (two new files in the TOC).

1. **The orders.** On a character with a long history: Quality, Price and Rarity under All time and Session; the top
   lines make sense, no junk; right after a login Session shows its grey line, Rarity "Counting the catch..." for some
   seconds, then the list. Both choices survive a `/reload` and are the same on another character.
2. **The room.** With and without the camp bonus and Luremaster rows (a character with each), and with the Scan button
   on its own row (a long language): the list fills down to Zones, nothing overlaps.
3. **Fold and unfold** on each tab: in place, the tab comes back; the state and the place survive a `/reload`, a login
   and another character; a minimap menu entry unfolds. (V106: the compact window looks right, the arrows show.)
4. **The compact row**: icons and counts in the chosen order, the wheel and the arrows with more than 11 items, a
   tooltip, Shift-click into the chat, the grey line before the first catch.
5. **Escape** closes the full window and leaves the compact one (the game menu opens); then a fight with a raid marker
   and spells: no "Interface action failed", nothing in `/okf debug`'s blocked actions. (V105)
6. **Fishing mode**: entering opens it folded, leaving closes it; an unfolded or a hand-opened window stays; the switch
   off; a `/reload` while fishing; a fight that ends fishing mode.
7. **Languages**: German, French and Ukrainian: the list's title, the menus, the grey lines and the compact labels fit (the
   window widens).

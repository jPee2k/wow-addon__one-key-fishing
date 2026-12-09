# Research: Tech Debt Batch for 1.8.1

All findings come from the code on `develop` after release 1.8.0 (2026-11-29). Nothing here needs the game: every
decision rests on code that runs in the tests (`tests/wow.lua` stubs).

## R1. The statistics table's rows (FR-001 to FR-003)

**Today**: `CreateTable` (`UI/StatsFrame.lua`) places every row of `ROWS` once, at a fixed `y` from the table header
(`-106`): a section header costs `LINE_HEIGHT + SECTION_GAP` (24 px), a row `LINE_HEIGHT` (18 px). `ShowBonusRows`
only shows or hides the label, the hover frame and the three cells of the `bonusOnly` rows (`bonusCasts`,
`bonusCatches`) and the `talentOnly` rows (`talentPieces`, `talentValue`). "Top catches" starts at `tableBottom - 34`
and has `TOP_ITEMS = 6` lines; "Zones" follows at `itemsY - (TOP_ITEMS + 1) * 18 - 12`. The window is 736 high.

The hidden rows come in pairs (the two camp rows show together, the two Luremaster rows show together), so 0, 2 or 4
rows are hidden.

**Decision D1**: keep the widgets `CreateTable` makes, and add `Layout(shown)`, which walks `ROWS` again and anchors
each section header, divider, label, hover frame and cell from the shown rows only (`ClearAllPoints` + `SetPoint`).
"Top catches" gets `min(8, 6 + hidden)` lines (8 line frames are made, the rest hidden), and "Zones" follows the last
of them. `Layout` runs at creation and in `ShowBonusRows` when the set of shown rows changed since the last layout (a
signature of the two flags), so a refresh that changes nothing moves nothing.

**Rationale**: with every row shown, the layout is exactly today's (6 lines, "Zones" at the same place), so the
fullest case is the one already checked in game; any hidden pair frees 36 px, two "Top catches" lines. 8 is the
count of 1.5.0 to 1.7.2, agreed with the author; with all four rows hidden "Zones" moves up 36 px and the room above
the buttons grows by as much.

**Alternatives**: a smaller window when rows are hidden (rejected: the window would change size on the first bonus
cast); up to 10 lines with all four hidden (rejected: not what was agreed; the 8th line is already the 1.5.0 count);
rows created on demand (rejected: more code for the same result).

## R2. The bottom button row (FR-004)

**Today**: `Create` decides once whether "Scan auction prices" wraps to a row of its own (`StatsFrame.ButtonRows`); if
it does, the window grows by 28 px and the three left buttons move up a row. `ns.UpdateScanButton` hides the button
while the prices come from Auctionator, but the row stays.

**Decision D2**: `LayoutButtons()` in `UI/StatsFrame.lua` places the four buttons and sets the window's height from
two facts: whether the scan button wraps (from the widths, as today) and whether it is shown. Wrapping and shown: the
height is 736 + 28, the left buttons at 40, Scan at the bottom left; otherwise: 736, the left buttons at 12, Scan at
the bottom right when shown. The local `UpdateScanButton` of the window calls it after `ns.UpdateScanButton`, and
`Create` calls it once. The width stays as `ButtonRows` gives it.

**Rationale**: one place decides the bottom row; the button's visibility is already decided by one call.

**Alternatives**: hide only the strip by moving the left buttons and keeping the height (rejected: the empty strip is
the window's extra height).

## R3. The statistics window's fallback background (FR-005)

**Today**: `UI/CopyWindow.lua` creates its fallback (`BackdropTemplate`) with a dialog backdrop; `UI/StatsFrame.lua`
creates the same fallback without `SetBackdrop`.

**Decision D3**: `ns.CreateWindow(width, height)` in `UI/Widgets.lua` creates the frame with
`BasicFrameTemplateWithInset`, or the `BackdropTemplate` fallback with the copy window's backdrop, and sets its size;
both windows call it before `ns.SetupWindow`. Out of scope: the position (each window keeps its own `SetPoint`).

**Alternatives**: the backdrop in `ns.SetupWindow` (rejected: `SetupWindow` sets behaviour, not the frame's look, and
would have to guess whether the template was used).

## R4. The "Auction prices" page while it is shown (FR-006, FR-007)

**Today**: the page's `Sync` runs on `OnShow`, on `PRICES_CHANGED` and on the two switches' `SETTINGS_CHANGED`. A
catch changes `Stats.GetVersion()`, which nothing on the page reads. Its counts come from `Prices.CountSources()`,
which counts an item without item data as sellable with no vendor price ("none").

**Decision D4**: the page keeps the Stats version it last drew; an `OnUpdate` on the page (it runs only while the page
is shown) checks it once a second and calls `Sync` when it changed. **Decision D5**: the page listens to
`GET_ITEM_INFO_RECEIVED` and calls `Sync` when it is shown and the item is in `Stats.GetTotal().items` (the same test
as the statistics window's handler, `success` true).

**Rationale**: the statistics window follows the Stats version by its tick in the same way; a message for every catch
(a new message on the bus) is not needed. A once-a-second check of a number costs nothing.

**Alternatives**: a new `STATS_CHANGED` message (rejected: a new message for one listener; the version is the existing
contract); redraw on every `GET_ITEM_INFO_RECEIVED` (rejected: the auction house and the bags send many).

## R5. The switch label (FR-008)

**Decision D6**: the English key `"Use scanned auction prices for catch value"` is replaced by `"Use auction prices
for catch value"` in `Locales/enUS.lua` and the nine translations (each rewritten without "scanned"), and in
`UI/Settings.lua`. The setting stays `settings.auctionPrices`, switched by `Prices.SetAuctionPrices`. The manual
(`OneKeyFishing/README.md`, three places) follows.

## R6. "Not supported" for an Auctionator of another shape (FR-009)

**Today**: `Prices.HasAuctionator()` is false when `Auctionator.API.v1` is missing, when it lacks
`GetAuctionPriceByItemID` or `RegisterForDBUpdate`, or after a failing call; the page then says "Auctionator is not
installed." (or the failure line).

**Decision D7**: `Prices.AuctionatorStatus()` returns `"ready"`, `"failed"` (a call failed this session),
`"unsupported"` (the global table `Auctionator` exists but has no `API.v1` table, or one without a needed function) or
`"missing"` (no `Auctionator` table: not installed or disabled for this character). `HasAuctionator()`
stays `status == "ready"`. The page's note: `failed` the failure line, `unsupported` the new text "This version of
Auctionator is not supported.", `missing` "Auctionator is not installed.". The UI keeps reading Auctionator only
through `Prices` (CLAUDE.md, cross-module rules).

**Alternatives**: the UI reads `Auctionator.API.v1` itself (rejected: breaks the rule that only `Prices` touches it).

## R7. The newer stack of a blocked action (FR-010)

**Today**: `AttachErrorLog` (`Core/Core.lua`) keeps the saved entries of the current version and adds the ones
recorded before `ADDON_LOADED` through `AddError`, which counts into the saved entry and keeps its stack.
`ns.RecordEntry` (blocked actions) writes the newer stack after `RecordError`, so later blocks already keep the
newest stack.

**Decision D8**: a set of the three blocked-action contexts (`ADDON_ACTION_FORBIDDEN`, `ADDON_ACTION_BLOCKED`,
`INTERFACE_ACTION_BLOCKED`) in `Core/Core.lua`; `AttachErrorLog` copies the earlier entry's `stack` into the merged
one for those contexts only. A Lua error keeps its first stack.

**Test**: a new file `tests/core/blocked_saved_test.lua` instead of `tests/core/blocked_test.lua` named in the spec's
input (the saved log must be set before the files load, which `tests/core/blocked_test.lua` does not do): a saved
entry of the current version with an old stack, the same block before `ADDON_LOADED`, then the check; and the same for
a Lua error context, which keeps its stack.

## R8. The faction tests (FR-011)

**Today**: `tests/catalog/best_places_ranking_test.lua` sets `GameData.ZoneFactions[3010]` / `[3009]` at file level and the
test maps 3991 and 3992 in a test, and clears them in its last test; `tests/ui/best_tab_test.lua` sets
`ZoneFactions[3301]` / `[3302]` and `ZoneLevels[3301]` and clears them at the end of the same test. `player_faction` is
set back to `"Horde"` at the end of most tests.

**Decision D9**: `with(changes, fn)` in `tests/wow.lua`: `changes` is a list of `{ table, key, value }`; it remembers
the old values, writes the new ones, runs `fn` under `xpcall`, writes the old values back (also on an error), and
raises the error again, so `test` still reports the failure. Globals such as `player_faction` and `map_types` go
through `_G`. Each faction test wraps its body in `with`, and fires `PRICES_CHANGED` inside it and again after it (the
rankings keep a zone's faction from when they were computed). A test of the helper (a failing body, then the values
checked) goes into `tests/catalog/best_places_ranking_test.lua`.

**Alternatives**: a `teardown` hook in `test` (rejected: every test file would carry state it does not need).

## R9. The harvest's outlier report and the Luremaster part (FR-012)

**Today**: `outlierReport` (`tools/harvest.mjs`) builds `itemOwners` and checks lone items and pieces per catch from
`cell.i` only. A cell's `l["<rank>"] = { c, i = { [itemID] = { extra catches, extra pieces } } }` (spec 028), already
checked by `checkTalent`.

**Decision D10**: (a) `itemOwners` also takes the item IDs of every rank's `l[rank].i`, and the lone-item check walks
them as well; (b) the pieces check runs on each `l[rank].i` entry against the other contributions' same rank and item
(pieces per extra catch, the same rule and thresholds as the catch part); (c) the extra pieces per catch of a rank
(the sum of its `i` pieces over its `c`) is compared with the others' at the same place and rank, with the same
`PIECES_MIN_CATCHES` and `PIECES_FACTOR`, and only when the others have extras there. Each case adds to the existing
reasons ("items nobody else reports", "pieces per catch ... times the others'"); no new reason text is needed except
"extra pieces per catch ... times the others'" for (c).

**Test**: `tests/tools/harvest_test.mjs`, one case each for (a), (b) and (c), and a contribution without `l` unchanged.

## R10. The two repetitions (FR-013)

**Decision D11**: `ns.FormatDateTime(seconds)` in `UI/Widgets.lua` (`date("%Y-%m-%d %H:%M", seconds)`), used by the
statistics window's values line and the settings page's source line. The debug report keeps its own stamp with
seconds (not shown to players).

**Decision D12**: `Auction.IsOffered()` in `Catch/Auction.lua`: the addon offers its own scan (false while the prices
come from Auctionator). `Auction.CanScan`, `Auction.WhyNot`, `ns.UpdateScanButton` and the minimap menu ask it instead
of `Prices.UsesAuctionator()`. The statistics window's values line keeps asking `Prices.UsesAuctionator()`: it names
the price source, not the scan.

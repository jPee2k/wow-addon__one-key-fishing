# Data Model: Tech Debt Batch for 1.8.1

Nothing saved changes. The states below live in memory only.

## Statistics window layout (`UI/StatsFrame.lua`)

| Field | Meaning |
|---|---|
| `shownKey` | the signature of the last layout: whether the camp rows and the Luremaster rows were shown (`"10"` and so on); nil before the first layout |
| `topCount` | the "Top catches" lines in use: `min(8, 6 + hidden rows)`; the frames beyond it stay hidden |
| `itemLines` | 8 line frames (was 6), made once |

Transitions: `Create` lays out with both groups hidden (no data yet). `ShowBonusRows` (each full refresh) computes the
signature from the total bucket (`bonusCasts > 0`, `talentProcs > 0`); a different signature lays the table, "Top
catches" and "Zones" out again. A statistics reset can hide a group again.

Positions (from the table header at `-106`, as today): a section 24 px, a row 18 px; "Top catches" header at the table's
bottom - 34; its lines 18 px apart; "Zones" at the "Top catches" header - (topCount + 1) x 18 - 12.

| Hidden rows | Table bottom moves up | Top catches lines | Zones moves up |
|---|---|---|---|
| 0 (both groups shown) | 0 | 6 | 0 (today's place) |
| 2 (one group hidden) | 36 px | 8 | 0 |
| 4 (both hidden) | 72 px | 8 | 36 px |

## Bottom button row (`UI/StatsFrame.lua`)

| Input | Height | Left buttons | Scan |
|---|---|---|---|
| wraps and shown | 736 + 28 | bottom left at 40 | bottom left at 12 |
| wraps and hidden | 736 | bottom left at 12 | hidden |
| no wrap | 736 | bottom left at 12 | bottom right at 12 (shown or hidden) |

`wraps` is computed once at creation from the button widths (`StatsFrame.ButtonRows`), as today.

## "Auction prices" page (`UI/Settings.lua`)

| Field | Meaning |
|---|---|
| `drawnVersion` | the `Stats.GetVersion()` of the last `Sync`; the page's `OnUpdate` (only while shown) calls `Sync` once a second when it differs |

`GET_ITEM_INFO_RECEIVED(itemID, success)`: `Sync` when `success`, the page is shown and the item is in
`Stats.GetTotal().items`.

## Auctionator status (`Catch/Prices.lua`)

| Status | When | Page note |
|---|---|---|
| `ready` | `API.v1` has `GetAuctionPriceByItemID` and `RegisterForDBUpdate`, no failed call | hidden |
| `failed` | a call failed this session (checked first) | "Auctionator failed this session: the addon's own scan is in use." |
| `unsupported` | the global `Auctionator` is a table, but `Auctionator.API.v1` is not a table or lacks one of the two functions | "This version of Auctionator is not supported." |
| `missing` | no global table `Auctionator` | "Auctionator is not installed." |

`Prices.HasAuctionator()` is `AuctionatorStatus() == "ready"`, so every price decision stays as it is.

## Error log entry at the attach (`Core/Core.lua`)

An entry recorded before `ADDON_LOADED` whose context and message match a saved entry of the current version is
counted into the saved entry (as today); if its context is one of `ADDON_ACTION_FORBIDDEN`, `ADDON_ACTION_BLOCKED`,
`INTERFACE_ACTION_BLOCKED`, the saved entry takes its `stack` too.

## Harvest: a cell's Luremaster part (`tools/harvest.mjs`)

`l["<rank>"] = { c, i = { [itemID]: { "1": extra catches, "2": extra pieces } } }` (spec 028), unchanged. The outlier
report reads, per rank: the item IDs (owners and lone items), each item's pieces per extra catch, and the rank's extra
pieces per catch (`sum of i pieces / c`).

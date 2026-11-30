# Contracts: the new and changed functions

## Addon

### `ns.CreateWindow(width, height)` (`UI/Widgets.lua`)

Returns a new frame under `UIParent` of that size: `BasicFrameTemplateWithInset` when the client has it, else a
`BackdropTemplate` frame with the dialog backdrop (`UI-DialogBox-Background`, `UI-DialogBox-Border`, tiled 32, edge 32,
insets 8). Sets no point and no behaviour: the caller anchors it and calls `ns.SetupWindow`. Used by the copy window
and the statistics window.

### `ns.FormatDateTime(seconds)` (`UI/Widgets.lua`)

`date("%Y-%m-%d %H:%M", seconds)`. The last scan's time in the statistics window's values line and on the "Auction
prices" page.

### `Prices.AuctionatorStatus()` (`Catch/Prices.lua`)

Returns `"ready"`, `"failed"`, `"unsupported"` or `"missing"` (data-model.md): `missing` only when there is no
global table `Auctionator`; a table without a usable `API.v1` is `unsupported`. Reads Auctionator's tables at each
call, never while the files load. `Prices.HasAuctionator()` keeps its meaning: `AuctionatorStatus() == "ready"`.

### `Auction.IsOffered()` (`Catch/Auction.lua`)

True when the addon offers its own auction scan: false while the prices come from Auctionator
(`Prices.UsesAuctionator()`). `Auction.CanScan()` is `IsOffered() and GetState() == "ready"`; `Auction.WhyNot()`
answers "Prices come from Auctionator." when not offered; `ns.UpdateScanButton` shows the button only when offered; the
minimap menu builds its scan entry only when offered.

### `StatsFrame` (unchanged API)

No new public function. `StatsFrame.ButtonRows(leftWidth, scanWidth, minWidth)` keeps its contract. The window keeps
`rowParts`, `cells`, `itemsHeader` and `itemLines` (now 8) for the tests.

## Test support

### `with(changes, fn)` (`tests/wow.lua`)

`changes` is a list of `{ table, key, value }` (a global as `{ _G, "player_faction", "Horde" }`). Remembers each old
value, writes the new values in order, runs `fn()`, then writes the old values back in reverse order, also when `fn`
raised an error, and raises that error again (so `test` reports it). Returns what `fn` returned.

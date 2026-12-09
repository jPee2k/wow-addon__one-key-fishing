# Contract: the "Fish" tab on the auction house

**Feature**: [spec.md](../spec.md) | **Research**: [research.md](../research.md) | **Data**: [data-model.md](../data-model.md)

## `UI/AuctionTab.lua` (layer 3)

No public function: the file listens to `PLAYER_INTERACTION_MANAGER_FRAME_SHOW` (Auctioneer), `SETTINGS_CHANGED`,
`PRICES_CHANGED` and `AUCTION_STATE`. It uses `LibStub("LibAHTab-1-0", true)` (nil: no tab): `CreateTab(id, panel,
L["Fish"], "OneKeyFishing")` once, through `ns.Safe` (the library asserts; an error goes to the error log of
`/okf debug` and leaves no tab), `GetButton(id)` to show or hide the tab, `DoesIDExist(id)`. A tab that must hide while selected stays until its panel hides (R7). It writes nothing into
`AuctionHouseFrame.Tabs`, calls no `PanelTemplates_SetNumTabs` / `SetTab` and never `AuctionHouseFrame:SetDisplayMode`
(which runs `SetTab`, R3).

## `UI/Widgets.lua`

| Function | Change |
|---|---|
| `ns.PriceSourceText()` | new here (moved from `UI/Settings.lua`): the source of the prices in use, with the last scan time |
| `ns.CatchCountsText()` | new here (moved): the character's own catch by price source (`Prices.CountSources`) |
| `ns.ShowReasonOnHover(button)` | back to the reason alone (the first design's `hint` and title line go) |
| `ns.SetReason(button, reason)` | unchanged since the first design: a tooltip the button owns is redrawn; a button that showed nothing and is the mouse motion focus shows its tooltip when a reason appears |
| `ns.UpdateScanButton(button)` | back to one argument (the first design's `hidden` goes) |

`Auction.IsOffered`, `Auction.CanScan`, `Auction.Scan` are unchanged: the statistics window's button, the minimap
menu's scan entry and `/okf scan` behave as in 1.9.0.

## The "Auction prices" page (`UI/Settings.lua`)

Rows of data-model "The page's rows", under the counts; their state set in `Sync`, which also runs on
`SETTINGS_CHANGED("auctionTab")`. The source and counts lines call the shared texts above.

## `Libs/` (third party, loaded first)

`Libs/LibStub/LibStub.lua` (public domain) and `Libs/LibAHTab/LibAHTab.lua` (MIT), each with its license file, from
their own repositories, unchanged. Outside the layers: nothing of the addon is in them, only `UI/AuctionTab.lua` uses
LibAHTab. Constitution 1.8.0: below layer 0, exempt from the ASCII and 120-character rule as unchanged copies, not
from the packager keyword rule; `npm run check` skips their style, layer and ASCII rules and keeps the TOC check.

## Messages

No new message. `SETTINGS_CHANGED` gets the key `"auctionTab"` (no longer `"auctionButton"`).

## Texts (enUS keys, nine translations each)

New: `"Show the Fish tab on the auction house"`. Reused: `"Fish"`, `"Scan fish prices"`, `"Scanning %d/%d"`, `"Auction
house not answering"`, `"The scan stays in the statistics window, the minimap menu and /okf scan."`. Removed: `"Show
the scan button on the auction house"`, `"Reset position"`, `"Shift + drag to move"`.

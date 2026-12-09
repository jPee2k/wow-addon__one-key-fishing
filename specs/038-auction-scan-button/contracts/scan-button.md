# Contract: the scan button on the auction house

**Feature**: [spec.md](../spec.md) | **Research**: [research.md](../research.md) | **Data**: [data-model.md](../data-model.md)

## `ns.AuctionButton` (`UI/AuctionButton.lua`, layer 3)

| Function | Job |
|---|---|
| `AuctionButton.ResetPosition()` | `db.auctionButtonPos = nil`; the button, when made, back to the default anchor at once |

The button itself: made at the first `AUCTION_HOUSE_SHOW` (as in 1.9.0), placed by `db.auctionButtonPos` (R3), shown by
`ns.UpdateScanButton(button, hidden)` with `hidden` true while the setting is off; a Shift drag moves it (R4), and
the drag ends at the first of `OnDragStop`, `OnHide` and the button disabled mid-drag (`Update`); `button.hint` is
"Shift + drag to move" while a scan can start (`Auction.CanScan()`), nil otherwise.

## `UI/Widgets.lua`

| Function | Change |
|---|---|
| `ns.ShowReasonOnHover(button)` | the tooltip shows when `button.reason` or `button.hint` is set: the reason (white) first, else the button's own text as the title; the hint (grey) after |
| `ns.SetReason(button, reason)` | a tooltip the button owns is redrawn (keeping the hint); a button that showed nothing and is the mouse motion focus (`IsMouseMotionFocus`, research R4) now shows its tooltip |
| `ns.UpdateScanButton(button, hidden)` | the new `hidden` argument hides the button whatever `Auction.IsOffered()` says (the auction house button's switch); the statistics window's button passes none |

`Auction.IsOffered`, `Auction.CanScan` are unchanged: the statistics window's button, the minimap menu's scan entry
and `/okf scan` behave as in 1.9.0.

## The "Auction prices" page (`UI/Settings.lua`)

Rows of data-model "The page's rows", under the counts; their state set in `Sync`, which also runs on
`SETTINGS_CHANGED("auctionButton")`.

## Messages

No new message. `SETTINGS_CHANGED` gets the key `"auctionButton"`.

## Texts (enUS keys, nine translations each)

`"Show the scan button on the auction house"`, `"The scan stays in the statistics window, the minimap menu and /okf
scan."`, `"Reset position"`, `"Shift + drag to move"`.

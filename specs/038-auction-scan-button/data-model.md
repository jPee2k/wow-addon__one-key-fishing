# Data Model: The Scan Button on the Auction House

**Feature**: [spec.md](spec.md) | **Research**: [research.md](research.md)

Two new keys with defaults, filled by `ApplyDefaults`; nothing renamed, moved or reshaped; no `DB_SCHEMA` bump. Nothing
in the character's DB.

## Saved (account, `OneKeyFishingDB`)

| Field | Values | Default | Written by | Read by |
|---|---|---|---|---|
| `settings.auctionButton` | boolean | `true` | the "Auction prices" page's checkbox (`CreateSettingCheckbox`: fires `SETTINGS_CHANGED("auctionButton")`) | `UI/AuctionButton.lua`'s `Update`; the page's `Sync` |
| `auctionButtonPos` | `{ x, y }`: the offset of the button's `BOTTOMRIGHT` from `AuctionHouseFrame`'s `TOPRIGHT`, whole pixels | nil (the default offset `-24, 2`) | `UI/AuctionButton.lua` at a Shift drag's end; `AuctionButton.ResetPosition` (nil) | `UI/AuctionButton.lua` when it places the button |

A place that is not a table of two finite numbers reads as nil (no bound on the size: a wide UI has offsets in the
thousands; the clamp keeps the button on the screen).

## The button's states (session only, `UI/AuctionButton.lua`)

| State | Meaning | Set | Cleared |
|---|---|---|---|
| shown | `Auction.IsOffered()` (not Auctionator's prices) and `settings.auctionButton` | every `Update` (`AUCTION_STATE`, `SETTINGS_CHANGED`, `PRICES_CHANGED`, its creation) | the same |
| `shiftPress` | the last left press began with Shift held: it may drag and its click never scans (a drag starts only from such a press, so the click of a drag's press scans nothing either) | every `OnMouseDown` of the left button (`IsShiftKeyDown()` at the press; the drag is registered only then; another button's press is ignored) | the next left `OnMouseDown` without Shift; read by `OnDragStart` and `OnClick` (Shift is not read again later) |
| `dragging` | a Shift drag started and has not ended | `OnDragStart` of a `shiftPress` while the button is enabled | the first of `OnDragStop`, `OnHide` (the place saved, the button re-anchored; nothing written when an edge reads nil) |

```text
                    Shift + press + move                 release / hide
  placed (anchored) ──────────────────────▶ dragging ─────────────────────▶ placed at the new offset
        ▲                                                                        │
        └──────────────────── Reset position (offset nil) ◀──────────────────────┘
```

## The page's rows (`CreateAuctionPage`)

| Row | Enabled | Shown |
|---|---|---|
| checkbox "Show the scan button on the auction house" | not `Prices.UsesAuctionator()` | always |
| line "The scan stays in the statistics window, the minimap menu and /okf scan." | (text) | checkbox off and not `UsesAuctionator()` |
| button "Reset position" | not `UsesAuctionator()` and `auctionButtonPos` saved | always |

# Data Model: The "Fish" Tab on the Auction House

**Feature**: [spec.md](spec.md) | **Research**: [research.md](research.md)

One new key with a default, filled by `ApplyDefaults`; no `DB_SCHEMA` bump. The first design's two keys
(`settings.auctionButton`, `auctionButtonPos`) leave the defaults without a migration: they were never in a release
(R9), and a copy left in the author's saved data is not read. Nothing in the character's DB.

## Saved (account, `OneKeyFishingDB`)

| Field | Values | Default | Written by | Read by |
|---|---|---|---|---|
| `settings.auctionTab` | boolean | `true` | the "Auction prices" page's checkbox (`CreateSettingCheckbox`: fires `SETTINGS_CHANGED("auctionTab")`) | `UI/AuctionTab.lua` (shown or not); the page's `Sync` (the line); `Core/Debug.lua` |

## The tab's states (session only, `UI/AuctionTab.lua`)

| State | Meaning | Set | Cleared |
|---|---|---|---|
| made | the library's tab and the panel exist (`LibAHTab:DoesIDExist`) | the first opening of the auction house with the tab wanted, one frame after the interaction event | never (the session) |
| shown | `settings.auctionTab` and not `Prices.UsesAuctionator()` | each opening; `SETTINGS_CHANGED`, `PRICES_CHANGED` | the same; while selected it stays until the panel hides (another tab picked, the window closed: the panel's `OnHide`), R7 |
| selected | the panel shows (the library's `SetSelected`, from the tab's click) | a click on "Fish" | a click on another tab, the window closing, the tab hidden |

```text
  auction house opens ──▶ (wanted, not made) make the tab a frame later ──▶ shown
          │                                                                 │ click "Fish"
          └──── (not wanted) no tab / hidden                                ▼
                                                    selected: panel shown, title "OneKeyFishing"
                                                                            │ another tab / close / hidden
                                                                            ▼
                                                               the game's view (Buy on the next opening)
```

## The panel's lines (`UI/AuctionTab.lua`, redrawn while shown)

| Line | Content | Source |
|---|---|---|
| button | "Scan fish prices"; enabled while a scan can start, the reason on hover | `ns.UpdateScanButton`, `Auction.Scan` |
| status | "Scanning n/m" / "Auction house not answering" / the reason a scan cannot start / empty | `Auction.GetState`, `GetProgress`, `WhyNot` |
| source | where the prices come from, with the last scan time | `ns.PriceSourceText()` (shared with the page) |
| counts | the catch's items by price source | `ns.CatchCountsText()` (shared with the page) |

## The page's rows (`CreateAuctionPage`)

| Row | Enabled | Shown |
|---|---|---|
| checkbox "Show the Fish tab on the auction house" | not `Prices.UsesAuctionator()` | always |
| line "The scan stays in the statistics window, the minimap menu and /okf scan." | (text) | checkbox off and not `UsesAuctionator()` |

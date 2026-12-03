# Contract: the receipt (`ns.Stats`, `ns.Prices`)

**Feature**: [spec.md](../spec.md) | **Data**: [data-model.md](../data-model.md) | **Research**: [research.md](../research.md)

## `ns.Stats` (`Catch/Stats.lua`, `Catch/Receipt.lua`)

| Function | Returns | Rule |
|---|---|---|
| `Stats.GetValue(bucket)` | copper | the bucket's recorded value; while the snapshot is pending, plus its unpriced pieces at today's prices. Never walks the items once the snapshot is done |
| `Stats.GetTalentValue(bucket)` | copper | the same for the Luremaster extras |
| `Stats.GetItemValue(bucket, itemID)` | copper | the item's recorded value in the bucket (0 for an item not in it) |
| `Stats.OpenPieces()` | pieces | the pieces that wait for a fresh auction price right now: the open catches, without those no price can reach (0 while auction prices are off; not a group past its 7 days; not one that waits for its item's data) |
| `Stats.DescribeReceipt()` | list of lines | the "Catch value" section of `/okf debug`, English |
| `Stats.ResetSession()`, `Stats.ResetAll()` | | as today; `ResetAll` also empties the open catches and sets the snapshot to `"none"` (it stays nil while `Receipt.lua` is not loaded) |

A bucket passed in is one of `Stats.GetSession()`, `Stats.GetCurrentZone()`, `Stats.GetTotal()` or an entry of
`Stats.GetZones()`. A table without the new fields (an old bucket, a test's own table) reads 0.

`Stats.GetVersion()` moves on a recording, a re-pricing, a re-valuing of an unknown item and the snapshot; the
statistics window follows it as today.

### Internals shared by the two files (`Stats.private`)

`ForEachLiveBucket(fn)`, `ZoneKey()`, `Changed()`, `OPEN_SECONDS` from `Stats.lua`; `Record(itemID, pieces,
talentPieces)` from `Receipt.lua`, called by the `FISH_CAUGHT` handler for each item of the catch when it is there.
No file outside `Catch/` reads `Stats.private`.

The four read functions above live in `Stats.lua`, the writers and `DescribeReceipt` in `Receipt.lua`: `Stats.lua`
works without `Receipt.lua` (an update without a game restart), reading every piece at today's prices while
`charDB.receipt.snapshot` is nil; with `Receipt.lua` loaded a nil state reads no piece (every catch is recorded).

## `ns.Prices` (`Catch/Prices.lua`)

| Function | Returns | Rule |
|---|---|---|
| `Prices.IsFresh(itemID)` | boolean | a fresh reliable auction price exists (own: not on few lots and at most 24 hours old, by its time; Auctionator: age 0 or 1 days, or no working age function). False with auction prices off |
| `Prices.IsNewer(itemID, since, ageThen, priceThen)` | boolean | a reliable auction price that came after `since` (research R4); `ageThen` and `priceThen` are what `Prices.Age` gave at that time. False without an auction price for the item and with auction prices off, so nothing is re-priced while the switch is off |
| `Prices.Age(itemID)` | days or nil, copper | Auctionator's age of the item's price and that price, when its price is the one in use for the item (the age nil without its age function); nil and 0 when Auctionator is in use without a price for the item; nothing when its prices are not in use |

Every Auctionator call stays in `pcall` with the caller name; a failing price call turns Auctionator off for the
session as today (`Fail`). A failing age call does not: the age function is not one the addon needs, so it is
logged once and then counts as missing for the session. Nothing of its data is kept except the age and the price of one item inside an open group, until that group is
closed.

`Prices.IsJunk(itemID)` (poor quality: nobody lists it at auction) is the test `Prices.CountSources` already made, now shared with the receipt.

`Prices.Get`, `Prices.GetAuction`, `Prices.FormatValue`, `Prices.CanAuction`, `Prices.CountSources` are unchanged.

## Messages

None new; none changes its arguments. The receipt listens to `PRICES_CHANGED`, `SETTINGS_CHANGED` (the keys
`auctionPrices`, `auctionatorPrices`) and the game's `PLAYER_LOGIN`, `PLAYER_ENTERING_WORLD`, `GET_ITEM_INFO_RECEIVED`,
`ITEM_DATA_LOAD_RESULT`.

## Rules for other code

- The value of the character's own catch is asked from `Stats.GetValue` / `GetTalentValue` / `GetItemValue`, never
  computed as a count times `Prices.Get` (a line for `CLAUDE.md`'s cross-module rules).
- The recorded sums and the open groups are written only by the statistics module: `Catch/Receipt.lua` records and
  re-prices, `Stats.ResetAll` empties them.
- The receipt sends no auction request and reads nothing of the player's auctions (FR-011, FR-023).

## The statistics tab (`UI/StatsFrame.lua`)

| Element | Before | After |
|---|---|---|
| Value, Gold per hour | `Stats.GetValue(bucket)` at today's prices | the same call, the recorded value |
| Luremaster value | `Stats.GetTalentValue(bucket)` | the same call, the recorded value |
| Top catches, a line's value | `Prices.FormatValue(itemID, count)` with the "few lots" mark | `ns.FormatMoney(Stats.GetItemValue(total, itemID))` |
| Value's tooltip | the price rule | the new text (research R10), and the open line while `Stats.OpenPieces() > 0` |

## The report (`Core/Debug.lua`)

A section "Catch value" after "Auction prices", its lines from `Stats.DescribeReceipt()` (research R11).

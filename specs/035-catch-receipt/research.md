# Research: The Catch's Value as a Receipt

**Feature**: [spec.md](spec.md) | **Pre-spec plan**: [catch-receipt-plan.md](../../docs/research/catch-receipt-plan.md)
(decisions D1 to D17)

Sources: **[Addon]** this repository as of 1.8.3; **[Client]** the author's interface export (build 1.60.1.70685).
The decisions below are the plan's; nothing in the technical context was left to clarify.

## R1. Where the receipt lives

- **Decision**: the statistics module `ns.Stats` gets a second file, `Catch/Receipt.lua`, loaded right after
  `Catch/Stats.lua`; the two share their internals through `Stats.private` (the live buckets, the zone key, the
  version bump). `Stats.lua` keeps the counts and the time; `Receipt.lua` keeps the money: recording, the open groups,
  the re-pricing, the snapshot, the report lines. `Catch/Prices.lua` answers the two questions about a price's age (R4).
- **Rationale**: the recorded sums are fields of the buckets `Stats` owns, so a second module table would need public
  writers into them. The split keeps `Stats.lua` readable (it is 307 lines today; the receipt is about as much again)
  and follows the rule for a module in several files (`CatchDB`, `Comm`, `Share`). Layer 1, the Catch area: no new
  folder, no new message.
- **Alternatives**: everything in `Stats.lua` (no TOC change, but one file with two jobs); a module `ns.Receipt` of its
  own (public bucket writers, a second version counter the window would have to poll).

## R2. What is saved

- **Decision**: three optional fields per bucket and one table per character ([data-model.md](data-model.md)):
  `worth` (copper), `worthItems[itemID]` (copper), `talentWorth` (copper); `charDB.receipt = { snapshot, open, missing }`.
  Until the snapshot is done a bucket also carries `unpriced[itemID]` and `unpricedTalent[itemID]`: the pieces the
  receipt does not hold.
- **Rationale**: new fields read as 0 or empty when missing, as `cut`, `bonusCasts` and `talentItems` were added: no
  `DB_SCHEMA` bump, no migration. `ApplyDefaults` creates `charDB.receipt`.
- **Money is whole copper**: the vendor price, the own scanned price (`RobustPrice` rounds) and Auctionator's price are
  whole numbers, so pieces times price is exact and the items' sums add up to the bucket's (SC-004) without rounding
  rules.

## R3. Recording a catch

- **Decision**: in `Stats.lua`'s `FISH_CAUGHT` handler, after the counts, each item of the catch is handed to the
  receipt with its pieces and its Luremaster pieces (the `sorted.talent[i]` that `AddTalent` already reads from
  `Luremaster.Sort(items, castID)`). The receipt takes `Prices.Get(itemID)` once and adds pieces times price to
  `worth` and `worthItems[itemID]`, and talent pieces times price to `talentWorth`, in the three live buckets.
- **Rationale**: one price per item per catch, the same number in the three buckets; the talent's extras stay inside
  `worth` (FR-004). `FISH_CAUGHT` keeps its arguments.

## R4. Fresh, reliable, newer: two questions to Prices

The source of an item's auction price is the third value of `Prices.GetAuction(itemID)`: `"auctionator"` or `"own"`
(Auctionator first, the own scan for an item it has no price for).

- **`Prices.IsFresh(itemID)`** (at the catch, FR-007): true when a reliable auction price at most 24 hours old exists.
  - own: `db.prices[itemID]` not on few lots and `time() - price.time <= 86400`;
  - Auctionator: it has a price and its age is 0 or 1 days, or its API has no working `GetAuctionAgeByItemID` (the
    price then counts as fresh; the catch closes at once). Age 1 is fresh because Auctionator counts whole days and
    files a price under the day its code loaded: a scan at 23:50 reads age 1 at 00:10, and so does a scan made after
    midnight in a session that began before it (seen in its source, review round 5). "Age 0 only" would leave such
    catches open, to be re-priced days later.
- **`Prices.IsNewer(itemID, since, ageThen, priceThen)`** (for an open group, FR-008, FR-009): true when the item now has a
  reliable auction price that came after the group's last catch. False when `Prices.GetAuction` gives no price (the
  item has none, or auction prices are off): an open group then only waits, and closes after its 7 days.
  - own: not on few lots and `price.time > since`. An answered search with nothing on sale writes only
    `db.priceScans` and leaves the old price with its old time (`Auction.lua`, `Settle`), so it is not newer; a price
    on few lots is written with a new time but is not reliable. Both leave the group open, as FR-009 asks.
  - Auctionator: it gives an age in whole days, no time. Its price changes only with a search or scan, so a price
    other than `priceThen` (its price at the group's last catch, saved in the group, R5) is a newer one (review round
    2); `priceThen` is 0 when Auctionator was in use and had no price for the item, so any price it gets later is
    newer (review round 3). Without a working age function the same price is no newer one, so open catches wait on
    instead of closing all at once when the function fails (third review of the final fix). For a refresh that found the same price there is the age: with `ageNow` its age today and `ageThen` its age
    at the group's last catch, the price is newer when `ageNow < ageThen + floor((now - since) / 86400)`. Without a new price the age only grows, by at least one per full day, so the test never fires by itself;
    a week-old price (`ageThen` 7) that was refreshed is found at any later login. A group made while Auctionator's
    prices were not in use (`ageThen` and `priceThen` nil; with them in use and no price for the item `priceThen` is
    0, and any price is newer) is closed by an Auctionator price when `(ageNow - 1) * 86400 <= now - since`: a price
    no more than a day older, in whole days, than the catch. The day of slack is `IsFresh`'s (review round 5):
    Auctionator files a price under the day its code loaded, so a price of minutes ago can read age 1. Accepted with
    it: a price from the evening before the catch can close such a group; it is the price a catch made at that moment
    would have been closed with (the third review of the final fix weighed this). No age function: a changed price
    closes, the same one waits, and a group made while its prices were not in use takes any of its prices. A nil age
    with a price (past Auctionator's history) reads as a very old price.
- **What the age alone would miss**: a price one day old at the catch and refreshed later that same day has, days
  later and before the catch's time of day, the very age an unrefreshed price could have. The changed price settles
  it. Left over: a refresh on the catch's day that found the same price reads as the old one until the catch's time
  of day comes round; the value is the same either way, so nothing is lost.
- **Alternatives**: "age 0 only" for Auctionator (misses every fresh price learned on another character the day
  before); comparing prices instead of ages (a fresh price equal to the old one would not close the group, and a later
  one would re-price it a second time); reading Auctionator's database (forbidden: only its public API).

## R5. Open groups

- **Decision**: `charDB.receipt.open` is a list of groups. A catch that must stay open (R6) joins the group with the
  same item, zone key, day (`floor(time() / 86400)`) and session (`session.started`), or starts one. A group holds its
  pieces `n` and value `v`, its talent pieces `tn` and value `tv`, the time of its last catch `t`, Auctionator's age
  and price at that catch `a`, `p` (nil when the price was not Auctionator's), and `u` when the item's data was
  missing at one of its catches (a later catch joins the same group, so a key never has two).
- **The session is part of the key**: a re-pricing changes the session's sums only for the catches of the running
  session (FR-008), and a group that mixed two sessions could not tell its pieces apart. A login a day keeps the
  number of groups at "item, zone, day"; a player who relogs often adds one group per session, still bounded by the 7
  days (SC-005).
- **Rationale for groups**: a player whose prices are a day old fishes hundreds of casts before a scan; one record
  per catch would be thousands of saved entries (the plan's D10).

## R6. Open or closed at the catch

In this order, for each item of a catch:

1. The client has no data for the item (`C_Item.GetItemInfo` nil): **open** with `u`; the receipt asks for the data
   (`C_Item.RequestLoadItemDataByID`) and records what `Prices.Get` gives now (the auction price, else 0).
2. Auction prices are off, or `Prices.CanAuction(itemID)` is false, or the item is of poor quality: **closed**.
3. `Prices.IsFresh(itemID)`: **closed**.
4. Else **open**.

## R7. The check of the open groups

- **When**: 2 s after the session's first `PLAYER_ENTERING_WORLD` (Auctionator's database is ready 1 s after the
  login, `Prices.lua`), and from then on, never before (an item data event while the addons load, or the early
  `PRICES_CHANGED`, comes before Auctionator's prices are ready and the session is made); on every `PRICES_CHANGED`, on `SETTINGS_CHANGED` of the two price switches, and for a group
  with `u` on `GET_ITEM_INFO_RECEIVED` / `ITEM_DATA_LOAD_RESULT` of its item. No auction request is ever sent (FR-011).
- **What**, per group, in this order. `u` without the data: it waits and its data is asked for once per session,
  also past its 7 days (recorded without the vendor price, "as recorded" would be no value at all, and after a long
  absence the data comes seconds after the login; review round 3). Past the 7 days the data gets `DATA_WAIT` (30 s,
  the snapshot's wait) from the session's first check, then the group is closed as it is: a group whose data never
  comes must not stay for good, with a new one joining it every day (review round 4). `u` and the data has come: re-value with `Prices.Get`, drop
  `u`, then close the group when its 7 days are over, when R6 steps 2 to 3 close it, or when the price of now is
  already one newer than the catch (`IsNewer`: the catch took it, so a later price would be a second re-pricing;
  review round 2); else it stays, with the `a` and `p` of its catch. Any other group: older than 7 days
  (`time() - t > 7 * 86400`): removed, its value stays. The item's data is not loaded (early in a session): it waits,
  its data asked for once per session; without the data the vendor price reads 0, so a re-pricing then could record a
  fresh auction price below the vendor price (review round 1).
  `Prices.IsNewer(item, t, a)`: re-priced and removed. Else it waits.
- **A re-pricing**: `newV = n * Prices.Get(item)`, `newTV = tn * Prices.Get(item)`; the differences go into `worth`,
  `worthItems[item]` and `talentWorth` of the total, of the zone bucket `stats.zones[z]` when it still exists, and of
  the session when `session.started == s`. Then `Stats`' version moves once for the whole check.
- **Whether an item's data is there** is asked with `C_Item.IsItemDataCachedByID` (already used by
  `Fishing/Gear.lua`), which sends no request; `C_Item.GetItemInfo` asks the server for every item that is not
  cached, which would undo the snapshot's pace of 20 requests per frame step (review round 3).

## R8. The snapshot of the old catches

- **Decision**: `charDB.receipt.snapshot` is nil (never looked at), `"pending"`, `"none"` (nothing old to value) or
  the `time()` it was done.
  - At `PLAYER_LOGIN` with nil: every bucket with items (the total, every zone, the session) gets `unpriced` and
    `unpricedTalent`, copies of its `items` and `talentItems`; the state becomes `"pending"`. A character with no items
    anywhere is marked `"none"` at once and nothing is asked (FR-017).
  - While `"pending"`: `Stats.GetValue(bucket)` is `worth` plus the unpriced pieces at today's prices (FR-015); the
    item's and the talent's values likewise. Catches made meanwhile are recorded by R3 and never enter `unpriced`, so
    nothing is valued twice (FR-016).
  - The run: 2 s after the first `PLAYER_ENTERING_WORLD` the receipt asks for the data of the unpriced items the
    client does not know, 20 per frame step (the catalog's pace), and looks again every second. When every item is
    known, or 30 s after the start (`DATA_WAIT`), each bucket's unpriced pieces of the known items are valued by
    `Prices.Get`, added to `worth`, `worthItems`, `talentWorth`, and leave the two tables. The state becomes the
    time; the version moves.
  - An item still unknown then is not written down without its vendor price (final review): its old pieces stay in
    the tables and read at today's prices, as before the update; its ID goes into `charDB.receipt.missing`. When its
    data comes (its event, or a later login at which the client has it; the data is asked for again at each login,
    20 per frame step) those pieces are valued once and the item leaves the list; an emptied table is removed.
  - A logout before the run ends keeps `"pending"` and the tables: the next login continues.
- **Rationale**: the copy is taken before any catch of the new code, so "what the receipt does not hold" needs no
  second set of counters for ever; after the snapshot the tables are gone.
- **The session bucket** is new at a login, so in practice only the total and the zones are valued; a `/reload` into
  the new code (no game restart) keeps the session, which is why it is copied too.
- **Alternatives**: valuing at `ADDON_LOADED` (most items unknown, Auctionator not ready: wrong for good); a piece
  counter per item kept for ever beside `items`; the open-group mechanism for old catches (they have no time).

## R9. What the views read

- `Stats.GetValue(bucket)` and `Stats.GetTalentValue(bucket)` keep their names and callers (`UI/StatsFrame.lua`); they
  now read the recorded sums (plus the unpriced part while pending) instead of walking the items through `Prices.Get`.
- `Stats.GetItemValue(bucket, itemID)`: the item's recorded sum, for the Top catches lines (FR-005) and for spec 036.
- The four read functions live in `Catch/Stats.lua`, so the window works when `Receipt.lua` is not loaded yet (an
  update without a game restart): with `receipt.snapshot` nil they read every piece at today's prices, the behaviour
  before the receipt, and `Record` is called only when it exists (review round 1); the report then asks for a
  restart. `Record` runs after every item of the catch is counted, each item through `ns.Safe` (review of the final
  fix).
- `Stats.OpenPieces()`: the pieces that wait for a price right now, for the Value row's tooltip: the open groups
  without those past their 7 days and those that wait for their item's data, and 0 while auction prices are off. The table's
  tooltip is one per row (a hover over the whole row, `ShowRowTooltip`), not per column, so the line shows the
  character's open pieces; the row's tip becomes a function for this one row.
- `Stats.DescribeReceipt()`: the report's lines (R11).
- The window already redraws on `Stats.GetVersion()` and on `PRICES_CHANGED` (`MarkDirty`): no new message.

## R10. Texts

Two new texts, each with nine translations. The old tooltip text of Value (`Items caught, at the higher of vendor
and auction price; with few lots listed, the vendor price.`) stays as the tooltip's first line: one text holding both
the price rule and the receipt would not fit a code line as a literal key (120 characters, and `npm run check` reads
a key only as one literal), and the nine translations of the rule stay valid.

- The receipt line, second in the tooltip: `Each catch keeps the price of the moment it was caught.`
- The open line, third and only while pieces are open: `Waiting for a fresh auction price (up to 7 days): %d`.

`Prices.FormatValue` and the "few lots" text stay for "What can be caught here". The "Values: ..." line is unchanged.

## R11. The debug report

A section "Catch value" of `/okf debug` from `Stats.DescribeReceipt()`, English, not localized:

- `snapshot: done <date>` / `snapshot: pending, <n> items wait for their data` / `snapshot: not needed`;
- `waiting for item data: <item IDs>` when `missing` is not empty;
- `open: <g> groups, <p> pieces, oldest <d> d <h> h` or `open: none`; `of them unknown items: <n>` when above 0.

## R12. Resets

`Stats.ResetSession()` makes a new session bucket (its sums start empty); groups of the old session no longer match
`session.started` and keep feeding their zone and the total. `Stats.ResetAll()` also empties `receipt.open` and
`receipt.missing` and sets `receipt.snapshot` to `"none"` (nothing old is left to value).

## R13. In-game assumptions (VERIFY)

| ID | Assumption |
|---|---|
| V96 | An item caught may have no data in the client at `FISH_CAUGHT`; `C_Item.RequestLoadItemDataByID` brings it, announced by `GET_ITEM_INFO_RECEIVED` or `ITEM_DATA_LOAD_RESULT` with the item's ID |
| V97 | Auctionator's `GetAuctionAgeByItemID` is there, returns 0 for an item right after its search or scan (1 in a session that began before midnight), and grows in whole days without one |
| V98 | 30 s after a login is enough for the data of a character's caught items to come, and Auctionator's prices are ready 2 s after the first loading screen |

Details and the checks: [verification.md](verification.md).

## R14. Tests and tools

- New tests in `tests/catch/` (the receipt's rules) and extensions in `tests/ui/` (the Value tooltip, the Top catches
  value) and `tests/core/report_sections_test.lua` ([quickstart.md](quickstart.md)). `tests/wow.lua` already has
  `item_prices`, `item_info_missing`, `item_load_requests`, `item_quality`, `item_bind`, the clock (`now`, `advance`)
  and the Auctionator stub; the stub gains an age per item.
- `Catch/Receipt.lua` goes into the TOC after `Catch/Stats.lua`; `tools/addon.mjs` and `.luacheckrc` need no new
  global (`C_Item.RequestLoadItemDataByID` is in use by the catalog).

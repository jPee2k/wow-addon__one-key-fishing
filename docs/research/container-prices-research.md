# The value of fished containers (research for spec 043)

**Status**: spec written on 2026-12-30 ([specs/043-container-prices](../../specs/043-container-prices/spec.md)), nothing
built. It is planned and built after spec 042 ([container-contents-research.md](container-contents-research.md)), whose
in-game check comes first. Both ship in one release.

Sources: **[Addon]** this repository as of 1.12.0; **[Assumed]** not checked.

## 1. The question

A trunk is valued like any item: by what a vendor or the auction house pays for it closed. What is inside counts for
nothing, so Value, the lists and the best places are too low wherever trunks and clams bite. With the contents of spec 042
an average can be worked out, and after an opening the real value is known.

## 2. How the addon values an item today [Addon]

- **One rule, one function**: `Prices.Get(itemID)` (`Catch/Prices.lua`), the higher of the vendor price and the auction
  price; an own auction price on fewer than 5 pieces or 3 lots does not count. The auction price is Auctionator's when it is
  in use, else the own scan's.
- **Its readers**: `Catalog/BestPlaces.lua` (the gold of a place, the share without a price), `Catalog/Catalog.lua` (the
  order by price), `UI/CatalogTab.lua` (the price cell), `UI/CatchHere.lua` through `Prices.FormatValue`,
  `Catch/Receipt.lua` (every recorded value) and `Catch/Stats.lua` (pieces older than the receipt). A change inside
  `Prices.Get` reaches them all.
- **The receipt** (`Catch/Receipt.lua`, spec 035, [catch-receipt-plan.md](catch-receipt-plan.md)): `private.Record` adds
  pieces times `Prices.Get` to the session, the zone and all time (`worth`, `worthItems`, `talentWorth`). A catch without a
  fresh auction price waits in `charDB.receipt.open`, in groups of item, zone, day and session: `i`, `z`, `d`, `s`, `n`
  pieces, `v` value, `tn` / `tv` the talent's part, `t` the last catch, `a` / `p` Auctionator's age and price, `u` no item
  data yet. The first newer price re-prices the group once (`Revalue`); after 7 days it is closed.
- **The groups are not single catches**: a group holds the pieces of a day and has one time. A container that waits for its
  opening needs its own order (the oldest first), so it cannot simply be one of these groups.
- **Rules that hold** (`CLAUDE.md`): only the statistics module writes the recorded sums; the value of the own catch is
  asked from `Stats.GetValue`, `GetTalentValue`, `GetItemValue`; no auction request is sent for the receipt; `Stats.lua`
  works without `Receipt.lua`.
- **The scan** (`Catch/Auction.lua`): the items come from the own catches and from `CatchDB.ScanItems` (the seed's, and
  others' under the rule of 3), handed over by `Auction.SetItemSource`; left out: bound items, the bundled list
  `GameData.AuctionUnanswered`, the scan guard's items. At least 0.6 s between requests. An unanswered request jams the
  auction house until the character logs out, so every item added is a risk
  ([auction-plan.md](../history/auction-plan.md)).

## 3. The decisions and what was turned down (the author's quiz of 2026-12-30)

| Question | Decided | Turned down |
|---|---|---|
| When | at once, everywhere, the best places included | a later spec, once there is data; only on the container's page |
| The rule | the highest of vendor, own auction price and average contents | the contents alone once there is enough data |
| From how many openings | 50, the limit of the chances | 20 (one dear item would move it too much) |
| The statistics | the average at the catch, the real value after the opening | the average for good (simpler, the first recommendation) |
| How long to wait for the opening | 7 days, as the receipt | 30 days (for collectors of locked chests); without end |
| Prices of what came out | wait for a fresh one, as fish do | the price known at the opening (simpler, the first recommendation) |
| In the lists | the container's row with a tooltip of what came out | the row alone; a row for every item taken out |
| The scan | also the items the pages show | only what the player took out; nothing |

Chosen while writing the spec, to be confirmed by the author: one value whatever the Source filter (FR-003), a container
inside a container at its own price (FR-004), the tooltip per bucket with at most 10 items (FR-015), the contents last in the
scan (FR-020), nothing for containers caught before the update (FR-014).

## 4. How a caught container's value moves

1. **The catch**: the highest of the three prices, into the session, the zone and all time.
2. **Its own fresh auction price**, if one comes before the opening: once, as for a fish.
3. **The opening within 7 days**: the oldest waiting container of the kind is settled; its value becomes the items at the
   value rule plus the coins. The value may go down.
4. **Fresh prices of the items taken out**: each once, within 7 days of the opening.
5. **No opening in 7 days**: the value stays.

Example, with made-up numbers: the average is 40 silver, a trunk is caught: Value +40 s. Opened, it holds cloth for 6 s and
4 s in coins: Value -30 s, the trunk now stands at 10 s. A fresh price makes the cloth 9 s: Value +3 s, the trunk at 13 s.

Known limits, accepted: containers of one kind cannot be told apart by origin, so opening a clam from a creature settles a
waiting caught one; a container opened by another character keeps its first value; one dear item lifts the average (100 gold
in 50 openings: 2 gold each).

## 5. Risks and notes for the plan

- **Layers**: `Prices` is layer 1, the contents are layer 2. The average must be handed down, as `Auction.SetItemSource` and
  `Pools.SetShared` do; `Prices.lua` names no module above it.
- **No circles**: the average of the contents needs a price function without the contents part, used for every item inside.
- **Speed**: `Prices.Get` runs for every row of a list and every item of every place. The average needs a cache, dropped at
  `PRICES_CHANGED`, `SETTINGS_CHANGED` of the price switches, `SHARED_DATA_CHANGED`, a new opening, and when item data comes.
- **Item data**: the vendor price of an item the client has not loaded reads 0. Hundreds of items inside containers were
  never seen by the client: their data must be asked for in steps (the catalog asks 20 per step), or averages start too low
  and climb.
- **The best places follow openings**: today a map is counted again when its stamp or the generation (kinds, prices) moves. A
  new average must move the generation, but not at every opening, or all places are counted again each time.
- **`Prices.CountSources` and the "few lots" mark** speak of auction prices; a container valued by its contents needs its own
  word there or stays out. The same for `Prices.FormatValue`.
- **The unpriced share** of the best places (`UNPRICED_MARK`, 0.25) asks `Prices.Get(itemID) <= 0`: a container with an average
  counts as priced even when some items inside have no price. Accepted, or the share taken along.
- **Gear with a random suffix** has one item ID and many market prices; the value rule asks by ID, so its price is a rough one.
- **Forged data**: only items shown under the rule of 3 count for the average and enter the scan, and one contribution's
  weight is limited; the pieces' and coins' bounds of spec 042 protect the value too.
- **Two waits at once**: a container may be in an open auction group and in the waiting list. When it is opened, its pieces
  must leave the group, or a later price of the closed container is added on top of the real value.
- **The sums must add up**: the difference goes into `worthItems[<container>]`, not under the items taken out, or the Best
  catches would show items that are no catches.
- **The talent's extras**: when one of two trunks of a catch is an extra, an order is needed for which is opened first.
- **"Reset all"** must empty the waiting list; "Reset session" only cuts the session.
- **What came out, per bucket**: the tooltip needs its own small tables in the session and all time (042's own record is
  account-wide and holds openings that were no catches).
- **The scan's length**: with 0.6 s per request at least, 100 new items are a minute or more. The real number is known only
  with data. Every answer missing is a jam, so the items last, the guard and the bundled list stay in force.
- **The manual and the changelog** promise today that only a catch without a fresh price can change: both texts need the
  containers' exception.

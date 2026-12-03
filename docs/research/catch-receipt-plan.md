# The catch's value as a receipt (plan for spec 035)

**Status**: built in spec 035 ([specs/035-catch-receipt](../../specs/035-catch-receipt/spec.md)) on the decisions
below; the in-game checklist ([catch-receipt.md](../checklists/catch-receipt.md)) is still to run. The list of the best catches that grew out of the same talk is its
own plan and spec: [best-catches-plan.md](best-catches-plan.md) (spec 036, after this one).

It replaced the ROADMAP item "The catch's value as a receipt" (the author's request, 2026-12-02).

Sources: **[Addon]** this repository as of 1.8.3; **[Client]** the author's interface export (build 1.60.1.70685, see
[forever-api.md](../forever-api.md)), paths relative to its `Interface/AddOns/`; **[Game]** seen by the author in play.

## 1. The problem

The statistics' value of the catch is computed when it is shown, from today's prices, so it moves with the auction
house: two fish caught when one sold for 2 gold show 4 gold today and 2 gold tomorrow when it sells for 1. The author
wants a fixed sum, like a receipt: the money a catch was worth stays what it was.

A second case came up in the talk: the prices were scanned a week ago, the fish is caught today, and at the auction
house the item sells for ten times the old price. A receipt written at the catch would keep the week-old price. So a
catch priced with an old price stays **open** for a while and takes the first fresh price that comes after it
(decisions D5 to D10).

## 2. How the addon works today [Addon]

- **The buckets** (`Catch/Stats.lua`, per character): the session, the current zone (`<mapID>:<subzone>` in
  `charDB.stats.zones`) and all time (`charDB.stats.total`). A bucket keeps counts only: `items[itemID]` (every piece)
  and `talentItems[itemID]` (the Luremaster extras). No money is stored.
- **The value** is computed at read time: `Stats.GetValue(bucket)` and `Stats.GetTalentValue(bucket)` multiply each
  count by `Prices.Get(itemID)`.
- **`Prices.Get`** (`Catch/Prices.lua`): the higher of the vendor price and the auction price; an own scanned price
  on few lots (fewer than 5 pieces or 3 result rows) is not used, the vendor price then stands. The auction price is
  Auctionator's when that addon is in use, else the own scan's (`db.prices[itemID] = { price, quantity, lots, time }`,
  account-wide; `db.priceScans[itemID]` is the time of an answered search, also one without a price).
- **Where the value shows** (`UI/StatsFrame.lua`): the rows **Value**, **Gold per hour** and **Luremaster value** in
  three columns (session, zone, total), and the value of each line of **Top catches** (`Prices.FormatValue`, with the
  "few lots" mark). The line "Values: ..." above the table names the price source.
- **Other readers of `Prices.Get`**: the catalog's price order and cells, the best places' gold per hour, "What can
  be caught here". They value what could be caught, for planning, not what was caught.
- **A new bucket field needs no migration**: `bonusCasts`, `cut`, `talentItems` were added as fields a saved bucket
  lacks and reads as 0 or empty. `DB_SCHEMA` is bumped only when a saved field is renamed, moved or reshaped.
- **Price changes** reach the views by `PRICES_CHANGED` (a scan finished or stopped; Auctionator's notices, at most
  once per 0.5 s, and once 1 s after the login).

## 3. The client and the API

- **An item the client does not know yet** [Client, Game]: `C_Item.GetItemInfo(itemID)` returns nil until the item's
  data is loaded, so its vendor price reads 0. WoW Forever has items the client learns only when they are found
  (spec 004). The data comes with `GET_ITEM_INFO_RECEIVED` / `ITEM_DATA_LOAD_RESULT`; the addon may ask for it
  (`C_Item.RequestLoadItemDataByID`). Whether `FISH_CAUGHT` ever meets an unloaded item is a check in game (section 7).
- **The age of a price**: the own scan keeps the exact time (`prices[itemID].time`). Auctionator gives an age in days
  through `GetAuctionAgeByItemID` (an optional function of its `API.v1`; nil past its history limit while the price
  stays; today read only by `Prices.Describe`).
- **Posting and sales** [Client] (`Blizzard_APIDocumentationGenerated/AuctionHouseDocumentation.lua`):
  `C_AuctionHouse.PostItem` and `PostCommodity` (item location, duration, quantity, unit price), the events
  `AUCTION_HOUSE_AUCTION_CREATED` (auctionID), `OWNED_AUCTIONS_UPDATED`, `AUCTION_HOUSE_AUCTIONS_EXPIRED`,
  `AUCTION_HOUSE_SHOW_NOTIFICATION`, and `GetOwnedAuctionInfo` exist. The plan uses none of them (section 5).

## 4. Decisions

### The receipt

- **D1. Value is the receipt, nothing else.** The row Value shows the sum recorded for the bucket's catches; the value
  at today's prices leaves the statistics tab. No second row, no switch.
- **D2. The recorded price is `Prices.Get` at the catch**: the higher of vendor and auction, the vendor price when the
  own price rests on few lots. One rule for the receipt, the tooltips and the "Values: ..." line.
- **D3. Gold per hour** is the receipt divided by the fishing time. **Luremaster value** is a recorded sum of its own
  (the value of the talent's extra pieces, which are also inside Value, as today).
- **D4. A sum per item.** Each bucket (the session, every zone, all time) also keeps the recorded sum of each item, so
  the item lines add up to Value. Until spec 036 the Top catches list keeps its order and shows the item's recorded
  sum, without the "few lots" mark.

### The open receipt

- **D5. A catch is open or closed.** It is **open** when auction prices are on (`settings.auctionPrices`), the item can
  be sold at auction (`Prices.CanAuction`, and not of poor quality: nobody lists junk) and its auction price at the
  catch is older than 24 hours, missing or not reliable (D7: a fresh price on few lots, or a fresh search with nothing
  on sale, is no price to close on). Every other catch is **closed** at once: its recorded value never changes.
  An open catch is recorded at the value known at the catch, like a closed one, and may change once.
- **D6. One re-pricing.** The first reliable auction price newer than the catch (the own scan, or an Auctionator
  update) re-prices the open catch with `Prices.Get` and closes it. The sum may go up or down.
- **D7. Only a reliable price closes.** An own price on few lots, or an answered search with nothing on sale, is no
  such price: the catch stays open and waits on. (A rare item that became expensive often has few lots; closing it on
  the vendor price would undo the reason for D5.) Auctionator's price has no few-lots rule and always counts.
- **D8. Seven days.** An open catch older than 7 days is closed at the value recorded at the catch. The check runs at
  the login and on each `PRICES_CHANGED`.
- **D9. Selling from another character.** Prices are account-wide, so a fresh price learned on another character
  re-prices the fisher's open catches at the fisher's next login, when that comes within the 7 days.
- **D10. Open catches are kept in groups, not one by one**: per item, zone bucket, day and session, with the pieces,
  the recorded value, the talent's pieces and the time of the group's last catch (a price is fresh for the group when
  it is newer than that). The session is part of the key since the spec's plan: a re-pricing changes the session's
  sums only for the catches of the running session (D12), and a group that mixed two sessions could not tell its
  pieces apart. Without the limits of D5 and this grouping a player without auction prices would keep thousands of
  records.
- **D11. An unknown item uses the same mechanism.** A catch of an item the client has no data for is open and saved
  (it survives a logout); the addon asks for the data. When it comes, the catch takes the vendor price and then
  follows D5: closed at once when nothing more can come, else open for a fresh auction price.
- **D12. What a re-pricing changes**: the zone bucket and the total always; the session bucket only when the catch
  belongs to the running session. `Stats.GetVersion()` moves, so the window redraws.

### Old catches

- **D13. One snapshot.** The catches recorded before the update have counts only. Once, per character, each bucket's
  items are valued at the prices of that day and written as closed. The snapshot waits until the items' data has come
  (the addon asks for it) and Auctionator is ready, or a timeout, then takes what is known. Until it is done the
  window values the old catches as today; pieces caught between the login and the snapshot are recorded by the new
  rule, and the snapshot values only the pieces the receipt does not hold yet. The changelog says that the old catches are valued at the prices of the day
  of the update.

### Scope, texts, tools

- **D14. Statistics only.** The catalog, the best places and "What can be caught here" stay on market prices. The
  addon does not follow postings or sales, and reads nothing of the player's own auctions.
- **D15. Texts.** The tooltip of Value says the catch is valued at the price of the moment it was caught; a second
  tooltip line appears while the character has open pieces ("Waiting for a fresh auction price (up to 7 days): N";
  the table has one tooltip per row, not per column, so the line counts all of the character's open pieces). The
  sum itself carries no mark. (As built: the old tooltip text stays as the price rule, and a new line "Each catch
  keeps the price of the moment it was caught." follows it.) The "Values: ..." line stays: it names the source of the price for new catches. Every
  new text with its nine translations.
- **D16. `/okf debug`**: the state of the snapshot (done and when, the items whose old pieces wait for their data) and the
  open groups (how many, how many pieces, the oldest).
- **D17. Resets.** "Reset session" empties the session's receipt; "Reset all" empties every receipt and the open
  groups.

## 5. Ruled out

- **Re-pricing at the posting** (the unit price of `PostItem` / `PostCommodity`): an asking price is not money, an
  unsold auction would need a rollback, and a posting from another character is not seen while the receipt is per
  character.
- **Re-pricing at the sale**: the honest number, but a feature of its own (sales arrive by mail while offline, a model
  of the player's auctions, the 5 % cut). It is in the ROADMAP as an idea.
- **Reading the game's own auction window** (the search the game runs when an item is put up for sale): useful, since
  it costs no request, but its own piece of work with its own checks. It went to the ROADMAP ("Price sources"). Until
  then a player who sells through the game's window presses the addon's scan first, or the open catch closes on the
  old price after 7 days.
- **Two rows or a switch** (the receipt next to today's value): the second number brings the moving sum back.
- **Old catches at today's price for ever** (a hybrid): part of the sum would keep moving and the old counts would
  need a store of their own. **Old catches at zero**: the all-time value would drop.
- **A visible mark on an open sum**: the tooltip explains it where the player looks for it.

## 6. Left to the spec's plan

- The names and the shape of the saved fields (the recorded sums per bucket and per item, the talent's sum, the open
  groups, the snapshot's mark). New fields, read as empty when missing: no `DB_SCHEMA` bump unless a field is reshaped.
- "Fresh" with Auctionator: its age is in whole days, so the rule is "age 0 or 1" (as built: a price of minutes ago
  reads age 1 after midnight); when its API lacks `GetAuctionAgeByItemID`, an Auctionator price counts as fresh and
  the catch closes at once. Both behind a `VERIFY`
  marker.
- The snapshot's timeout, and how it walks many items without a burst of data requests (the catalog asks 20 names per
  frame step, `NAME_REQUESTS_PER_STEP`).
- Where the receipt lives: `Catch/Stats.lua` (layer 1) records and re-prices; `Catch/Prices.lua` answers whether a
  price is fresh. No new message is needed: the window follows `Stats.GetVersion()`.
- Tests (fengari): the recorded sum against changing prices, open and closed by D5, one re-pricing, few lots keeping a
  catch open, the 7 days, the grouping, the snapshot, the resets.

## 7. In-game checks

To go into the feature's checklist (`docs/checklists/`) and its `verification.md`:

1. Whether `C_Item.GetItemInfo` is ever nil for an item at `FISH_CAUGHT` (a first catch of a hidden item), and how
   soon its data comes.
2. Auctionator: `GetAuctionAgeByItemID` is there and reads 0 for an item right after its search or scan (1 when
   the session began before midnight).
3. A catch with a week-old own price shows the old value; the addon's scan re-prices it once; a second scan changes
   nothing.
4. The same with Auctionator's price after its search.
5. A catch of an item on few lots stays open after a scan (the tooltip line stays).
6. The snapshot after the update: the all-time Value before and after agree at that day's prices, and stay after a
   later scan.
7. A fresh price learned on another character re-prices the fisher's open catch at the next login.

## 8. Documents to update with the feature

`CHANGELOG.md` and the manual `OneKeyFishing/README.md` (what Value means now, the open receipt, the snapshot);
[catch-and-stats.md](../architecture/catch-and-stats.md) and [ui.md](../architecture/ui.md);
[core.md](../architecture/core.md) (the saved fields); `CLAUDE.md` when a module's job line changes; the ROADMAP item
removed when the feature is done.

# Architecture: catches, statistics and prices

How casts become catch messages, how they are counted, and how items are valued.

## Catch/Catch.lua

- Turns casts and loot into `FISH_CAUGHT` / `FISH_MISSED` messages.
- The items of `FISH_CAUGHT` are `{ link, itemID, quantity, quality }`; `itemID` is read once here from the loot link
  (`ns.ItemIDFromLink`, also for an item the client does not know yet), so Stats and CatchDB do not look it up again.
  `quality` is the loot slot's (`GetLootSlotInfo`, 5th value), else `C_Item.GetItemQualityByID`, else nil; the
  fishing sounds read it for the rare sound (spec 013).
- Spec 028: each item also carries `sourceQuantity`, the sum of the quantities `GetLootSourceInfo(slot)` gives (GUID,
  quantity pairs), nil when it gives none: a Luremaster merge shows as a slot quantity above it.
- Whether the loot came from a fishing pool is not known: in Forever a pool catch has the bobber (35591) as its
  loot source, like open water (V3, spec 011).
- A cast without loot is settled 1 s after it ends, also when the next cast already started, by `FISH_MISSED`
  (castID). Spec 032 ([specs/032-honest-misses](../../specs/032-honest-misses/)) judges it first, by the rule of the
  spike of 2026-11-30 ([forever-api.md](../forever-api.md), "How a Fishing cast ends"): a fish line named for the
  cast (below), an unknown channel end, or a stop no earlier than 1 s (`END_MARGIN_MS`) before the channel's end
  (it ran out) make it a **miss**; any other early stop is **cut short** (a recast, a step, another spell: the player
  ended it; also a stun or a knockback in a fight, which ends the channel before the game's answer: the place's miss
  rate counts how the water answers, not the mobs, as the ROADMAP item of spec 032 put a fight among the casts cut
  short). The end is `UnitChannelInfo("player")`'s 5th value (`endTimeMs`), read at the cast's start (also at a
  pickup after a `/reload`) and kept per cast, so a recast's new channel, which starts in the same frame, cannot
  change the old cast's judgment; nil or secret (an instance) means unknown. A `UNIT_SPELLCAST_CHANNEL_UPDATE` of the
  Fishing channel while the line is out (pushback from a hit) reads the end again, so a channel the game shortened
  and then ran out is a miss. The stop is `GetTime() * 1000` at
  `FISHING_CAST_STOP`. `interruptedBy` of `CHANNEL_STOP` is nil in every case and is not read (VERIFY V86: the rule
  holds in everyday play).
- `ns.Catch` (spec 032): `Catch.IsCut(castID)` is true when that cast ended without loot and was judged cut short;
  the judgment is stored before `FISH_MISSED` fires and kept for the last 10 casts. `FISH_MISSED` keeps its
  arguments and still fires for every cast without loot; its listeners ask (Stats, CatchDB/Events, UI/Toast), as they
  ask `Camp.CastMask`. `Catch.Describe()` gives the last 5 judged casts for `/okf debug` ("Casts" section):
  `cast <n>: <catch|miss|cut>, stop <±ms> ms to the end` or `end unknown`, and `, fish line` when one came.
- The game's lines `ERR_FISH_ESCAPED` / `ERR_FISH_NOT_HOOKED` (`UI_INFO_MESSAGE` or `UI_ERROR_MESSAGE`, compared
  with the client's own strings) while the line is out or within the same 1 s after it fire `FISH_ESCAPED` (castID), once per cast: the
  answer of a hook press without a catch, which the hook sound needs (spec 013). The cast is still settled by
  `FISH_MISSED`, and the line makes it a miss. "Your fish got away!" never came in the spike of 2026-11-30; it is
  still read (V87, accepted).
- The messages are consumed by Stats.lua, UI/Toast.lua, CatchDB/Events.lua ([catch-db.md](catch-db.md)) and
  Fishing/Sound.lua ([fishing-mode.md](fishing-mode.md)), which also reads `FISH_ESCAPED`.

## Catch/Stats.lua

- Counts time in segments (fishing mode on, optionally not AFK) and flushes them on zone change and logout.
- Keeps per-session, per-zone and total buckets and bumps `Stats.GetVersion()` on every change.
- `Stats.PlaceName(mapID)` is the "Zone - Subzone" name both statistics tabs show.
- A cast that runs across a `/reload` is recognised by its channel start time (`charDB.countedCast`) and not
  counted twice.
- The item value is computed at read time through Prices.lua.
- Spec 032: each bucket also has `cut` (the casts cut short, `Catch.IsCut`), missing in an older bucket and read as
  0; from then on `misses` counts only the casts the game ended without loot (a bucket of 1.8.0 keeps its old count,
  cut casts included). `casts` still counts every cast at its start, so Casts = Catches + Nothing caught + Cut short
  for the finished casts made since; a cut cast with a camp bonus is still a bonus cast.
- The camp bonus (spec 020): each bucket also has `bonusCasts` (casts with a camp bonus) and `bonusCatches` (those
  of them that brought an extra item: a known bonus item, or a second loot slot that is not a fished quest item,
  decision 33); a bucket saved before them reads them as 0 (`Add` counts a missing field
  from 0; no migration). `FISH_CAUGHT` and `FISH_MISSED` take their cast ID and ask `ns.Camp.CastMask(castID)`
  ([fishing-mode.md](fishing-mode.md) `Fishing/Camp.lua`): a mask above 0 adds a bonus cast, and a catch for which
  `Camp.IsBonusCatch(mask, items, sorted)` holds adds a bonus catch (with the sorted catch of `Luremaster.Sort`
  since spec 028). The window's rows are in [ui.md](ui.md).
- The Luremaster talent (spec 028): each bucket also has `talentProcs` (catches with a talent slot or a merge,
  whatever the cast's state: the loot shows them; not shown, it decides when the window shows the talent's rows) and `talentItems` (item ID -> extra pieces), missing in an older
  bucket; `items` keeps every piece. `Stats.GetTalentValue(bucket)` values `talentItems` as `GetValue` values the
  items.

## Catch/Prices.lua

The value of an item is the higher of the vendor and the auction price. The auction price has two sources
(spec 019, [specs/019-auctionator-prices](../../specs/019-auctionator-prices/)): Auctionator's price when that addon
is in use, else the addon's own scanned price; an item Auctionator has no price for falls back to the own one.

- **The own price**: one based on fewer than 5 pieces or fewer than 3 result rows (price points; several sellers
  at one price share a row) is shown with a "few lots" mark and not used for values. The two limits are
  `Prices.FEW_PIECES` (5) and `Prices.FEW_LOTS` (3); the scan's paging rule reads them too.
- **Auctionator** (optional; `## OptionalDeps: Auctionator` in the TOC loads it first): only its public
  `Auctionator.API.v1`, every call in `pcall` with the caller name `"OneKeyFishing"`, nothing of its data kept (its
  database object can be replaced in a session). `Prices.AuctionatorStatus()` (spec 031): `"failed"` (a call failed
  this session), `"missing"` (no global table `Auctionator`), `"unsupported"` (the table is there, but `API.v1` is
  not, or lacks `GetAuctionPriceByItemID` or `RegisterForDBUpdate`), else `"ready"`, read at each call, never at
  load; the settings page names the reason by it, and `/okf debug` shows it first on its Auctionator line.
  `Prices.HasAuctionator()`: the status is `"ready"`.
  `Prices.UsesAuctionator()`: that, with `settings.auctionPrices` and `settings.auctionatorPrices` on.
  `Prices.GetSource()`: `"off"`, `"auctionator"` or `"own"`. Its price is the cheapest unit price of its last scan
  or search, used at any age and without the few-lots rule; a result that is not a number above 0 is no price.
- **The switches** are written only by `Prices.SetAuctionPrices(on)` and `Prices.SetAuctionator(on)`, which fire
  `SETTINGS_CHANGED` with the key when the value changed.
- **A failing call**: the first one in a session is logged once (`ns.Safe`), its message kept (the "failed:" line of
  `Prices.Describe()`, the status `"failed"`), and Auctionator counts as not installed until the next login: the own
  scan and prices are back. One `PRICES_CHANGED` follows on the next frame (a price is often read in the middle of a
  redraw); no `SETTINGS_CHANGED`, since no setting changed.
- **The update notice**: one `RegisterForDBUpdate` at `PLAYER_LOGIN` (it cannot be removed). Its notices come after
  each of Auctionator's searches and at the end of its scan; while Auctionator is in use a burst of them gives one
  `PRICES_CHANGED` after 0.5 s, otherwise nothing. One more `PRICES_CHANGED` 1 s after the login covers what read
  a price before Auctionator's database was ready.
- `Prices.GetAuction(itemID)` returns the price, whether it rests on few lots, and its source (`"auctionator"` or
  `"own"`); `Prices.Get` and `Prices.FormatValue` keep their rule.
- `Prices.AddTooltipLine` adds the own price to a row's item tooltip under the addon's name ("Auction price
  (OneKeyFishing)"; grey with the mark when it rests on few lots, the grey also as a code in the text,
  `ns.ColoredText`, spec 020 decision 34), so it is told apart from another addon's
  cheapest-auction line. For an item priced by Auctionator it adds nothing: Auctionator's own line is on the
  tooltip (V59).
- `Prices.CanAuction(itemID)`: false for a loaded bound item (bind on pickup, quest); the scan's list and the
  counts share it. `Prices.CountSources()`: the character's own catches (`Stats.GetTotal().items`) that can be sold,
  counted by the source of their auction price: `auctionator`, `own` (also on few lots), `vendor` (no auction
  price, a vendor price), `none`; the settings page, the statistics line and the debug report show them.
- `Prices.Describe()`: the debug report's "Auction prices" section (the source, both switches, the two functions
  present or missing, a failure, the four counts, the oldest age among the catches Auctionator prices).

## Catch/Auction.lua

Rebuilt in spec 018 ([specs/018-auction-scan](../../specs/018-auction-scan/), the facts it rests on in
[forever-api.md](../forever-api.md), "The auction house's request system").

- **Not while the prices come from Auctionator** (spec 019): `Auction.WhyNot()` then answers "Prices come from
  Auctionator." first, `Auction.CanScan()` is false, and `Auction.Scan()` prints that line and sends nothing, so
  the addon sends no auction request at all.

- **The price** is unchanged: the average unit price of the cheapest 20% of all listed pieces (results sorted
  locally), stored in `prices[itemID] = { price, quantity, lots, time }`.
- **The list** (`BuildList`, at each press): the own catches (`fishedItems` and the statistics' items), then the
  bundled database's items, then the items known only from other players' records; each item once, in its first
  group. The last two come from an item source that `CatchDB/Views.lua` sets with `Auction.SetItemSource`
  (`CatchDB.ScanItems`), so the module names no layer 2 module. Left out: the items of `GameData.AuctionUnanswered` (a search for them
  jams the auction house), IDs the client does not know, bound
  items (`Prices.CanAuction`; V54, accepted; poor quality items can be listed and are searched), the remembered items and, after a remembered item of other players'
  records, that whole group. Inside a group: never scanned first, then the oldest scan time, then the ID.
- **Fresh prices**: an item answered less than 15 minutes ago (`priceScans[itemID]`, or the price's own time) is
  left out; when every item is fresh the press scans them all again. A scan stopped by a closed window therefore
  resumes with the items it did not reach.
- **The item key info first**: at the start the scan calls `C_AuctionHouse.GetItemKeyInfo` once per item
  (V56, measured) and searches an item only when it has the info; a missing one is read again only on its
  `ITEM_KEY_ITEM_INFO_RECEIVED` (a call asks the server again). Items whose info never comes end the scan after
  3 s without a scan time.
- **The turn** (`Pump`): one request at a time, only on a ready line (`IsThrottledMessageSystemReady`) and not
  sooner than 0.6 s after the scan's previous request (V57, measured; the documented 100 a minute). It runs on the
  line's events, the results, an item key info and its own timer; while the line reads busy it reads it again once
  a second (a READY event was missed once per measured scan).
- **Paging**: a further commodity page only while the price is open: the loaded pieces below the cheapest fifth of
  the listed ones, below 5 pieces or below 3 rows (V55, measured: later pages are never cheaper), up to 5 pages;
  the page request takes its turn like a search. An answered request without a result for 3 s: the loaded pages
  decide, else the item is skipped without a scan time.
- **The line and the stall**: the module follows the line while the window is open, scan or no scan. A ready
  reading counts only at `AUCTION_HOUSE_THROTTLED_SYSTEM_READY`, `..._RESPONSE_RECEIVED`, `..._DROPPED`, the
  window's opening and the reading at the end of the 10 s; `..._SENT`, `..._QUEUED` and the scan's own send mark it
  busy whatever it reads; the own send and every response restart the clock (a jam sends no response, while
  another addon's steady traffic may never let the line read ready). Busy for 10 s: the state is `"stalled"`, a
  running scan stops with one chat line and keeps its prices, `AUCTION_STATE` and `PRICES_CHANGED` fire; the next
  freeing reading ends the state. A ready line while the scan's request has no response counts as an answer without a
  result.
- **The guard**: the item of the scan's request that was unanswered when the line stalled is remembered in
  `scanGuard.items[itemID] = group`, also when the window was closed and opened again on a silent line; a late
  response forgets it. `scanGuard.version` is the addon version: another version empties the table.
- `Auction.GetState()` (`"closed"`, `"ready"`, `"scanning"`, `"stalled"`), `Auction.IsOffered()` (spec 031: the
  one rule whether the addon offers its scan at all, false while `Prices.UsesAuctionator()`; the scan buttons, the
  minimap menu, `CanScan` and `WhyNot` ask it), `Auction.CanScan()` (the one "can scan now" rule of every entry),
  `Auction.WhyNot()` (the localized reason), `Auction.GetProgress()` (scanning, done, total), `Auction.Describe()`
  (the debug report's "Auction scan" lines). `AUCTION_STATE` fires on every change of the state and the progress.
- Never: `C_AuctionHouse.SearchForItemKeys` (never answered), `SendBrowseQuery`, `ReplicateItems`; no scan starts
  without a press.

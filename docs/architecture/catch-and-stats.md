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
- The value of the catch is recorded when it is made, not computed at read time (spec 035). This file reads it:
  `Stats.GetValue(bucket)`, `Stats.GetTalentValue(bucket)`, `Stats.GetItemValue(bucket, itemID)` (the recorded sums,
  plus the pieces the receipt does not hold at today's prices: the snapshot's copies while it is pending or an item
  waits for its data, every piece while `Receipt.lua` is not loaded and `charDB.receipt.snapshot` is nil (with
  `Receipt.lua` loaded a nil state reads none: every catch is recorded, so reading it too would count it twice); a
  bucket without the fields reads 0), and `Stats.OpenPieces()` (the pieces
  that wait for a fresh auction price right now: none while auction prices are off, not a group past its 7 days, not
  a catch of an item the client did not know, `u`). The module's second file, `Catch/Receipt.lua` (below), records it.
  `Stats.private` (`ForEachLiveBucket`, `ZoneKey`, `Changed`, `OPEN_SECONDS`, and `Record` from `Receipt.lua`) is
  what the two files share; the `FISH_CAUGHT` handler hands each item of a catch to `Record` with its pieces and its
  Luremaster pieces (`Luremaster.Sort`), after every item is counted and each through `ns.Safe`, so an error
  while one is valued costs no count and no other item's value. A new session starts at least a second after the
  one before it (its `started` is the session's key in the open catches).
- **Without `Receipt.lua`** (an update adds the file, and the game loads a new file only after a restart; a player
  who only reloads has every other file new): `Record` is guarded, so the counts are kept and nothing is recorded;
  the snapshot state stays nil, so the values read at today's prices as before the update; the report's "Catch
  value" section asks for a game restart. The first login that loads `Receipt.lua` values every piece by its snapshot.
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
  bucket; `items` keeps every piece. `Stats.GetTalentValue(bucket)` reads the recorded value of those extra pieces
  (`talentWorth`, spec 035), as `GetValue` reads `worth`.

## Catch/Receipt.lua

The second file of `ns.Stats` (spec 035, [specs/035-catch-receipt](../../specs/035-catch-receipt/)): the money. A
catch keeps the value it had when it was caught, like a receipt, so Value, Gold per hour and Luremaster value no
longer move with the auction house.

- **Recording** (`Stats.private.Record(itemID, pieces, talentPieces)`): pieces times `Prices.Get` goes into
  `worth` and `worthItems[itemID]` of the session, the zone and the total, the talent's pieces times the price into
  `talentWorth` (also inside `worth`). Whole copper; the items of a bucket add up to its `worth`.
- **Reading** is `Stats.lua`'s (above). Nobody computes the own catch's value as a count times `Prices.Get`.
- **Open catches**: a catch of a known item is closed at once (never changed again) when auction prices are off,
  the item cannot be sold at auction (`Prices.CanAuction`) or is junk (`Prices.IsJunk`), or `Prices.IsFresh(itemID)` holds. Else it is
  also kept in a group of `charDB.receipt.open`: `{ i, z, d, s, n, v, tn, tv, t, a, p, u }` (item, zone key, day,
  the session's `started`; pieces and value; the talent's pieces and value; the time of the last catch;
  Auctionator's age of the price and that price then; `u` while the item's data is missing). One group per item,
  zone, day and session. The session is part of the key: a re-pricing changes the session's sums only for the
  catches of the running session.
- **The check** (2 s after the session's first `PLAYER_ENTERING_WORLD`, and from then on, never before: an item
  data event while the addons load or an early price notice comes before Auctionator's prices are ready and the
  session is made; on `PRICES_CHANGED`, on `SETTINGS_CHANGED` of
  `auctionPrices` / `auctionatorPrices`, and on an unknown item's `GET_ITEM_INFO_RECEIVED` /
  `ITEM_DATA_LOAD_RESULT` of an open group's item): a group older than 7 days is removed as it was recorded; one
  whose item's data the client has not loaded (early in a session) waits, its data asked for once per session:
  without the data the vendor price reads 0, and a fresh auction price below the vendor price would be written down
  for good. Whether the data is there is asked with `C_Item.IsItemDataCachedByID`, which sends no request
  (`C_Item.GetItemInfo` asks the server for every item that is not cached; a client without that call falls back to
  it, and one without `C_Item.RequestLoadItemDataByID` asks for nothing). The steps of the login's run and the
  receipt's timers run through `ns.Safe`, each on its own; one with `Prices.IsNewer(i, t, a, p)` is re-priced once at `Prices.Get`
  (the difference into the total, the zone bucket `z`, and the session when `session.started == s`) and removed. A price on few lots or a search with nothing on sale is
  no such price, so the group waits on. The version moves once per check that changed something. No auction request
  is ever sent, and nothing of the player's auctions is read.
- **An unknown item** (`C_Item.GetItemInfo` nil at the catch; V96, accepted without a check in game): recorded at what is known, open with `u`,
  its data asked for (again at each login); a later catch of the item joins the group. A later catch that finds the
  item known while such a group waits (the data's event was missed) runs the check first, which values the waiting
  group as the event would have, before the catch joins or is closed; before the login's run, that run does it. It waits for the data also
  past its 7 days (it was recorded without the vendor price, and after a long absence the data comes seconds after
  the login): from the session's first check past them the data gets 30 s (`DATA_WAIT`, the snapshot's wait), then
  the group is closed as it is, so one whose data never comes does not stay for good. When the data comes the whole group is re-valued (the vendor price is known now) and closed
  when its 7 days are over, when nothing fresher can come, or when the price of now is already one newer than the
  catch (`IsNewer`); else it waits on, with the `a` and `p` of its catch.
- **The snapshot** of the catches made before the receipt (`charDB.receipt.snapshot`: nil, `"pending"`, `"none"` or
  the time it was done): at the first `PLAYER_LOGIN` each bucket with items gets `unpriced` and `unpricedTalent`,
  copies of its counts (`"pending"`; a character without items is `"none"`). While pending the read functions add
  those pieces at today's prices, as before the update, and catches made meanwhile are recorded normally, so nothing
  is valued twice. 2 s after the first loading screen the unknown items' data is asked for, 20 per frame step; when
  every item is known, or after 30 s (V98: seen in game, every item known well within it), each bucket's old pieces of the known items are valued by
  `Prices.Get` and leave the two tables, and the state becomes the time. An item still unknown is never written down
  without its vendor price: its old pieces stay apart (they read at today's prices, as before the update), its ID
  goes into `charDB.receipt.missing`, and they are valued when its data comes (its event, or a later login where the
  client has it; the data is asked for again at each login, 20 per frame step); an emptied table is removed. A
  logout before the run ends keeps `"pending"`; the next login continues.
- `Stats.DescribeReceipt()`: the "Catch value" section of `/okf debug` (the snapshot's state, the items whose old
  pieces wait for their data, the open groups as they are stored, the unknown items among them). `Stats.ResetAll()` (in
  `Stats.lua`) empties the receipt (`{ open = {}, missing = {}, snapshot = "none" }`; without `Receipt.lua` the
  state stays nil, so the catches made until it loads are still valued by its snapshot).

## Catch/Prices.lua

The value of an item is the higher of the vendor and the auction price. The auction price has two sources
(spec 019, [specs/019-auctionator-prices](../../specs/019-auctionator-prices/)): Auctionator's price when that addon
is in use, else the addon's own scanned price; an item Auctionator has no price for falls back to the own one.

- **The own price**: one based on fewer than 5 pieces or fewer than 3 result rows (price points; several sellers
  at one price share a row) is shown with a "few lots" mark and not used for values. The two limits are
  `Prices.FEW_PIECES` (5) and `Prices.FEW_LOTS` (3); the scan's paging rule reads them too.
- **Auctionator** (optional; `## OptionalDeps: Auctionator` in the TOC loads it first): only its public
  `Auctionator.API.v1`, every call in `pcall` with the caller name `"OneKeyFishing"`, nothing of its data kept (its
  database object can be replaced in a session), but the age and the price of an item at an open catch of the
  receipt, until that catch is closed (spec 035, `Prices.Age`). `Prices.AuctionatorStatus()` (spec 031): `"failed"` (a call failed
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
- **The age of a price** (spec 035, for `Catch/Receipt.lua`): a reliable auction price is one `Prices.Get` would
  use (Auctionator's, or an own one not on few lots). `Prices.IsFresh(itemID)`: a fresh one exists: the own price of at most 24 hours, by its time;
  Auctionator's of age 0 or 1 (it counts whole days and files a price under the day its code loaded, so a price of
  minutes ago reads age 1 after midnight), and always when its API has no working `GetAuctionAgeByItemID`. `Prices.IsNewer(itemID, since, ageThen, priceThen)`: one that came after `since` exists: the
  own price by its time; Auctionator's, which has no time, by its price (it changes only with a search or scan, so a
  price other than `priceThen` is newer) or by its age, which is in whole days and only grows without a new price, so
  an age below `ageThen + floor(days since)` is a newer price too; without a working age function the same price
  is no newer one (V97: the age reads 0 for every item after an Auctionator scan, seen 2026-12-03; the age of 1
  past midnight is accepted; an open catch whose price was not
  Auctionator's, `ageThen` nil, takes its price when that is, in whole days, no more than one day older than the catch: what
  `IsFresh` would call fresh). Both are false
  without an auction price and with auction prices off. `Prices.Age(itemID)`: Auctionator's age and price when its
  price is the one in use for the item; no age and the price 0 when Auctionator is in use without a price for the
  item (any price it gets later is then a newer one); nothing when its prices are not in use. The age call is in
  `pcall`. The age function is not one of the two the addon needs: a failing call is logged once, the function then
  counts as missing for the session, and Auctionator's prices stay in use.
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
  `Auction.UnansweredItems()` (spec 041, research R5) reads it for the own record's problem report: the items of the
  running version, sorted, without `GameData.AuctionUnanswered`, at most 16; read only like `Describe` (an earlier
  version's guard counts as empty and is left as it is).
- `Auction.GetState()` (`"closed"`, `"ready"`, `"scanning"`, `"stalled"`), `Auction.IsOffered()` (spec 031: the
  one rule whether the addon offers its scan at all, false while `Prices.UsesAuctionator()`; the scan buttons, the
  minimap menu, `CanScan` and `WhyNot` ask it), `Auction.CanScan()` (the one "can scan now" rule of every entry),
  `Auction.WhyNot()` (the localized reason), `Auction.GetProgress()` (scanning, done, total), `Auction.Describe()`
  (the debug report's "Auction scan" lines). `AUCTION_STATE` fires on every change of the state and the progress.
- Never: `C_AuctionHouse.SearchForItemKeys` (never answered), `SendBrowseQuery`, `ReplicateItems`; no scan starts
  without a press.

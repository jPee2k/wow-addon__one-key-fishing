# Roadmap

What is not built yet. Built features are listed in `CHANGELOG.md` (released and `[Unreleased]`); what is left after
1.2.0 is in [release-plan.md](release-plan.md). Nothing here is scheduled: each item gets its own spec before
work starts, and every feature must keep the addon's rule: every game action is a real key press, nothing reacts
to the bobber by itself.

The items are in three groups (the author's order, 2026-12-02): what players need most, improvements, and what is
simple to build. Within a group the most important item comes first. Items that one spec can take together are one
entry with its parts. An item marked "an idea, not decided" needs a decision before its spec.

## Open items

### What players need most

- **Best catches instead of Top catches** (spec 036, after the catch's value as a receipt, spec 035, which is built
  and keeps the recorded sum per item this list reads; the author's request, 2026-12-02): the statistics
  tab's list of the items caught most often becomes a list of the best ones, in an order the player chooses and the
  account remembers: by quality (the default), by the price per piece, or by rarity (the catalog's chance, the lowest
  first), for all time (the default) or for the session; no junk. The plan and the agreed decisions:
  [research/best-catches-plan.md](research/best-catches-plan.md).
- **The statistics window** (one spec for both parts: both change the window's layout, `UI/StatsFrame.lua`):
  - *A compact statistics window* (the author's request, 2026-12-02): a button with an arrow next to the window's
    close button folds the statistics window down to the session's essentials (what was caught, the time fished, the
    money) and unfolds it again, for a small window to keep open while fishing. To decide in its spec: which lines the
    compact view keeps, whether it remembers its state (folded or not) like the window's place, and how it fits the
    window's tabs (only the statistics tab, or a view of its own).
  - *Interface optimization*: the statistics window's lists take the room the window has. Since spec 031 a hidden row
    of the table (the camp bonus and the Luremaster rows) leaves no gap and gives its room to Top catches, up to 8
    lines; with all four rows hidden, Zones moves up 18 px (36 px before the always-shown "Cut short" row of spec 032)
    and that room stays empty above the buttons (nothing overlaps). Direction: Top catches (Best catches after spec
    036) takes as many lines as the free height holds, worked out from the window's
    geometry instead of a count (6 to 10 today), with Zones kept above the buttons where it is in 1.8.0; later perhaps a
    window the player can resize, its size saved, with both lists following it. The other windows and pages (the catch
    tabs, the settings pages) are looked at the same way in its spec.
- **A helper for the Stranglethorn Fishing Extravaganza** (spec 025, after 024): notices before and during the contest,
  the Tastyfish counter, rare fish notices, a settings page, its own tab and minimap menu entry (the window's fourth tab
  and the "Catalog" entry come with spec 024), `/okf event`. Research and the agreed decisions:
  [research/extravaganza-research.md](research/extravaganza-research.md), section 11.
- **Fishing pools** (one spec for both parts: they need the same detection, found in game first):
  - *Pool catches apart from open water*: a cell has its pool part `p` and the Water filter reads it, but no catch
    writes it: a pool's loot has the bobber as its source, like open water (V3). Pools have loot of their own (Azshara's
    water essences come only from its pool) and draw recasts, so mixed with open water they skew a place's chances and
    misses. To find in game first: what tells a cast into a pool (the pool's game object near the bobber or as the soft
    target, the bobber's position against the pool's, a loot table no open water has); then `Settle` writes `p`, and the
    Water filter, the catalog and the best places follow. Finding pools (below) uses the same detection.
  - *Finding pools* (an idea, not decided): notice and point out nearby pools. The catch database already tells pool
    catches apart when the game does (the "Water" filter).
- **Controller support** (an idea, not decided): fish with a gamepad, the two bindings on its buttons. Other fishing
  addons for WoW Forever offer it (seen on their CurseForge pages, 2026-11-20). To check in game before a spec: whether
  the game's gamepad mode (`GamePadEnable`) lets the addon's two bindings take a pad button; whether the override
  binding of the fishing key and `INTERACTTARGET` work on one ([fishing-mode.md](architecture/fishing-mode.md)); how the
  indicator, the minimap tooltip and the settings name a pad button (`ns.KeyText`). The rule stays: every action is a
  real button press.

### Improvements

- **Day and night fish**: some fish bite only by day or by night (Raw Sunscale Salmon left Lake Elune'ara and Raw
  Nightfin Snapper rose from 11 % to 34 % near 18:00 server time, the Luremaster spike of 2026-11-27/28,
  [research/luremaster-research.md](research/luremaster-research.md) section 6). The catch database mixes both, so a place's chances are
  an average over the hours its players fished; a filter or a note would need the cast's game time stored.
- **What fished containers hold** (an idea, not decided): record what players take out of the containers they caught
  (chests, crates, trunks, clams, Bloated fish) and show it on a page of its own, built like the catch catalog but by
  container: per container, the items with their counts and chances. What is recorded (the author's choice, 2026-11-29):
  a container caught in fishing mode and opened by the addon with "Open fished containers" on
  (`settings.openContainers`, `Fishing/Bags.lua`), every item of its loot window. Nobody publishes these contents for
  WoW Forever, and they decide what a container is worth. The loot of an opened container has the source `Item-...`, not
  the bobber ([fishing-investigation.md](fishing-investigation.md), "Checked in game"). To decide in its spec: own data
  only or shared through the catch exchange too; how a container opened by hand, later, or one that was not fished is
  left out; whether the page is a fourth tab or a view of the catalog; where the value of a container in the catch lists
  comes from (its contents' average value).
- **Price sources** (one spec for its parts: each changes where `Catch/Prices.lua` takes a price from, and the first
  two the "Auction prices" settings page):
  - *Prices read from the game's own auction window* (an idea, not decided; from the talk about spec 035, 2026-12-02):
    when the player puts an item up for sale or searches it in the game's auction window, the game runs the search
    itself; the addon could read those results as they come (no request of its own, so nothing can jam the auction
    house) and keep the item's price by the scan's rule. A player who sells through the game's window then gets a
    fresh price without the addon's scan, and an open catch of spec 035
    ([research/catch-receipt-plan.md](research/catch-receipt-plan.md), D6) is re-priced by it. To check in game before
    a spec: which events carry the results of the game's own search, whether the first page is enough for the scan's
    price rule (the cheapest fifth of the listed pieces), and what happens while Auctionator's prices are in use.
  - *TradeSkillMaster prices* (an idea, not decided): TSM as a price source next to Auctionator, for players who use it
    instead. By the rules of spec 019 ([auction-plan.md](history/auction-plan.md)): optional, only through its public
    API, every call in `pcall`, its presence read at runtime, nothing of its data kept, and no auction request of the
    addon's own while its prices are in use. To decide in its spec: whether TSM runs on WoW Forever and what its API
    gives there; which of its prices stands for an item's value (the market value or the lowest buyout); the order of
    the sources when both addons are installed; the settings page's second switch becoming a choice of three.
  - *Auction prices per game mode* (an idea, not decided): `db.prices` is one table for the account, so a character of
    another game mode sees the prices of an auction house that is not its own (Auctionator keeps its prices per mode).
    Waits for the in-game answer to which auction house a player uses in WoW Forever (game modes split by faction, no
    realms; [auction-plan.md](history/auction-plan.md), decision 8).
- **What the catch really sold for** (an idea, not decided; from the talk about spec 035, 2026-12-02): the receipt of
  spec 035 is the market price at the catch, not the money received. The statistics could also count what the caught
  items were sold for: at a vendor, and at auction (the posting through `C_AuctionHouse.PostItem` / `PostCommodity`,
  the sale by the auction house's notice or its mail). Left out of spec 035
  ([research/catch-receipt-plan.md](research/catch-receipt-plan.md), section 5) because it is a model of its own: an
  asking price is not money, a sale may come by mail while the character is offline, the auction house keeps its cut,
  and fish sent to another character are sold where the statistics do not live. To decide before a spec: whether the
  sold sum is a number next to Value or replaces it, how a sold piece is tied to a caught one, and whether the
  statistics stay per character.
- **Reports for the author** (one spec for both parts: both are read by `npm run harvest`):
  - *Problem reports through the catch exchange* (an idea, not decided): players rarely write bug reports by hand, and
    the addon cannot send anything outside the game, so the shared catch record carries a small report the author's
    harvest collects.
    - *Auction items that jam the house*: the items of the player's `scanGuard` with the addon version. The harvest
      (`npm run harvest`) prints each item with the number of distinct players who reported it; the author adds one
      reported by several players to `GameData/AuctionUnanswered.lua` before the next release (a person decides, the
      threshold of distinct players keeps one broken or forged record from banning an item, as the catalog's rule of 3
      players does).
    - *Error log*: the entries of `db.errors` (the `ns.Safe` log: context, message, stack, version), deduplicated by
      their message and place, a count per entry, a cap per record, only entries of recent addon versions. The harvest
      groups them by version and place across players, so a bug shows up with how many players hit it.
    - Open questions for its spec: the size and traffic budget (the record's limits in
      [exchange.md](architecture/exchange.md)); what a stack may hold (addon file paths only, no character or chat
      data); whether reports follow the sharing switch or have their own; how long an entry is kept after it was sent; a
      format version so older clients ignore the field.
  - *A harvest report after a game patch*: compare item shares before and after the patch in every zone and print the
    zones with a notable difference or new items, so the author knows where `npm run harvest -- --reset <mapID>` is due.
    Today the reset is a manual judgement.

### Simple to build

The three items below touch different files and fit one small spec as a batch (as spec 031 did).

- **Shift-click links for every item the addon shows** (the author's request, 2026-12-02): a shift-click on an item in
  the addon's lists and tooltips (the catch lists of "What can be caught here", the catalog, the best places, the
  statistics' top catches, the fishing gear page, the notifications' item links) puts the item's link where the game
  would: the chat box, the auction house search, and so on. Today only the game's own frames do it; the addon's rows
  show the item's tooltip on hover. Direction: the game's own `HandleModifiedItemClick(link)` on the row's click (it
  routes to the chat box or another open receiver as a bag item's click does), checked in game for taint like the
  addon's other clicks (spec 029).
- **The Wide-Brimmed Fishing Hat as a lure** (259846, use spell 1265220, enchant 263, +25 for 10 minutes): the fishing
  key applies only the lures of `GameData/Lures.lua`, which lacks the hat (and "Secret" Bait 268880; Camper's Lure
  291005 is there since spec 020). The hat is worn, not in the bags: a use of an equipped item with its cooldown. Left
  out of spec 028 ([research/luremaster-research.md](research/luremaster-research.md), decision L18).
- **Hostile towns in the best places** (after spec 026): "Safe for me" hides the other faction's zones but not its towns
  inside contested zones (Tarren Mill and Southshore, Astranaar and Splintertree Post, Theramore and Brackenwall
  Village, Dalaran). The game's area data marks only Dalaran, so this needs a list of area IDs and their side (by ID,
  never by name), and a rule for the spots and subzone groups there.

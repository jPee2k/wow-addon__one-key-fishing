# Roadmap

What is not built yet. Built features are listed in `CHANGELOG.md` (released and `[Unreleased]`); what is left after
1.2.0 is in [release-plan.md](release-plan.md). Nothing here is scheduled: each item gets its own spec before
work starts, and every feature must keep the addon's rule: every game action is a real key press, nothing reacts
to the bobber by itself.

The items are sorted by what players would want most, the most wanted first (the author's order, 2026-11-29): a bug
that costs players something, then what they fish with every day, then the views, and last the tools that help the
author more than the players. An item marked "an idea, not decided" needs a decision before its spec.

## Open items

- **The weapons when fishing mode is interrupted** (bugs, one spec with an in-game spike first; the author's choice,
  2026-11-30): three cases where the pole stays in the hands, all in `Fishing/Gear.lua` and `Fishing/Mode.lua`.
  Constitution Principle III lists what may start or finish a gear swap (a fight, a logout, the resume after a
  `/reload`, a login): the spec settles a resurrection and the key press in a fight against it.
  - *After a death* (seen 2026-11-29 at Azshara): after the character died in fishing mode the pole stayed in the hands;
    `/okf debug` showed fishing mode off and `pending restore: slot 16 [Bigger Rock on Bigger Stick] -> 6367
    (restoring)`. No death event is heard (`PLAYER_DEAD`, `PLAYER_ALIVE`, `PLAYER_UNGHOST`); an equip is likely refused
    while dead or a ghost, and a refused swap sends no `PLAYER_EQUIPMENT_CHANGED` (spec 030), so the restore waits for
    an answer that never comes. Direction: finish the pending restore once the character is alive again and out of
    combat.
  - *A fight that starts during a Fishing channel* (seen 2026-11-30 in the spike of spec 032): a mob hit the character
    during a channel (the hit does not end it); fishing mode would leave after the fight, but the pole stayed in the
    hands for the whole fight. `Mode.lua`'s `PLAYER_REGEN_DISABLED` handler calls `Gear.RestoreWeapons()`, the one
    moment before the lockdown, but `C_Item.EquipItemByName` fails silently while channeling, so the restore waits for
    the channel's end (`deferredSlots`, `Gear.lua` `OnCastEnd`); by then the lockdown blocks the addon's equip, and
    `RestoreSlots` waits for the fight's end ([forever-api.md](forever-api.md), "How a Fishing cast ends").
  - *Leaving fishing mode in a fight*: today the toggle key in a fight (`OneKeyFishing_ToggleMode`, plain Lua) only
    sets `pendingExit` ("Leaving fishing mode after combat."); with "Leave fishing mode when attacked" on (the default)
    that is set already, so the press adds nothing. The author wants the toggle key (the one that enters the mode) to
    leave it in a fight with the weapons back at once.
  - Direction for the last two: a player may swap weapons in a fight by hand or by a macro (`/equipslot`, a secure
    command on a real key press), never armor. Before the fight (whenever the saved weapons change) the addon writes a
    secure button's macro (`/stopcasting` if needed, `/equipslot 16 item:<ID>`, `/equipslot 17 item:<ID>`); the secure
    combat handler (`_onstate-combat`, `Fishing/Action.lua`), which today only clears the overrides, binds the toggle
    key (and perhaps the fishing key) to that button with `SetBindingClick`, the keys passed in as attributes before
    the fight. One press in a fight brings the weapons back; the hat, the rest of the gear, the CVars and the camera
    come back at the fight's end as today. `Gear` must take the press's `PLAYER_EQUIPMENT_CHANGED` as the weapons'
    restore (spec 030), so nothing is equipped twice; to settle: the same item in both hands, a two-hander, a weapon
    gone from the bags during the fight.
  - To check in game first: a plain macro `/equipslot 16 <weapon>` in a fight; the same during a Fishing channel in a
    fight, alone and after `/stopcasting` in one press; then the addon's secure button bound by `SetBindingClick` in
    the combat handler; and what an equip answers while dead or a ghost.
- **A helper for the Stranglethorn Fishing Extravaganza** (spec 025, after 024): notices before and during the contest,
  the Tastyfish counter, rare fish notices, a settings page, its own tab and minimap menu entry (the window's fourth tab
  and the "Catalog" entry come with spec 024), `/okf event`. Research and the agreed decisions:
  [extravaganza-research.md](extravaganza-research.md), section 11.
- **Controller support** (an idea, not decided): fish with a gamepad, the two bindings on its buttons. Other fishing
  addons for WoW Forever offer it (seen on their CurseForge pages, 2026-11-20). To check in game before a spec: whether
  the game's gamepad mode (`GamePadEnable`) lets the addon's two bindings take a pad button; whether the override
  binding of the fishing key and `INTERACTTARGET` work on one ([fishing-mode.md](architecture/fishing-mode.md)); how the
  indicator, the minimap tooltip and the settings name a pad button (`ns.KeyText`). The rule stays: every action is a
  real button press.
- **Honest misses** (spec 032, after spec 031): today every cast whose channel ends without loot is a miss
  (`FISH_MISSED` after `FISHING_CAST_STOP`, `Catch/Catch.lua`; "a quick recast must not hide the miss"), so a cast the
  player cut short before a bite (a recast to land the bobber in a pool, a step, a fight) counts like a fish that got
  away. A miss should be only a cast the game ended: the fish got away (`ERR_FISH_ESCAPED`), none was hooked
  (`ERR_FISH_NOT_HOOKED`), or the channel ran out without a hook press; a cast cut short is neither a catch nor a miss.
  Then "Nothing caught" in the statistics and the miss rate of "Catch here" (`UI/CatchHere.lua`, the only view that
  shows one) are honest; the item chances (per catch) and the best places' pace (catches over `t`) never used the
  misses. Evidence: pool cells at Azshara hold 151 misses to 33 catches
  ([fishing-investigation.md](fishing-investigation.md), "Water essences and misses by zone").
  Decided with the author (2026-11-30):
  - *How a cast is told apart* (the spike of 2026-11-30, [forever-api.md](forever-api.md), "How a Fishing cast ends"):
    `interruptedBy` is nil in every case, so the rule works by elimination, `LOOT_GRACE` after `FISHING_CAST_STOP`:
    loot is a catch; a fish line of the game for the cast (it comes before the stop) is a miss; a stop at the channel's
    `endTimeMs` or later (it came at +1.7 s) is a miss; any other early stop is a cast cut short. The `endTimeMs` is
    kept per cast: a recast's new channel starts in the same frame as the old one stops.
  - *The data*: one new field per cell, the casts cut short (working name `u`), **inclusive** in `m` like the camp
    parts `q`, and in each part of `q` too. A cut cast still settles (`m + 1`, `u + 1`, its seconds in `t`), so the
    seq, `t`, the record checks (`seq <= c + m`, `t <= STEP_SECONDS * seq`), the harvest's `c + m <= t`, the weights by
    casts and the pace stay as they are; the honest misses are `m - u`. A cell without the field reads 0 (today's
    rule); a client before the fix drops it in `CleanCell` and relays the totals, which stay right. `m` keeps meaning
    "casts without loot": what reads it directly (`/okf debug`, the harvest's outlier report) must know that.
  - *Old data*: the seed and the records from before the fix, and every client not yet updated, have no `u`; their
    cut casts stay in the misses and dilute as new casts come in. No second pair of counters for the new rule only.
  - Left to the spec: the field's name; the statistics (`casts`, today counted at the start, against catches plus
    honest misses; a row for the cut casts or only a tooltip; the texts with nine translations); no "Nothing caught"
    toast for a cut cast; how Stats and CatchDB learn that a cast was cut (a question to `Catch`, as
    `Camp.CastMask(castID)`, or a message); the stop's margin before `endTimeMs`.
- **Fishing pools** (one spec for both parts: they need the same detection, found in game first):
  - *Pool catches apart from open water*: a cell has its pool part `p` and the Water filter reads it, but no catch
    writes it: a pool's loot has the bobber as its source, like open water (V3). Pools have loot of their own (Azshara's
    water essences come only from its pool) and draw recasts, so mixed with open water they skew a place's chances and
    misses. To find in game first: what tells a cast into a pool (the pool's game object near the bobber or as the soft
    target, the bobber's position against the pool's, a loot table no open water has); then `Settle` writes `p`, and the
    Water filter, the catalog and the best places follow. Finding pools (below) uses the same detection.
  - *Finding pools* (an idea, not decided): notice and point out nearby pools. The catch database already tells pool
    catches apart when the game does (the "Water" filter).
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
- **The Wide-Brimmed Fishing Hat as a lure** (259846, use spell 1265220, enchant 263, +25 for 10 minutes): the fishing
  key applies only the lures of `GameData/Lures.lua`, which lacks the hat (and "Secret" Bait 268880; Camper's Lure
  291005 is there since spec 020). The hat is worn, not in the bags: a use of an equipped item with its cooldown. Left
  out of spec 028 ([luremaster-research.md](luremaster-research.md), decision L18).
- **A settings page for the notifications**: one page for every notice ([notifications.md](notifications.md)). The
  switches that are spread over other pages move there with their saved keys unchanged ("Show catch notifications",
  "Remind me about the next Fishing rank", "Warn when a camp bonus is ending", "Warn when Luremaster has no lure", and
  the sounds' switch or a link to their page). The toasts get a place of their own: today `UI/Toast.lua` anchors them
  above the indicator; they would be dragged like the indicator, locked like it (`settings.lockIndicator`'s pattern) and
  reset to the default place. To decide in its spec: a sample toast to place them by, whether a notice may pick its
  channel (toast, chat line, raid warning), and the saved fields (the position and the lock).
- **Interface optimization**: the statistics window's lists take the room the window has. Since spec 031 a hidden row
  of the table (the camp bonus and the Luremaster rows) leaves no gap and gives its room to Top catches, up to 8
  lines; with all four rows hidden, Zones moves up 36 px and that room stays empty above the buttons (nothing
  overlaps). Direction: Top catches takes as many lines as the free height holds, worked out from the window's
  geometry instead of a count (6 to 10 today), with Zones kept above the buttons where it is in 1.8.0; later perhaps a
  window the player can resize, its size saved, with both lists following it. The other windows and pages (the catch
  tabs, the settings pages) are looked at the same way in its spec.
- **Day and night fish**: some fish bite only by day or by night (Raw Sunscale Salmon left Lake Elune'ara and Raw
  Nightfin Snapper rose from 11 % to 34 % near 18:00 server time, the Luremaster spike of 2026-11-27/28,
  [luremaster-research.md](luremaster-research.md) section 6). The catch database mixes both, so a place's chances are
  an average over the hours its players fished; a filter or a note would need the cast's game time stored.
- **Hostile towns in the best places** (after spec 026): "Safe for me" hides the other faction's zones but not its towns
  inside contested zones (Tarren Mill and Southshore, Astranaar and Splintertree Post, Theramore and Brackenwall
  Village, Dalaran). The game's area data marks only Dalaran, so this needs a list of area IDs and their side (by ID,
  never by name), and a rule for the spots and subzone groups there.
- **Price sources** (one spec for both parts: both change where `Catch/Prices.lua` takes a price from and the "Auction
  prices" settings page):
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

# Changelog

All notable changes to OneKeyFishing are listed here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/).

## [1.12.1] - 2027-01-02

### Changed

- **A lighter addon.** Less work after a login (catch data checked once is not checked again), no short freeze while
  fishing with the shared database on, next to no work while you are not fishing, and less memory. `/okf debug` shows
  what the background work cost.
- The bundled catch database now knows 1869 fishing places (60 new) and 16 more items, from the catches players shared.

### Fixed

- On a battleground and in a boss fight in an instance the addon raised an error when fishing mode was turned on or the
  zone changed, and the fishing time was not counted.
- The Extravaganza helper read the game's calendar only after you had opened it once; it now does so at the login, so a
  contest the game moves to another hour is shown at its real time.

## [1.12.0] - 2026-12-23

After this update, restart the game: a `/reload` does not load the addon's new files.

### Added

- **A problem report for the author.** With the shared catch database on, your data also carries a small report:
  the addon's version, the auction items the auction house did not answer and the addon's own errors, cleaned of
  anything personal and of other addons. Problems then reach the author without a bug report. `/okf debug` shows what
  your data carries; turning the shared database off stops it, also in an export string.
- The bundled catch database now knows 1809 fishing places (48 new) and 19 more items, from the catches players shared.

## [1.11.0] - 2026-12-18

After this update, restart the game: a `/reload` does not load the addon's new files.

### Added

- **Fishing pools.** Casts into a school of fish (Oily Blackmouth, Firefin Snapper, Floating Wreckage, Sagefish and
  the others) are counted apart from open water, misses included. The addon tells them apart by the name under your
  mouse before the cast, the pools' bright spots ahead of you, the next casts from the same place and the catch
  itself; a cast it cannot place counts as open water (at a dimmed spot, hover the school once and it turns bright).
  The new **Water** filter of "What can be caught here", the catalog and the best places then shows **Pools** and
  **Open water** each with its own "Nothing caught" share; it stands beside the **Camp bonus** filter, and choosing
  one sets the other back to all.
- **A third row of filters.** **Luremaster** and **Camp bonus** moved to a row of their own under the other filters
  on "What can be caught here", the catch catalog and the best places, so every button fits in the window.
- **Pools on the maps.** The pools' spots show as their fish's icon on the world map, the zone map and the minimap,
  dimmed where only the spawn data knows them; the world map's tooltip names the kinds. A new checkbox **Show fishing
  pools on the maps** on the main settings page turns them off.
- **Pools in the lists.** "What can be caught here" shows the zone's pools with a pin to the nearest one; the best
  places mark subzones and spots with pool catches, and a zone's tooltip says when it has pools.
- **Pool notices.** A tip to hover a pool before casting (once per session, on screen for 10 seconds and in the
  chat), and "Fishing pool nearby" when your mouse rests on one, with their own switch **Fishing pool notices** on
  the **Notifications** page.
- **Learned and shared pools.** A pool name the addon does not know in your client's language is learned after two
  places, and your pool catches add spots; with the shared catch database on, they travel with your catch counts and
  a name or spot from others is used once three players report it. `/okf debug` has a "Fishing pools" section.
- The bundled pool spots come from pfQuest and Forever Nodes (MIT).
- The bundled catch database now knows 1761 fishing places (53 new) and 16 more items, from the catches players shared.

## [1.10.1] - 2026-12-14

After this update, restart the game: a `/reload` does not load the changed key bindings.

### Added

- **Alt+Click can be turned off.** A new checkbox **Alt+Click items to add or remove fishing gear** on the **Fishing
  gear** settings page, on by default. Untick it when another addon uses Alt+Click on items (ItemRack, for example):
  Alt+Click then never changes your fishing gear, and the tooltips and hints stop mentioning it. The page's own
  **Add**, **Add all**, **Remove** and typed names work either way.

### Changed

- Alt+Click on items in the bags and on the character panel adds or removes fishing gear with the left mouse button
  only.
- The addon's keys have their own group in **Options → Keybindings → OneKeyFishing** instead of the shared "AddOns"
  group. Keys you bound before stay bound.
- The bundled catch database now knows 1708 fishing places (17 new) and 4 more items, from the catches players shared.

## [1.10.0] - 2026-12-13

After this update, restart the game: a `/reload` does not load the addon's new files.

### Added

- **The Stranglethorn Fishing Extravaganza helper.** Notices before the Sunday contest (a day, an hour, 30 and 5
  minutes ahead), at its start, at the first winner and at its end, once per contest, each with a chat link that
  opens the new contest window. During the contest in Stranglethorn Vale a Speckled Tastyfish counter with your pace
  sits under the indicator and in the compact statistics; at 40 a loud notification and a map pin on Riggle Bassbait.
  Rare contest fish and your win get loud notifications. On contest day the world map, the battlefield map and the
  minimap show where players caught Tastyfish, coloured from green (the most) to red. The window (minimap menu,
  `/okf event`) shows the status, your progress, a checklist and where to fish, and a guide to the rules and
  rewards. Everything can be tuned or turned off on the new **Extravaganza** settings page.

### Changed

- **Red notifications stay on the screen for 10 seconds** instead of 3, so an important warning (a camp bonus
  ending, no lure for Luremaster, the skill cap, the contest's last minutes) is read, not glimpsed.
- The bundled catch database now knows 1691 fishing places (45 new) and 13 more items, from the catches players shared.

## [1.9.1] - 2026-12-09

After this update, restart the game: a `/reload` does not load the addon's new files.

### Changed

- **The auction scan moved into a "Fish" tab of the auction house.** The **Scan fish prices** button no longer sits
  above the auction house window, where it could cover another addon's controls. The auction house's tab row (Buy,
  Sell, Auctions, and Auctionator's tabs when it is installed) now ends with a **Fish** tab: click it to see when the
  fish prices were last scanned and how many of your catches have a price, and to start a scan; the panel shows its
  progress. The auction house still opens on Buy. Untick **Show the Fish tab on the auction house** on the **Auction
  prices** settings page to remove the tab (the scan stays in the statistics window, the minimap menu and
  `/okf scan`); while Auctionator's prices are in use there is no tab.
- The bundled catch database now knows 1639 fishing places (36 new) and 11 more items, from the catches players shared.

## [1.9.0] - 2026-12-08

After this update, restart the game: a `/reload` does not load the addon's new files.

### Added

- **The compact statistics window.** An arrow next to the statistics window's close button folds it in place into a
  small strip of this session: fishing time, catches, value and gold per hour, and the items you caught as icons with
  their count (the mouse wheel or the small arrows scroll them; hover for the item and its value, Shift+Click for its
  link). The window remembers whether it was folded and where you put it, for the whole account; Escape leaves the
  compact window open. Fishing mode opens it folded when it starts and closes it when it ends, unless you opened it
  yourself: switch this off with **Open the compact statistics with fishing mode** in the settings.

### Changed

- The statistics' **Top catches** list is now **Best catches**: sorted by **Quality** (the default), by **Price** per
  piece when caught or by **Rarity** (the catch catalog's chance), for **All time** or this **Session**, without grey
  junk. Both choices are kept for the account. The list shows the price of one piece (hover a line for the sum), and
  it fills the room the table leaves: up to 9 items instead of 8.
- The bundled catch database now knows 1603 fishing places (86 new) and 18 more items, from the catches players shared.

## [1.8.4] - 2026-12-04

### Added

- **Your items** on the Fishing gear page (Options -> AddOns -> OneKeyFishing -> Fishing gear): the poles and fishing
  items you carry or wear, with their bonus and slot; **Add** puts one into your fishing gear, **Add all** adds them
  all but the poles. The settings window keeps your bags closed, so this is how the page adds gear without closing it.
- A **Wide-Brimmed Fishing Hat** you wear puts its lure on your pole: the fishing key uses it first, and takes a lure
  from your bags only while the hat is on cooldown (in the half minute after fishing mode puts it on, it waits for the
  hat instead). It is never used from the bags.
- **"Secret" Bait** is applied like the other lures, after the Shiny Bauble.
- **Safe for me** in the best places also hides the spots in a town of the other faction inside a contested zone
  (Tarren Mill, Southshore, Astranaar, Splintertree Post and the others). With it off they show in red, their tooltip
  naming the side; a zone whose every spot is such a town says so when you open it. The zones' gold per hour does not
  change.
- **Shift+Click** an item in "What can be caught here", the catalog, the statistics' top catches or the Fishing gear
  page to put its link into the chat box or the auction house's search, as with an item in your bags. The other way
  too: with the catalog's search box active, Shift+Click an item in your bags or a link in the chat to search for it.

### Fixed

- The fishing bonus of poles and fishing items is read the same way in every client language: in German, Russian,
  Korean and Chinese clients the best pole could be picked wrong. The Wide-Brimmed Fishing Hat no longer counts as
  +25 (its "Use:" line is not a bonus).
- The list of extra fishing gear scrolls: items past the 14th were not shown and could not be removed.
- A grey item on the gear page shows when two items want one slot ("Slot taken by ..."): before, the second one was
  silently never worn.
- Fishing mode names the items of your list that are not in your bags, instead of only counting them.
- Alt+Click adds only an item you have: an Alt+Click on an item link in chat added it before.

### Changed

- **The value of your catch no longer moves with the auction house.** Each catch now keeps the value it had when it
  was caught, like a receipt: two fish caught while one sold for 2 gold stay 4 gold, whatever the price is tomorrow.
  **Value**, **Gold per hour**, **Luremaster value** and the sums in **Top catches** of the statistics window read
  that recorded value. The catalog, the best places and "What can be caught here" still show today's prices.
- A catch made while the item's auction price was older than a day (or missing, or resting on few lots) takes the
  first fresh price once: scan the auction house (or let Auctionator scan) within 7 days and the catch is valued at
  that price, then fixed. The tooltip of the **Value** row says how many pieces still wait. A price learned on
  another character counts too, at the fisher's next login.
- The catches made before this update are valued once, at the prices of the day of the update, and stay there.
- Restart the game after this update: it adds three files, and a `/reload` does not load them. Until the restart
  the values read at today's prices, as before, the worn fishing hat is not used as a lure and no town is hidden;
  nothing is lost.
- `/okf debug` has a **Catch value** section (the one-time valuing of the older catches, the catches that still wait
  for a price).
- The bundled catch database now knows 1517 fishing places (69 new) and 16 more items, from the catches players shared.

## [1.8.3] - 2026-12-02

### Added

- A **Notifications** settings page (Options -> AddOns -> OneKeyFishing -> Notifications) with every notification shown
  on screen: where they show, the catches, the warnings, and the state of the sounds with a button to their page.
- Notifications have a place of their own: **Move notifications** on the page (or `/okf toasts`) shows a sample to
  drag; **Reset** puts it back, **Done** keeps it. The place is kept for all your characters.
- Own switches for "Nothing caught" and for a new trophy (with the trophy notice off, the trophy shows in the catch
  line like any item). "Nothing caught" starts off: the game says "No fish are hooked." itself; turn it on to see a
  line that ran out without a press.
- **Play a sound with warnings** on the Sound effects page (off by default): a red notification about the skill cap,
  a camp bonus or Luremaster plays the game's raid warning sound, also outside fishing mode, never in a fight.

### Changed

- The switches "Show catch notifications", "Remind me about the next Fishing rank", "Warn when a camp bonus is ending"
  and "Warn when Luremaster has no lure" moved from the main settings page to the Notifications page; your choices
  are kept.
- Every notification uses one of three colours: yellow for the ordinary ones, green for good news (a new trophy, a
  rank you can learn), red for warnings.
- Notifications now show at the top of the screen instead of above the fishing indicator; move them where
  you like.
- The skill cap no longer shows the game's raid warning in the middle of the screen: a red notification like the
  other warnings, the chat line and, if you turn it on, the warning sound say it.
- `/okf debug` shows the notifications' place.
- The bundled catch database now knows 1448 fishing places (37 new) and 14 more items, from the catches players shared.

## [1.8.2] - 2026-12-01

### Fixed

- After a death in fishing mode the fishing pole no longer stays in your hands: your weapons and the rest of your gear
  come back as soon as you are alive again.
- A fight that starts while your line is out no longer leaves you with the pole for the whole fight: press your
  toggle key once to end the cast and take your weapons back (with "Leave fishing mode when attacked" on, the chat
  line names the key).

### Changed

- In a fight, your toggle key puts your weapons back in your hands at once and ends fishing mode after the fight,
  whether "Leave fishing mode when attacked" is on or off; it also works right after you left fishing mode with the
  line still out. A weapon you put on by hand while fishing is left alone.
- A death ends fishing mode, also out of a fight and with "Leave fishing mode when attacked" off (a hunter's Feign
  Death is not a death).
- Fishing mode cannot be entered while dead or as a ghost ("Cannot enter fishing mode while dead.").
- `/okf debug` shows what your toggle key brings back in a fight and what an owed gear restore waits for.
- The bundled catch database now knows 1411 fishing places (9 new) and 2 more items, from the catches players shared.

## [1.8.1] - 2026-11-30

### Fixed

- A cast you cut short yourself (a recast to land the bobber in a pool, a step, another spell before a bite) no
  longer counts as **Nothing caught** and shows no "Nothing caught" notice: a miss is now only a cast the game ended
  without loot (no fish hooked, or the line left until it ran out). The statistics window has a new row, **Cut
  short**, for the others (also a cast a fight ended, a stun or a knockback); **Casts** still counts every cast, and
  Top catches lists 5 items when every row is shown. Your statistics from before keep their old count. A press of
  the fishing key while the line is out is a hook press: without a fish it stays **Nothing caught**.
- The **Nothing caught** share on "What can be caught here" counts only the casts the game ended, for the data of
  this version on; older data and players who have not updated keep their recasts in it until newer casts outweigh
  them. Item chances and the best places' gold per hour never counted misses and do not change.
- `/okf debug` lists how the last five casts ended (catch, miss or cut short), for bug reports.
- The statistics window no longer leaves empty rows where the camp bonus and Luremaster rows would be: the rows
  close up, and Top catches lists up to 8 items again while those rows are hidden.
- No empty strip under the statistics window's buttons when **Scan auction prices** is hidden because the prices
  come from Auctionator (in languages where that button takes a row of its own).
- The **Auction prices** settings page follows your catches and a statistics reset while it is open, and counts an
  item by its price source once the game has loaded it after a login (before, its counts stayed a step behind).
- A version of Auctionator the addon cannot use is named as such on the **Auction prices** page ("This version of
  Auctionator is not supported."), instead of "Auctionator is not installed."

### Changed

- The switch **Use scanned auction prices for catch value** is now **Use auction prices for catch value**: it also
  covers Auctionator's prices. Your setting stays as it was.
- Please update so your casts cut short count apart in the shared data too: older versions share them as misses.
- The bundled catch database now knows 1402 fishing places (59 new) and 10 more items, from the catches players
  shared.

## [1.8.0] - 2026-11-29

### Added

- **Luremaster.** The Legacy talent gives an extra fish now and then while a lure is on your pole. The addon tells
  that extra fish apart from the catch itself: the shared chances, pieces and gold per hour no longer grow with the
  talent, so players with and without it see the same numbers for a water, and the talent's part is kept on its own.
- A **Luremaster** filter button ("Luremaster: Off") on "What can be caught here", the catch catalog and the best
  places adds the talent's extra fish at the rank you choose (Rank 1 or Rank 2, yours marked), to see what it
  brings at a water. The talent's extra fish follow each place's own catch: what one rich spot shows does not raise
  a whole zone. Items that came as an extra fish carry the talent's icon, and their tooltip shows the chance
  without and with the talent.
- The statistics window counts the talent's extra fish and their value, once it brought one; Top catches lists 6
  items to make room.
- A notice when you start fishing with the talent, no lure on the pole and none in your bags (**Warn when
  Luremaster has no lure** in the settings).
- `/okf debug` has a Luremaster section: the rank, the lure and how the last catches were sorted.

### Fixed

- With a lure and the talent under a Fishing Rack or a Fishing Hut, the talent's extra fish was counted as a camp
  bonus catch. Only the camp's own extras (a Bloated fish, ore, a herb, cloth and the like) count now.
- "Cannot apply <lure>, skipping it" no longer comes for a lure whose use was cut short: by leaving fishing mode (it
  was judged at the next start, with the weapon back in the hand), by a fight or by a death; such a lure was skipped
  for the whole session.
- The Stranglethorn Fishing Extravaganza's Keefer's Angelfish, Brownell's Blue Striped Racer and Pale Ghoulfish no
  longer make a camp bonus catch when they come beside a fish, like the contest's other fish.

### Changed

- Players with the Luremaster talent: please update. Older versions share the talent's extra fish as ordinary
  catches.
- The bundled catch database now knows 1343 fishing places (52 new) and 14 more items, and holds the first
  Luremaster data, from the catches players shared.

## [1.7.2] - 2026-11-27

### Fixed

- Leaving fishing mode right after entering it (a double press of the toggle key, lag, or a mob attacking at once)
  left the fishing pole in your hands and your weapon and off-hand item in your bags, and the addon never put them
  back. The game takes a moment to answer each gear swap; the addon now waits for that answer before it puts your
  gear back. Entering right after leaving no longer leaves you fishing without the pole either, and neither does
  entering while a spell is being cast (a mount being summoned): the pole goes on when the cast ends.
- With a two-handed pole, an off-hand item and full bags, fishing mode turned on without the pole (the game refused
  the swap). It now stays off and says that a free bag slot is needed for the off-hand item.

### Changed

- `/okf debug` shows the gear swaps still waiting for the game's answer ("swap in flight").
- The bundled catch database now knows 1291 fishing places (15 new) and 6 more items, from the catches players
  shared.

## [1.7.1] - 2026-11-27

### Fixed

- A raid marker could not be set from a unit's menu in a fight ("Interface action failed because of an AddOn" and the
  offer to disable OneKeyFishing) once the addon's minimap menu or a filter menu had been opened first in the session.
  The game's menus share their rows with every menu of the game, and rows first created for an addon's menu stay
  marked as the addon's. The addon's menus (the minimap button, the filters, the language, the Import and export
  choice) are now its own and no longer touch the game's menus.

### Changed

- `/okf debug` lists the actions the game blocked because of the addon ("Errors and blocked actions"), with where
  they came from, whether you were in a fight and the addon's last menu. A bug report then shows the cause without
  any preparation.
- The bundled catch database now knows 1276 fishing places (26 new) and 7 more items, from the catches players
  shared.

## [1.7.0] - 2026-11-26

### Added

- **Import and export** of catch data: a new settings page (also `/okf share export` and `/okf share import`)
  turns your catch data into one string to copy, and reads a string another player pasted in. Data then travels
  without both players being online, across the factions too. Every imported record passes the exchange's checks, a
  damaged or cut string is refused whole, and imported data counts even with the shared catch database off.

### Changed

- The bundled catch database now knows 1250 fishing places (121 new) and 30 more items, from the catches players
  shared on both factions of the PvE and PvP game modes.
- Best places: **Safe for me** also hides the zones and capitals of the other faction, on every game mode (an
  Alliance character sees Alliance and contested zones, a Horde character Horde and contested zones). With Safe for
  me off they are listed with their level in red.

### Fixed

- The minimap button's menu: **Statistics** opens the Statistics tab, like **Catalog** and **Best places** open
  theirs (it opened the tab used last). The settings' **Open statistics** button does the same, and no longer closes
  an open window.

## [1.6.1] - 2026-11-24

### Changed

- The bundled catch database now knows 1130 fishing places (109 new) and 18 more items, from the catches players
  shared on both factions of the PvE and PvP game modes.
- The manual says who the public channel reaches: the addon users of your own faction. The game keeps the channel
  and whispers inside a faction; catches cross to the other faction through Battle.net friends and the data
  bundled with each release.

## [1.6.0] - 2026-11-23

### Added

- **Best places**, a fourth tab of the statistics window: the ten zones that bring the most gold per hour of
  fishing for your skill, with their level (red when above yours), gold per hour and catches. Filters: Skill, Source,
  Safe for me (hides zones more than 3 levels above you), Water or Camp bonus, Kinds (hidden kinds do not count in
  the gold) and Continent. Each zone opens into its subzones and spots with map pins; hovering a place lists the
  items that bring its gold. `/okf best` opens it.
- The minimap button's menu has **Catalog** and **Best places** next to **Statistics**.

### Changed

- The catch catalog lists each subzone of a zone once: a zone opens into its subzones (their chance and catches
  summed over their spots, with a map pin on the best one), a subzone into its spots. Spots without a known subzone
  are grouped under "No subzone".
- The bundled catch database now knows 1021 fishing places (34 new) and 5 more items, from the catches players
  shared.

## [1.5.2] - 2026-11-23

### Added

- Two new kinds in the catch lists: **Trophies**, the 36 weighed fish such as "10 Pound Mud Snapper" or "52 Pound
  Redgill", and **Quest**, the items handed in for a quest or the Stranglethorn Fishing Extravaganza (Nat Pagle's
  fish, Speckled Tastyfish, Electropeller, Gaffer Jack). The kinds now come in the order Fish, Containers, Trophies,
  Potions & drinks, Reagents & herbs, Quest, Other. A kind you hid before stays hidden; the two new ones are shown,
  also when their items used to sit under a kind you hid.
- A trophy collection in the catch catalog: the Trophies header shows how many of the 36 your account has caught, and
  each trophy you caught, on any character, has a check mark on its icon.
- The first catch of a trophy on your account gives its own notification, "New trophy: ... (13/36)", also with catch
  notifications off, and the rare loot sound when the fishing sounds play (fishing mode on, no fight).

### Changed

- The bundled catch database now knows 987 fishing places (40 new) and 8 more items, from the catches players
  shared.

## [1.5.1] - 2026-11-22

### Changed

- The bundled catch database now knows 947 fishing places (122 new) and 20 more items, from the catches players
  shared.

### Fixed

- The addon's hidden chat channel could take chat channel number 1 when it was joined while you were not in
  General (a late General after a login or a `/reload`, a `/leave`): General then came back as the last channel and
  stayed there until "Chat Defaults" was pressed. The addon now waits for General before it joins, up to two
  minutes, and when a channel of the game still ends up behind the hidden channel, the two trade places by
  themselves; General left behind it by an earlier version is put back the same way. Your own channels and an order
  you set by hand in Chat Settings afterwards are not touched, except that General does not stay behind the hidden
  channel when that channel is joined anew. `/okf debug` now shows the hidden channel's chat number.

## [1.5.0] - 2026-11-20

### Added

- Catches made with a camp bonus, the fishing buff of a Fishing Rack or a Fishing Hut placed by a campfire, are
  recorded apart from the others and shared with the rest of your catch data. A cast counts for the bonus when the
  buff was up both when it started and when it ended.
- Bonus catches (such as the Bloated fish, which both camp features give) are marked with the camp feature's icon in
  "What can be caught here" and in the catch catalog, and show their chance among the catches made with the bonus.
  Hover the row for the bonus's name, what to do to get it and its chance "with the bonus"; item tooltips elsewhere
  add the explanation under "Caught in:".
- A **Camp bonus** filter in both tabs, in the place of the Water filter, once a catch with a camp bonus is known:
  **All catches**, **No camp bonus**, **Bonus catches only**, **Fishing Rack**, **Fishing Hut**. The button names
  the chosen value ("Camp bonus: All", "Camp bonus: Rack"). **Bonus catches only** lists just the bonus catches,
  with the same numbers as **All catches**; **No camp bonus** leaves them out.
- A notice 5 minutes before a camp bonus ends and one when it has ended, in fishing mode, with the setting "Warn when
  a camp bonus is ending" (on by default).
- The statistics show "Casts with a camp bonus" and "Bonus catches" (casts with a camp bonus that brought an extra
  item: a Bloated fish or a second item in the loot, quest fish aside) once you fished with a camp bonus.
- Camper's Lure, from a placed Fishing Rack, is applied by the fishing key like the other lures (after the +75 lures,
  before the +50 ones; it needs Fishing 50).
- `/okf debug` has a section "Camp bonus", and the catch database section shows the current place's bonus counts.

### Changed

- The **Skill** filter of "What can be caught here" and of the catch catalog shows the catches of the chosen skill
  range and of every lower one, since more skill never undoes what less skill catches: a place where nobody has
  fished with your skill yet still lists what was caught there with less. Its values read **Up to 74**, **Up to
  149**, **Up to 224**, **Up to 299** and **All (300+)**, your own range marked "(yours)"; the button reads "Skill:
  Up to 224" or "Skill: All", and its tooltip says what the list holds. "All skill levels" is now **All (300+)**,
  and the hint to try it is gone.
- The filter buttons of both tabs write their value the same way in every language, with a capital letter after the
  colon ("Kinds: All", "Skill: All", "Camp bonus: All").
- The share of casts that catch nothing ("Nothing caught") comes from the chosen skill range alone, because less
  skill misses more; below 50 casts in that range it says "little data".
- Small chances are shown with a fraction ("3.4%", "0.47%", "<0.01%") instead of "0%"; from 10% on they stay whole
  numbers.
- The filter buttons of "What can be caught here" and of the catch catalog stand in two rows: Skill and Source, then
  Water or Camp bonus, Kinds and (in the catalog) Sort. The Kinds button of "What can be caught here" has left the
  top right corner.
- The list of "What can be caught here" scrolls and shows every item (no more "and N more"); its hints and the
  line about the shared catch database are now at the top, above the catch counts.
- The catch catalog's status line ("Counting the catch...", "No item matches the search.") stands under the search
  box.
- "Per catch" drops the ".0" of whole numbers: "1" instead of "1.0", "1.3" otherwise.
- The bundled catch database now knows 825 fishing places (300 new) and 44 more items, from the catches players
  shared, and holds the first catches made with a camp bonus.

### Fixed

- The addon's coloured lines in item tooltips ("Caught in:", the fishing gear lines, the grey auction price with
  "(few lots)") keep their colour when another addon or the game resets the tooltip's line colours; before, they
  could turn white.
- Four Bloated fish (Bloated Mackerel, Bloated Albacore, Bloated Bristle Whisker Catfish, Bloated Whitescale Salmon)
  are listed under the kind "Containers" like the other Bloated fish, not under "Other".

## [1.4.0] - 2026-11-18

### Added

- With the Auctionator addon installed, the catch values use its auction prices: scan with Auctionator as you do
  anyway, and the statistics, the catalog and the catch values follow, without a second scan. Your own stored prices
  fill in for items Auctionator has not seen, and a catch is never valued below its vendor price. The addon's own
  scan buttons are hidden while Auctionator's prices are in use, and `/okf scan` says so.
- A settings page "Auction prices": the switch "Use scanned auction prices for catch value" moved there from the
  main page; under it "Take prices from Auctionator" (on by default; turn it off to go back to the addon's own
  scan); which source is in use, and how many of your catches have a price from Auctionator, from the addon's scan,
  from a vendor only, or none.
- The statistics window's line about the values names Auctionator as the source and says how many of your catches
  it has no price for.
- `/okf debug` has a section "Auction prices".

### Fixed

- The debug report window closes by its close button in a fight; before, the button did nothing until the fight
  ended.
- Opening the minimap button's menu in a fight no longer shows the game's "Interface action failed because of an
  AddOn" line; in a fight the menu has no title.
- The statistics window and the debug report window no longer show through each other when they overlap, and a
  click on one brings it to the front.

## [1.3.2] - 2026-11-18

### Changed

- **The auction scan** covers every item of the catch catalog, not only your own catches, so the catalog and "What
  can be caught here" show auction prices for fish you never caught. Your own catches are scanned first, then the
  addon's bundled data, then items known from other players. The first scan of a visit takes about a minute.
- The scan is several times faster right after a login and no longer loses prices: it waits for the game's item
  data before asking, sends the next request as soon as the auction house takes one, and loads further pages only
  while the price is still open. Bound items, which cannot be sold, are not searched.
- A press within 15 minutes of a scan searches only what was not scanned yet (a scan cut short by closing the
  window goes on where it stopped); when everything is fresh, the press scans everything again.
- When the auction house stops answering (it then shows nothing until you log out and in), the scan stops within
  10 seconds, keeps the prices found and says so once in chat; until it answers again the button above the auction
  window and the minimap menu say "Auction house not answering", the other scan buttons say why on hover. The item
  it was waiting for is not searched again until the next version of the addon; when it was an item known only
  from other players, none of those are.

- The item tooltips of the statistics window's lists show the addon's auction price as "Auction price
  (OneKeyFishing)", so it is told apart from an auction addon's line (which shows the cheapest auction, not the
  average the addon uses).
- The bundled catch database now knows 446 fishing places (139 new) and 31 more items, from the catches players
  shared.

### Removed

- The **Scan auction prices** button of the settings page: opening the settings closes the auction window, so it
  could never be pressed. Use the button above the auction window, the statistics window's or the minimap menu.

### Fixed

- Auction prices of items that do not stack (the "Pound" fish, for example) were divided by the number of equal
  auctions, so they came out far too low and the vendor price was used instead. The saved auction prices are
  forgotten once with this update; the next scan brings them back.

## [1.3.1] - 2026-11-17

### Added

- **Sort** in the catch catalog: by name, by price (the dearest first, with the price of each item in its row;
  "No price" for items without one) or by chance (the chance in the item's best zone). The order applies inside each
  kind and is kept between sessions. The catalog's buttons are now in three rows: the search; Skill, Source and Water;
  Sort and Kinds.

### Changed

- The bundled catch database now knows 307 fishing places (235 new) and 29 more items, from the catches players
  shared.
- `/okf debug` has a section "Seed items without a kind" (empty in a release; it helps prepare the bundled data).

## [1.3.0] - 2026-11-17

### Added

- "Sound effects" settings page (also `/okf sound`), every option off until you turn it on:
  - **Play fishing sounds**: a bell when you cast, a sound when you hook, and a notification when the loot
    holds an Uncommon or better item; a "Turn fishing sounds on / off" entry in the minimap button's menu too.
  - **Volume** of these sounds, 0 to 100 % in steps of 10, without touching the game's volumes.
  - **Fishing sound in the background**: the game's "Sound in Background" for the time of fishing mode.
  - **Splash focus while fishing**: music, ambience and dialog silenced and effects raised, so the splash stands out.
  - In a fight the sounds are silent and the focus is lifted; everything the page changes comes back when fishing
    mode ends.
- Catch kinds in **What can be caught here** and the **catch catalog**: the items are grouped under Fish,
  Containers, Potions & drinks, Reagents & herbs and Other, and the **Kinds** button hides the kinds you do not want
  to see. The choice is shared by both tabs and kept between sessions; hiding a kind does not change the numbers of
  the others.
- The public channel is back: addon users who share no guild, group or friends list exchange catch data through a
  hidden chat channel again, now that WoW Forever carries addon data in chat channels again. **Use the public
  channel** on the Shared database page turns it off; a popup says so once. If the game stops carrying the data
  again, the addon stops using the channel until the next login.

### Changed

- Fishing mode puts a game setting back only while it still holds the addon's value: a setting you changed
  yourself while fishing (in the game's options) keeps your value.
- The catch database that comes with the addon holds 72 places (26 before), from the catches shared so far.

### Fixed

- A partner who logs in again no longer counts twice in the exchange's player count for an hour.

## [1.2.0] - 2026-11-12

### Added

- "What can be caught here", a second tab in the statistics window: the items of the spot you stand at, with
  their chance, pieces per catch and price, the number of catches behind them and the share of casts that catch
  nothing. Few catches at a spot: the whole map; few on the map too: "Little data". Filters for the skill range
  and for the source (all, or only your own catches). Catches in a cave count for the zone around it.
- A catch database bundled with every release, so the tab has numbers from the first login. Your own catches
  are recorded for it per map, grid cell and skill range, under a random ID (no names; per cell only the average
  spot you fished from and the game's number of the subzone, so spots get a name in every client language).
- Shared catch database: catch counts travel under a random ID and in the background between addon users in your
  guild, group and friends list (Battle.net friends playing WoW Forever included), and what they got from others
  reaches you too. No character names are sent or saved (the players you exchange with directly can tell which
  ID is yours); it pauses in combat, in instances and on loading screens, stays within 50 KB per hour and never
  shows anything in chat. "What can be caught here" counts it under "All" and says how many players the numbers
  come from ("60 catches from 3 players"), with a quiet status line at the bottom.
- "Shared database" settings page: "Use the shared catch database" turns the exchange off (nothing sent or received;
  data received earlier is kept but not counted), with a short text on what is shared and the state. A popup at the
  first login says what is shared and where to turn it off.
- Protections for data from strangers: where five or more players reported a spot, none counts for more than a fifth
  of it; an item that is neither in the bundled data nor in your own catches shows once three players reported it on
  the map; each player's data carries a proof that only its owner can extend, so nobody can make up a newer version
  of it; a version holds at most as much fishing as its steps allow; the bundled data can block a contributor.
  Data that does not add up is refused, and its sender is ignored until the end of the session.
- Items your game client does not know yet show as "Unknown item" with their item ID in the tooltip, and get their
  name once the game knows them.
- "Catch catalog", a third tab in the statistics window: every item of the catch database with a search by its name
  in your client's language, the zones it is caught in with the chance there, and each zone's spots named after their
  subzone. A spot's pin button sets the game's own map pin there with the game's navigation, and asks first when you
  already have a pin of your own. `/okf catalog [name or item link]` opens it, and a click on an item of "What can be
  caught here" opens that item.
- Item tooltips show "Caught in:" with the item's three best zones and its chance; in fishing mode the minimap
  tooltip shows the three most likely catches of the place. "Show catch chances in tooltips" turns both off.
- `/okf share` shows the state of the shared catch database; `/okf debug` has sections for the catch database, the
  exchange and the catalog.
- `/okf debug` ends with the addon's recent errors ("Errors"): where each happened, how often and when, with a few
  lines of the code that failed. Errors still show as before in the game's error window or BugSack.

### Changed

- A lure your Fishing skill is too low for is no longer offered; it is used once your skill is high enough.
- Auction prices: the average of the cheapest fifth of the pieces on sale instead of the cheapest lot, so one
  lot far off the market no longer decides the price. With fewer than 5 pieces or fewer than 3 different
  offers (prices) on sale the price is marked "(few lots)" and the catch value uses the vendor price.
- Slash commands and the `/okf` help are always in English, whatever the interface language.
- When one part of the addon fails, the others keep working: an error in one part no longer stops the others from
  handling the same moment (a failure in the statistics no longer costs the catch database a catch).

### Fixed

- Items your game client does not know yet are counted in the statistics and in your catch data, and fished
  containers of that kind are remembered like the others, so the key opens them and the auction scan includes them.
- After setting a map pin, the world map no longer fails in a fight ("Interface action failed because of an
  AddOn"): the pin no longer opens the map, and its message says to open it.
- Leaving fishing mode in a fight no longer raises "Interface action failed"; the gear comes back when the fight
  ends.
- In a fight the fishing key now pauses and says so, instead of trying to cast, and the indicator shows "Paused in
  combat". The pause also covers the hook: a bobber still out when a fight starts can no longer be hooked until it
  ends.
- An attack in fishing mode (with "Leave fishing mode when attacked" on) now says that the mode ends after the
  fight.
- No more Lua error in dungeon fights ("attempt to compare ... a secret string value") from the next Fishing rank
  advice; its "can learn" notice now waits for the end of a fight.
- Fishing mode no longer picks a pole your Fishing skill is too low for; it takes the best one you can use.
- The manual no longer promises a navigation arrow on screen for the next-rank pin.
- One catch reads "1 catch" instead of "1 catches" in the zone list of the statistics window and the session line
  of the minimap tooltip.
- No more Lua error window while fishing in a dungeon ("attempt to perform string conversion on a secret string
  value"); there the indicator shows "Hook!" while the bobber is out, since the game hides which object you face.
- The minimap button's tooltip no longer loses its colours (every line white) now and then.

## [1.1.0] - 2026-11-05

### Added

- The addon speaks your language: English, Deutsch, Español (EU), Español (AL), Français, Українська, 한국어,
  Português, 繁體中文 and 简体中文. It follows the game client's language (English when there is no translation,
  also on a Russian client).
- Language setting at the top right of the settings page: pick a language by its own name, or "Game client
  language". Українська is available this way. A change applies after a reload, which the addon offers.
  Korean and Chinese read best on a Korean or Chinese game client: on a client in another language some
  tooltips are a little too narrow for them.
- On a client without a translation (a Russian one, for example) the addon says once in the chat that other
  languages can be picked in the settings. Nothing is switched for you.
- The description in the game's addon list is in the client's language, and the addon sits in the Professions
  category there.
- Decimal numbers in the statistics use the game client's decimal separator (2,5 on a German client), whatever
  the interface language.
- The next Fishing rank in the statistics window and the minimap tooltip: what it waits for (skill or character
  level) and where it is learned.
- A map pin with the game's navigation arrow for the Expert book seller and the Artisan quest giver: a Pin button
  in the statistics window, an entry in the minimap menu and a map link in the chat. A pin you set yourself is
  replaced only after you confirm.

### Changed

- The rank reminder follows the game's rules: a short notice once per session when the next rank can be learned
  (skill 50, 125, 225 with character level 10, 20, 35; it waits for the level), and the large on-screen message at
  the cap only the first time in a session (later entries into fishing mode repeat it in the chat). These notices
  show even with catch notifications off. The setting is now called "Remind me about the next Fishing rank".
- The names in the rank advice (the book, the quest, the places, the ranks, the NPCs) are the ones your game client
  shows, in its language, so they match the map and the quest log whatever language the addon is in.
- Buttons grow to fit longer texts, and the statistics window puts its buttons on two rows when they do not fit
  in one; long statistics labels are cut at the first column (the tooltip shows them in full).
- `/okf debug` shows the language setting, the language in use and the client language.
- The player manual ships inside the addon folder as `README.md`, next to `CHANGELOG.md`.

### Fixed

- The Fishing gear settings page no longer shows empty rows with Remove buttons, or an error when you hover them,
  the first time you open it in a session.
- `/okf debug` shows the whole Gear section when you have no lure in your bags.
- The minimap tooltip, the settings page and the indicator show both keys when you bound two keys to an action
  (for example one per keyboard language), in the order of the game's Keybindings window; the indicator puts them
  on two lines.

## [1.0.0] - 2026-10-23

First public release, for WoW Forever.

### Added

- One key for the whole fishing loop: cast, hook the bobber and loot. The same key also applies a lure
  (the best one in your bags that is not on cooldown) and opens fished clams and containers.
- Fishing mode: one toggle that sets up auto loot, soft-target interact, the camera and your fishing gear,
  and puts everything back when you leave it, after a `/reload`, a disconnect or a crash.
- Gear swap: the best pole in your bags (or the one you chose) plus your extra fishing items. Only the slots
  that were changed are restored. Alt+Click items in your bags to add or remove them.
- Action indicator with the next action, a cast bar, a "No bobber" warning and the session timer.
- Catch notifications.
- Statistics per session, per zone and in total: casts, catches, misses, fishing time (paused while AFK),
  catch value, catches per hour and gold per hour. The window explains every row, updates when something
  happens (only the time ticks while you fish), has a Refresh button and shows the date of the last
  auction scan.
- Auction house scan of everything you have caught; the catch value uses the higher of the vendor and the
  auction price.
- Fishing rank cap warning with where to learn the next rank.
- Minimap button and Addon Compartment entry with a menu for every action; a settings panel for every feature.
- `/okf debug`: a report to copy into bug reports.
- Works with a game client in any language. The interface is in English for now.

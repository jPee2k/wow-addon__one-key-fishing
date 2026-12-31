# OneKeyFishing

Fish with one key in **WoW Forever**: the same key casts, hooks the bobber and loots. No mouse, no clicking on the
bobber.

Every action is a real key press. The addon never reacts to a bite by itself, does not listen to sounds and uses
no external tools, so it stays within Blizzard's add-on rules.

It works with a game client in any language. The addon itself speaks English, Deutsch, Español (EU), Español (AL),
Français, Українська, 한국어, Português, 繁體中文 and 简体中文: it follows your game client's language, or the one
you pick in the settings.

## Quick start

1. Install the addon into `World of Warcraft\_forever_\Interface\AddOns\OneKeyFishing` (the CurseForge app does
   this for you) and restart the game. A `/reload` does not pick up a newly installed addon.
2. Open **Options → Keybindings → OneKeyFishing** and bind two keys:
   - **Fishing action (cast / hook)**: a letter key such as `R`, or a mouse side button;
   - **Toggle fishing mode**: for example `Shift+F`.
3. Go to the water and press **Toggle fishing mode**. Your pole goes on, the camera zooms in and the indicator
   appears.
4. Press the **fishing action** key: you cast.
5. Wait for the splash and press the **same key** again: you hook and loot the fish.
6. Press **Toggle fishing mode** again when you are done: your weapons, gear, camera and game settings come back.

One fishing round:

| You press | Indicator shows | What happens |
|---|---|---|
| Action key | `Cast` | Fishing is cast, the bobber lands |
| (wait for the splash) | `Hook!` | |
| Action key | `Hook!` | The bobber is hooked, the fish is looted |
| Action key | `Apply lure` | The pole had no lure: your worn Wide-Brimmed Fishing Hat, or a lure from your bags, puts one on |
| Action key | `Open` | A clam you caught is opened |
| Action key | `Cast` | The next cast |

> **Keyboard language.** Punctuation keys (`'` `;` `[` `]` `,` `.` `/` `` ` ``) are named by the character the
> current Windows keyboard language types, so a `'` bound on English is a different key for the game on another
> language and the binding stops working after you switch. Every binding has two slots: bind the key once per
> language. Letters, numbers, F-keys and mouse buttons work on every language. This is how WoW works, not the addon.
> The minimap tooltip, the settings page and the indicator show both keys of each binding.

## What the addon does

- **One key** for everything: cast, hook, loot. The same key applies a lure (the best one that is not on
  cooldown and that your Fishing skill is high enough for, Camper's Lure from a Fishing Rack and "Secret" Bait
  included) and opens fished clams when needed. A **Wide-Brimmed Fishing Hat** you wear comes first: the key uses the
  hat to put its lure on your pole, and takes a lure from your bags only while the hat is on cooldown. In the half
  minute after fishing mode puts the hat on (the game's cooldown for a newly worn item), the key waits for the hat
  instead.
- **Fishing mode**: one toggle that sets everything up (auto loot, the interact icon over the bobber, gear,
  camera) and puts it all back afterwards, also after a `/reload`, a disconnect or a crash.
- **Gear swap**: the best pole in your bags (or the one you chose) plus your fishing items. On exit only the slots
  it changed are restored.
- **Indicator**: what the key will do next (`Cast`, `Hook!`, `Apply lure`, `Open`), a cast bar, the session timer
  and a warning when the bobber is in the water but not targeted.
- **Notifications** on screen for every catch and every miss, the first catch of a [trophy](#catch-catalog) on your
  account, the next Fishing rank and the warnings, in three colours, at a place you choose; each has its own switch
  (see [Notifications](#notifications)).
- **Statistics**: casts, catches, misses, fishing time and the value of the catch, per session, per zone and in
  total. A catch keeps the value it had when it was caught.
- **What can be caught here**: the items of the spot you stand at, with their chance, pieces per catch and price,
  from your own catches, the catch database that comes with the addon and the catches of the addon users you play
  with.
- **Fishing pools**: casts into a school of fish are counted apart from open water, with their misses; a notice
  names a pool under your mouse, and the pools' spots show on the world map, the zone map and the minimap.
- **Camp bonus**: catches made with the fishing buff of a Fishing Rack or a Fishing Hut are counted apart, the bonus
  catches are marked and can be filtered, and a notice comes before the buff ends.
- **Luremaster**: the extra fish of the Legacy talent is kept apart from the catch, so the shared numbers stay the
  same for every player; a button shows what the talent adds at a water.
- **Shared catch database**: catch counts travel under a random ID between addon users in your guild, group and
  friends list, and through a hidden chat channel to every other addon user, in the background. Two settings turn it
  off.
- **Auction scan**: prices of every fish in the catch catalog, used for the catch value.
- **Auctionator prices**: with the Auctionator addon installed, the catch value uses its prices and no second scan
  is needed.
- **Next rank reminder**: when the next Fishing rank can be learned, where, and a map pin to the place.
- **Safe in combat**: when attacked with "Leave fishing mode when attacked" on, the weapons come back at once and
  fishing mode ends after the fight; in a fight the fishing key pauses. If the attack comes while your line is out,
  or the setting is off, press your toggle key once in the fight: it ends the cast and puts your weapons back in your
  hands at once (the rest of your gear comes back after the fight). It works the same right after you left fishing
  mode with the line still out.
- **After a death**: dying ends fishing mode; your game settings and camera come back at once, and your weapons and
  the rest of your gear as soon as you are alive again (the game does not let anyone change gear while dead).
- **Minimap button** with a menu: every action is available without typing a command.

## Fishing gear

By default the addon equips the **best pole in your bags** that your Fishing skill allows (by fishing bonus, then
by item level).

To choose your own items:

- Open **Options → AddOns → OneKeyFishing → Fishing gear**. **Your items** lists the fishing poles and the items
  with a Fishing bonus you carry or wear (with their bonus and slot), and a Wide-Brimmed Fishing Hat (**Lure hat**).
  **Add** puts one into your fishing gear (a pole becomes your chosen pole); **Add all** adds every item but the
  poles. **Extra fishing gear** above it scrolls, so any number of items fits; **Remove** takes one out. **Use the
  best pole automatically** clears the chosen pole. You can also type an item name or paste a link and press **Add**.
- Or **Alt+Click** an item with the left mouse button in your bags or on the character panel (with the settings
  closed, or in a bag addon's window) to add it to your fishing gear; Alt+Click it again to remove it. Only items you
  have can be added: an Alt+Click on an item link in chat says "Not in your bags.". If another addon of yours uses
  Alt+Click on items (ItemRack, for example), untick **Alt+Click items to add or remove fishing gear** on the
  **Fishing gear** page: Alt+Click then never changes your fishing gear, and the tooltips stop mentioning it. The
  page itself works as before.
- Two items for one slot (a Lucky Fishing Hat and a Wide-Brimmed Fishing Hat, or a third trinket): the first one in
  the list is worn, and the other one is greyed, with "Slot taken by" and the item that takes its slot. Remove the
  first one to wear the other.
- When fishing mode starts and an item of your list is not in your bags (sold, banked), the chat names it: "Not in
  your bags: ...".

Example: you add *Nat Pagle's Extreme Anglin' Boots* and *Lucky Fishing Hat*. When fishing mode starts, the addon
puts on the pole, the boots and the hat. On exit it puts back your weapons, your normal boots and your normal
helmet. If you had no helmet, the hat goes to your bags. Slots it did not touch stay as they are.

The previous items are saved right away, so a `/reload`, a disconnect or a crash will not leave you in fishing gear.
The game takes a moment to answer each swap, and the addon waits for that answer: leaving fishing mode right after
entering it (or the other way round) still ends with the right gear in your hands.

Fishing poles take both hands, so the pole pushes an off-hand item (a shield, a second weapon) into your bags. Keep
one bag slot free for it: with full bags fishing mode does not turn on and says so.

## Statistics

Open them with `/okf stats`, Shift+Click on the minimap button or from its menu. The window has four tabs at the
bottom, **Statistics**, **What can be caught here**, **Catch catalog** and **Best places**; `/okf stats` and
Shift+Click open it on the one you used last, the menu's **Statistics** and the settings' **Open statistics** on the
Statistics tab.

**The compact window.** The arrow next to the close button, on every tab, folds the window in place into a small
strip with this session's **Fishing time**, **Catches**, **Value** and **Gold per hour**, and under them the items
you caught this session as icons with their count, in the order of the Best catches list (no junk). Turn the mouse
wheel over the icons, or click the small arrows at their ends, to see the rest; hover an icon for the item, how many
pieces you caught and what they were worth, Shift+Click it for its link. The arrow unfolds the window on the tab that
was open. The window remembers whether it was folded and where you dragged it, for every character of the account;
`/okf stats` opens it the way you left it, and the menu's **Statistics** (or another named tab) unfolds it. Escape
closes the full window but leaves the compact one on the screen, so it can stay open while you play; close it with
its **×**. With **Open the compact statistics with fishing mode** on (the default, in the settings), fishing mode
opens the compact window when it starts and closes it when it ends, unless you opened the window yourself or
unfolded it meanwhile.

Shift+Click an item in the addon's lists (**What can be caught here**, the catalog, the statistics' Best catches and
the two lists of the Fishing gear page) to put its link into the chat box, or at the auction house into its search
box, as with an item in your bags. The other way works too: click into the catalog's search box, then Shift+Click an
item in your bags or an item link in the chat, and its name goes into the search.

- **Session**, **This zone** and **All time** columns in three sections: **Time** (time fishing, time casting),
  **Results** (casts, catches, nothing caught, cut short, catches per hour; and, once you fished with a [camp
  bonus](#camp-bonus), casts with a camp bonus and bonus catches; once the [Luremaster](#luremaster) talent brought
  an extra fish, the Luremaster extra fish) and **Money** (value, gold per hour, and the value of Luremaster's extra
  fish). Rows that have nothing to show yet stay out and leave no gap; the Best catches list below takes the room
  they leave: 9 items, or 5 once both the camp bonus and the Luremaster rows are shown. **Nothing caught** counts the casts the game ended without loot
  (no fish hooked, or the line left until it ran out); **Cut short** the casts that ended before the game's answer: you
  ended them (a recast, a step, another spell) or a fight did (a stun, a knockback). A press before a bite answers
  "No fish are hooked.", like a press after a missed bite, so both count as Nothing caught. For the casts you
  finished since 1.8.1, **Casts** is the three together (a cast still running is already in Casts; older statistics
  keep their recasts in Nothing caught). Hover a row name to see how it is counted. Decimal numbers use your game
  client's separator (2,5 on a German client), whatever the interface language.
- **Value is a receipt.** Each catch keeps the value it had at the moment it was caught (the higher of the vendor
  and the auction price then), so **Value**, **Gold per hour** and **Luremaster value** do not move when prices
  change later: two fish caught while one sold for 2 gold stay 4 gold. Only a catch made without a fresh price can
  change, once: when the item's auction price was older than a day (or missing, or resting on few lots), the catch
  is valued at the price known then and takes the first fresh price that comes within 7 days, from your next scan or
  Auctionator's (also one made on another character, at this character's next login); after 7 days it stays as it
  is. The tooltip of the **Value** row says how many pieces still wait. Items that cannot be sold at auction, junk,
  and every catch made with auction prices off are fixed at once; only an item your game client does not know yet
  is recorded without its vendor price and takes it once the game sends the item's data. The catches made before this change were valued
  once, at the prices of the day of the update.
- **Best catches**: your best items, of **All time** or of this **Session** (the button at the right of the title),
  in the order you pick with **Sort**: **Quality** (the default: epic, rare and uncommon items first, then by price),
  **Price** (what one piece was worth when you caught it) or **Rarity** (the lowest chance in the catch catalog
  first; items with little data, then items the catalog has no place for, at the end). The right column shows the
  price per piece when caught (a dash for an item that had no price), or under Rarity the catalog's chance. Hover a
  line for the pieces you caught, their value when caught and the price per piece. Grey junk is left out. Both
  choices are kept for every character of the account. Rarity needs the catalog: right after a login the list says
  "Counting the catch..." for a moment and then sorts by itself. Items your game client does not know yet are
  counted too and show by their number until the game knows them.
- **Zones** of all time.
- **Refresh** recomputes everything now. Otherwise the numbers change only when something happens (a cast, a
  catch, a miss, a zone change, an auction scan); only the time rows tick while you fish. The session shows
  `H:MM:SS`, the zone and all-time columns `1h 23m`.
- The line under the skill shows when auction prices were last scanned, or that the values use Auctionator's prices
  and how many of your catches it has no price for; the next line says what the next Fishing
  rank waits for and where it is learned, with a **Pin** button for the book seller and the quest giver.
- **Reset session** and **Reset all** ask for confirmation first.

The timer runs only while fishing mode is on. It pauses while you are AFK (you can turn that off).

## What can be caught here

The second tab of the statistics window lists what the spot you stand at gives:

- every item caught there, with its **chance** (how many catches contained it), the **pieces per catch** and its
  **price**, plus how many catches the numbers are based on and how often a cast there catches nothing;
- a spot is a part of the map (the map is split into a 10 by 10 grid). When a spot has fewer than 50 catches, the
  tab shows the whole map and says so; with fewer than 50 there too, it shows **Little data** instead of
  percentages. Small chances keep a fraction ("3.4%", "0.47%", "<0.01%"); from 10% on they are whole numbers;
- under the place, a few hints when they apply (such as "Click an item to see where else it is caught.") and a quiet
  line with the state of the [shared catch database](#shared-catch-database); then the catch counts, three rows of
  buttons (**Skill** and **Source**; then **Water** and **Kinds**; then **Luremaster** and **Camp bonus**; **Water**
  shows once pool catches are known, **Camp bonus** once camp catches are, and choosing one of the two sets the other
  back to all) and the list, which scrolls;
- **Pieces per catch** has one decimal when it needs one ("1.3"), and none for a whole number ("1");
- **Skill**: the catches of a skill range and of every lower one (more skill never undoes what less skill
  catches): **Up to 74**, **Up to 149**, **Up to 224**, **Up to 299** or **All (300+)**. Your own range is the
  default, marked "(yours)" in the menu, and follows your skill as it grows until you pick another value (kept until
  the interface reloads). The share of casts that catch nothing comes from the chosen range alone, since less skill
  misses more: "Nothing caught: little data" until that range has 50 casts. It leaves out the casts players cut
  short (since 1.8.1; older data still holds them). Hover the button for what it holds;
- **Source**: **All** (your catches, the catch database bundled with the addon and what other players shared with
  you) or **Only mine**. Under **All** the tab says how many players the numbers come from ("60 catches from 3
  players");
- the items are grouped by kind, under **Fish**, **Containers** (chests, crates, trunks, clams), **Trophies** (the
  weighed fish such as "10 Pound Mud Snapper"), **Potions & drinks**, **Reagents & herbs**, **Quest** (items handed in
  for a quest or the fishing contest) and **Other**; **Kinds** hides the kinds you do not want to see: tick and
  untick them in its menu ("Kinds: 2 of 7" says a filter is on). The choice is the same in the catch catalog and is kept
  between sessions. Hiding a kind does not change the chances of the others; with every kind hidden the tab says
  "The kind filter hides every item.";
- on a zone with [fishing pools](#fishing-pools), the place line ends with the pools' icons, "Fishing pools: 12 spots"
  and a pin button that sets a map pin on the nearest one; the **Water** button (once pool catches are known) shows
  **Pools** or **Open water** alone, each with its own "Nothing caught" share;
- a bonus catch of a [camp bonus](#camp-bonus) carries the camp feature's icon at the end of its name, and the
  **Camp bonus** button filters the list by it (**Bonus catches only** shows just the bonus catches);
- an item your game client does not know yet (some items in WoW Forever stay unknown until you find one) shows as
  **Unknown item** with a question mark icon; its tooltip says how many players reported it on this map, whether the
  bundled data has it, and its item ID. Once the game knows the item, its name and icon appear;
- click an item to see where else it is caught, in the [catch catalog](#catch-catalog).

The numbers come from casts in fishing mode. Every release of the addon brings the catch database gathered so far,
so the tab has numbers from your first login; your own catches are added to them, nothing is counted twice.

What is stored: per place only counts (catches, misses, casting time, items) and the average spot you fished from
inside the grid cell, under a random ID of your account. No character names, guild, times or gear. With the [shared
catch database](#shared-catch-database) on, the same counts go to the addon users you play with; they also reach the
bundled database through the author's own client.

## Catch catalog

The third tab of the statistics window lists every item of the catch database: your own catches, the bundled data
and, with the shared catch database on, what other players reported.

- **Search**: type part of an item name, in your game client's language and in any letter case; the list narrows
  with every letter. Grey items only show when you search for them. An item your game client does not know yet
  stays out of the list until the game loads it. A line under the search box says when the catalog is still being
  counted or the list is empty ("No item matches the search.").
- **Filters**, in three rows as on the "What can be caught here" tab: **Skill** (**All (300+)** by default; a value
  holds the catches of its range and every lower one) and **Source** (**All** or **Only mine**); then **Water**
  (with pool data), **Kinds** and **Sort**; then **Luremaster** and **Camp bonus** (once a catch with a
  [camp bonus](#camp-bonus) is known). The list is grouped under the same kind headers as on the other tab, and
  a kind you hide there is hidden here too. A search whose matches are all hidden says "The kind filter hides the
  matches."; an item opened by its link or from the other tab always shows, whatever its kind.
- **Trophies**: the Trophies header shows how many of the 36 weighed fish your account has caught ("Trophies
  (12/36)"), and each one you caught, on any character, has a check mark on its icon. A catch the addon does not
  record (in an instance, or without a map position) does not count. The first catch of a trophy gives a
  notification "New trophy: ... (13/36)", with the rare loot sound when the fishing sounds play (fishing mode on,
  no fight).
- **Sort**: **Name** (alphabetical, the default), **Price** (the dearest first) or **Chance** (the highest chance
  first), inside each kind. The right end of each row shows what the list is sorted by: the number of zones, the
  price per piece (the same value the statistics use: the vendor price or your last auction scan, whichever is
  higher; "No price" when there is none, listed last), or the chance in the item's best zone ("Little data" items
  last). Your choice is kept between sessions, for all your characters.
- **An item**: click it to see the zones it was caught in, with its chance there, the zone's catches and the span
  of skill it was caught with, the best zones first; zones with fewer than 50 catches come last with **Little
  data**. Hover a zone for how many players the numbers come from. Click a zone's **+** to see its subzones, each
  listed once in your language with its chance and catches summed over its spots; click a subzone's **+** to see its
  spots (their coordinates), each with its own chance and catches. A subzone with a single spot shows as that spot;
  spots without a known subzone are grouped under **No subzone**.
- **Map pin**: the pin button of a spot sets the game's own map pin there (a subzone's pin button marks its spot
  with the best chance): it shows on the world map and the minimap
  (with the minimap's arrow). A short message says so and tells you to open the world map to see it (even with catch
  notifications off); the addon does not open the map itself. If you already have a pin that the addon did not set,
  it asks before replacing it. The arrow on screen depends on the game's navigation setting. Instances and spots
  without a position have no pin button.
- The tab follows new catches and new data from other players while it is open, keeping your search, the chosen
  item and the open zones. `/okf catalog` opens it; `/okf catalog <name>` searches, and an item link (shift-click an
  item into the line) opens that item.

**Catch chances in tooltips**: the tooltip of any item in the database adds **Caught in:** with its three best
zones and its chance there, also for chat links. In fishing mode, the minimap button's tooltip adds the three most
likely catches of the place you stand at. **Show catch chances in tooltips** in the settings turns both off.

## Best places

The fourth tab of the statistics window lists the ten zones that bring the most gold per hour of fishing: the value
of a catch there (each item's chance, pieces and price, the price as the statistics count it: the higher of the
vendor price and your auction prices) times the catches an hour of casting brings there.

- **Columns**: the place, the skill span it was fished with, the zone's level (red when it is above your level or
  the zone belongs to the other faction),
  the gold per hour and the catches. A zone with fewer than 50 catches is not ranked. A "*" after the gold means
  that a quarter or more of the catch there has no price: the real gold may be higher.
- **Filters**: **Skill** (your range by default; pick another to see what you will earn later), **Source**, **Safe
  for me** (on: the zones and capitals of the other faction are hidden, and any zone more than 3 levels above you,
  contested zones only by their level; off: they show, their level in red; inside a contested zone, the spots in a
  town of the other faction, such as Tarren Mill or Southshore, are hidden with it on and shown in red with it off,
  their tooltip naming the side; a zone whose every spot is such a town says so when you open it), **Water** and **Camp bonus** as on the other tabs,
  **Kinds** (hidden kinds do not count in the gold, so hiding Containers shows what fish alone earn) and
  **Continent** (all, Kalimdor or the Eastern Kingdoms). Safe for me and Continent are kept for each character,
  the kinds for the account, the others start over at every login.
- **Subzones and spots**: click a zone's **+** to see its subzones and spots, as in the catalog; each subzone and
  spot has its own gold and its map pin, and a subzone's pin marks its best spot.
- **Tooltip**: hover a row for the items that bring the most gold there, with their chance, price and share of the
  gold, and how many players the numbers come from.
- **Fishing pools**: a subzone or spot where catches from [fishing pools](#fishing-pools) are known carries a fish
  icon, and its tooltip says "This subzone has fishing pools." or "This spot has fishing pools."; a zone with pools
  says "This zone has fishing pools." in its tooltip.
- `/okf best` opens the tab; the minimap button's menu has **Catalog** and **Best places** next to **Statistics**.

## Fishing pools

Schools of fish (Oily Blackmouth, Firefin Snapper, Stonescale Eel, Floating Wreckage, Sagefish and the others) give
other catches than the open water around them. The addon counts the casts into a pool apart, so "What can be caught
here" and the catalog can show the pools and the open water each with its own chances and misses.

- **How a cast is told apart**: the game gives an addon no way to see a pool, so the addon puts together what it can
  read: the name under your mouse (rest the mouse on the school for a moment before you cast), the pools' bright
  spots ahead of you, the next casts from the same place, and the catch itself (a trunk or a Stranglekelp only comes
  from a pool). A dimmed spot ahead is not enough: there, hover the school (or catch a trunk) once and the spot turns
  bright. A cast it cannot place counts as open water. `/okf debug` shows how the last casts were judged.
- **Notices**: the first time in a session you fish near a pool the addon tips you to hover it (on screen for 10
  seconds and in the chat); a "Fishing pool nearby" notice
  names a pool the first time your mouse rests on it in a session. **Fishing pool notices** on the
  [Notifications](#notifications) page turns both off; the casts are still told apart.
- **On the maps**: the pools' spots show as the icon of their fish on the world map, the zone map and the minimap;
  a spot a player caught from (you, three players, or the bundled data) is bright, a spot only known from the
  pools' spawn data is dimmed. Hover a spot on the world map for its kinds. **Show fishing pools on the maps** in
  the [settings](#settings) takes them off.
- **Learning**: the addon knows the pools' names in the game's languages. A name it does not know (a client in
  Italian, for example) is learned after you caught from that pool at two places, and spots are learned from your
  own pool catches. With the [shared catch database](#shared-catch-database) on, the names and spots you learned
  travel with your catch counts; a name or spot from others is used once three players report it.

The bundled spawn spots come from two MIT-licensed projects, pfQuest and Forever Nodes (their notices are in the
addon's `GameData/PoolSpots.lua`).

## Stranglethorn Fishing Extravaganza

Every Sunday from 14:00 to 16:00 realm time, schools of fish show along the coast of Stranglethorn Vale. Catch 40
Speckled Tastyfish and bring them to Riggle Bassbait in Booty Bay: the first 250 players of each game mode win the
Arcanite Fishing Pole, an Extravagant Extravaganza Coin and the title Master Angler. Riggle takes fish until 17:00.
The addon helps on any character with Fishing; nothing of it plays a game action for you.

- **Notices**: a day, an hour, 30 minutes and 5 minutes before the start (the last one in red), the start, the first
  winner (red: the prizes are going) and the end. Each comes once per contest, also over several characters, as a
  notification and a chat line; the chat line's **[Extravaganza]** link opens the contest window. They wait while
  you are in a dungeon or a fight. The schedule follows the game's calendar when it lists the contest.
- **The counter**: during the contest in Stranglethorn Vale, two lines under the indicator and in the compact
  statistics: "Tastyfish 12/40" and, after a few fish, about how long to 40 at your pace and the time left (red when
  your pace will not make it). At 40 it turns green: "Bring them to Riggle".
- **At 40**: a loud notification, and a map pin on Riggle Bassbait with the minimap's arrow (once per contest; the
  game asks before it replaces a pin of your own).
- **Rare fish**: a rare contest fish gets a loud notification with what Fishbot 5000 gives for it; it expires in 4
  hours. The win gets "You are this week's Master Angler!", and the compact statistics show until when the title
  lasts.
- **Catch areas**: on the contest day the world map, the battlefield map and the minimap show where players of the
  addon caught Speckled Tastyfish, from green (the most) through yellow and orange to red (few); paler areas come
  from one player only. The areas come from the bundled and the shared catch database.
- **The window** (the minimap menu's **Extravaganza** entry, `/okf event` or the chat link): **Contest** shows the
  next contest or the time left, your progress, a checklist (Fishing skill, a pole, lures, free bag slots) and
  where to fish: Riggle, Jang and Fishbot 5000 with map pins, then the places by how many Tastyfish were caught
  there. **Guide** explains the rules, the preparation, the rare fish and the rewards; its **Farther camera** button
  lets the camera zoom out farther (the same as `/console cameraDistanceMaxZoomFactor 4`), **Default camera** puts your
  own limit from before back (or the game's, when the limit came from the console).
- **Settings**: the **Extravaganza** page. **Extravaganza helper** turns all of it off (the window and `/okf event`
  still work); each row turns off one part: the notices before the start or during the contest, the counter under
  the indicator or in the compact statistics, the pin at 40, the catch areas, and whether the areas show on contest
  day or always.

## Camp bonus

A **Fishing Rack** or a **Fishing Hut** placed by a campfire gives you and your group a fishing buff for an hour
("Uncommon Fishing", "Rare Fishing"): the **camp bonus**. Under it some casts bring an extra **bonus catch** next to
the fish: a Bloated fish with either camp feature; with the Fishing Hut also a herb, ore, a metal bar, a hide or
enchanting dust.

- The addon records the casts made with a camp bonus apart from the others (and shares them like the rest of your
  catch data). A cast counts for the bonus when the buff was up both when the cast started and when it ended.
- A bonus catch carries the camp feature's icon at the end of its name in "What can be caught here" and in the catch
  catalog, and its chance is the chance among the catches made with the bonus. Hover the row for the bonus's name,
  what to do to get the catch and its chance "with the bonus" (for example "0.47% with the bonus (3 players)").
  Item tooltips elsewhere (bags, chat links) add the explanation under **Caught in:**. A Bloated fish shows the
  icon of the camp feature it was caught with most often there (the Fishing Rack's when there is no such catch yet),
  and its explanation names both.
- **Camp bonus** filter in both tabs, once a catch with a camp bonus is known: **All catches** (the default, every
  login), **No camp bonus**, **Bonus catches only**, **Fishing Rack** and, with data for it, **Fishing Hut**. The
  button shows the chosen value in short: "Camp bonus: All", "Camp bonus: No bonus", "Camp bonus: Bonus only",
  "Camp bonus: Rack", "Camp bonus: Hut". It takes the place of the **Water** filter, at the start of the second row
  of buttons.
  - **Fishing Rack** and **Fishing Hut** count only the casts made with that bonus: every item those casts brought,
    with its chance among them.
  - **No camp bonus** counts the other casts; it also holds older catches for which the bonus is not known. Bonus
    catches (those with the icon) are left out of its list.
  - **Bonus catches only** keeps the list of **All catches** but shows just the bonus catches (those with the
    icon), with the same numbers. Where none was caught the tab says "No bonus catch has been recorded here yet."; in
    the catalog an item's page still shows all its zones.
- **Notices**: in fishing mode a red notification shows 5 minutes before a camp bonus ends and when it has ended, also
  with catch notifications off (**Warn when a camp bonus is ending** on the [Notifications](#notifications) page). A
  buff lost in a fight is noticed after the fight only when **Leave fishing mode when attacked** is off: with it on,
  fishing mode ends with the fight and no notice comes.
- **Statistics**: **Casts with a camp bonus** and **Bonus catches** (casts with a camp bonus that brought an extra
  item: a Bloated fish or a second item in the loot; quest fish, which can come beside a fish without a bonus, do
  not count) show at the end of **Results** once you fished with a camp bonus.
- **Camper's Lure**, from a placed Fishing Rack (+60, needs Fishing 50), is applied by the fishing key like any other
  lure: after the +75 lures and before the +50 ones. "Secret" Bait (+25, no skill needed) comes after the Shiny
  Bauble.

## Luremaster

The **Luremaster** talent of the Legacy professions tree gives an extra fish now and then while a lure is on your
pole (rank 1 about one catch in four, rank 2 about one in two). The extra fish is another roll of the water's catch:
a second fish in the loot, or the same fish twice in one stack (from a pool, a pool's catch such as a trunk).

- The addon keeps that extra fish out of the shared chances, pieces and gold per hour, so a water shows the same
  numbers to players with and without the talent. Your own statistics keep every fish you brought home.
- **The Luremaster button**: **Luremaster: Off** at the start of the last row of filters on the three tabs, before
  **Camp bonus**, once the data holds the talent's catches.
  Click it and choose **Rank 1** or **Rank 2** (yours is marked; a rank shows once the data holds catches with it):
  the chances, pieces and gold per hour then include the talent's extra fish at that rank, with any camp bonus
  choice. The extra fish follow each place's own catch, so what one rich spot shows does not raise a whole zone.
  Choose **Off** for the plain numbers again.
- An item that came as an extra fish carries the talent's icon in the lists (at the end of the name column, left of a
  camp bonus icon when there is one), and its tooltip reads "Without Luremaster: 40%, with rank 1: 50%" (your
  rank, or rank 1 without the talent).
- Under a camp bonus with a lure, a second fish of the water is the talent's, not the camp's: the camp's **Bonus
  catches** count only the camp's own extras (a Bloated fish, ore, a herb, cloth and the like).
- **Statistics**: **Luremaster extra fish** and **Luremaster value** show once the talent brought an extra fish.
- **Notice**: with the talent, at your first cast in fishing mode without a lure on the pole, in the bags ("Secret"
  Bait counts) or worn (the Wide-Brimmed Fishing Hat), a red notification says the talent needs a lure (**Warn when
  Luremaster has no lure** on the [Notifications](#notifications) page).

## Shared catch database


Players who fish together see each other's catches right away, without waiting for the next release:

- **With whom**: addon users in your guild, your party or raid, and your online friends (character friends and
  Battle.net friends playing WoW Forever), and every other addon user the game lets you meet in the public channel
  (below). Data also travels further: what a guild mate got from their friends reaches you too, and each release
  bundles the shared data gathered so far.
- **The public channel**: about a minute after you log in, the addon joins a hidden chat channel,
  `OneKeyFishingShare`, shared by every addon user of your faction, and announces itself there now and then;
  strangers who run the addon then exchange with you by whisper, unseen. The game keeps the channel and whispers
  inside a faction: catches cross to the other faction through Battle.net friends and the data bundled with each
  release. The channel is listed in the **Chat Channels** window and in
  **Chat Settings**, but it is taken out of every chat window: none of its lines show, and General, Trade and your
  own channels keep their numbers: the addon waits for General before it joins (up to two minutes), and if a channel
  of the game still ends up behind the hidden one, the two trade places by themselves. Anyone who joins that channel by its name can see which characters in it use the
  addon. The game allows 20 chat channels: the addon only joins with two slots free, and when you hit the limit
  while it is in its channel, it leaves at once and says so in one line, so your next try works. If you leave the
  channel yourself (`/leave`), the addon stays out of it until your next login. If somebody locks the channel, every
  addon client moves to the same fallback channel (`OneKeyFishingShare2` and so on). If the game stops carrying
  addon data in chat channels (as WoW Forever did for a while in November 2026), the addon stops using the channel
  until your next login, without a line in chat, and `/okf share` says so.
- **What**: the catch counts described above, with the average spot you fished from in each grid cell, under the
  random ID of your account, and the [fishing pools](#fishing-pools)' names and spots your client learned. **No character names** are sent with them, and the names of the players you exchange
  with are never saved. The players you exchange with directly can still tell which ID is yours, since your client
  sends your own data itself; players who get it through others see only who passed it on.
- **Problem report**: your data also carries a small report for the addon's author, so problems are found without
  anybody writing a bug report: the addon's version, the auction items the auction house did not answer (they jam
  it until you log out), and up to 10 of the addon's own error entries, cleaned. It never holds names, chat, places
  beyond the catch data above, text you typed, or anything of other addons (their code, their errors, their file
  paths). Turning the shared database off stops it, also in an [export string](#import-and-export). `/okf debug`,
  section "Shared database", says what your data carries and whether it is sent.
- **When**: in the background whenever you are online, also outside fishing mode. It pauses in combat, in
  instances, on loading screens and where the game restricts addon messages, and stays within a small traffic
  budget (at most 50 KB per hour). Nothing appears in chat.
- **Off**: **Options → AddOns → OneKeyFishing → Shared database**, **Use the shared catch database**. Off means
  nothing is sent and nothing is received; data received earlier is kept but not counted, and counts again as soon
  as you turn it back on. Data you [imported](#import-and-export) still counts. **Use the public channel** below it leaves the channel and keeps the guild, group and
  friends exchange; what came through the channel before still counts. A popup at the first login says the same once
  (and once more after the update that brings the public channel).
- **State**: the line above the catch counts of **What can be caught here**, the settings page and `/okf share` (the
  bundled data and its version, the contributions you hold, the players seen in the last hour, the last exchange,
  the traffic, and whether the public channel is in use or why not). `/okf debug` has the same numbers for bug
  reports, without your ID or anybody's name.
- Data that does not add up (more catches than the casting time allows, impossible item counts) is refused, and the
  player who sent it is ignored until the end of the session. Nothing is ever counted twice, also not after a
  release bundles data you already got from other players.
- **No single player can skew the numbers**: where five or more players reported a spot, no one of them counts for
  more than a fifth of it; the bundled data and your own catches count in full. An item that is neither in the
  bundled data nor in your own catches shows only once three players reported it on that map. Each player's data is
  bound to its owner: nobody else can make up a newer version of it. The author can block a contributor in the
  bundled data, and every client with that release drops it.
- **Trial and Veteran accounts** cannot send addon data; the state then says the exchange is unavailable.
- **Battle.net friends** carry catches across the factions: a friend of the other faction who runs the addon
  exchanges with you directly, and brings along what their side gathered.

### Import and export

Catch data can also travel by copy and paste, without both players being online at once: to a friend of the other
faction, to a player you never meet in game, or into a forum post.

- **Where**: **Options → AddOns → OneKeyFishing → Import and export**, or `/okf share export` and
  `/okf share import`, which open the page on that choice.
- **Export**: choose **Export my data** in the list at the top. The text area fills with one string (it starts with `OKF:`
  and ends with `:END`), already selected: press **Ctrl+C** and paste it wherever the other player reads it. It holds
  your own record first, then the freshest data you got from others, up to about 256 KB. Like the exchange, it
  holds random IDs and catch counts per place, **no names**.
- **Import**: the page opens on **Import a string** (later it keeps your last choice and what you pasted until you
  `/reload`). Paste a string with **Ctrl+V** and press **Import**. Under the area the
  addon tells how many records were new, already known, your own and refused. A string pasted twice brings nothing
  new the second time.
- Every imported record passes the same checks as data from the exchange, so a forged or impossible record is
  refused. A string damaged or cut on the way (by a chat that shortens long messages, for example) is refused whole,
  and nothing of it is stored: copy it again.
- Imported data **counts even with the shared catch database off**, and so do newer versions of the same records
  that come later through the exchange (a player's data that starts a new record later, once it grew large, counts
  with sharing off only when imported again). With the shared database off, an export holds only your own data and
  what you imported.

## The next Fishing rank

| Next rank | Can be learned from | Where |
|---|---|---|
| Journeyman | skill 50, character level 10 | any fishing trainer (capitals and many towns) |
| Expert | skill 125, character level 20 | the book "Expert Fishing - The Bass and You", sold by Old Man Heming in Booty Bay |
| Artisan | skill 225, character level 35 | the quest "Nat Pagle, Angler Extreme" from Nat Pagle in Dustwallow Marsh |

- When the next rank can be learned, a chat line and a green notification say so once per session (also with catch
  notifications off: the reminders have their own setting). Until your character
  has the level, the addon waits and says it once the level is reached.
- When your skill is at the cap (75, 150, 225), a red notification and a chat line say so the first time in a
  session (with the warning sound when **Play a sound with warnings** is on); every time you enter fishing mode
  afterwards, a chat line repeats it.
- The names of the book, the quest, the places and the ranks are the ones your game client shows, in its language,
  whatever language the addon is in.
- For the book and the quest, the chat line ends with a map link, and the statistics window and the minimap menu
  have a pin button: the game's map pin marks the seller or the quest giver on the world map and the minimap (with
  the minimap's arrow); open the world map to see it. The arrow on screen depends on the game's navigation setting.
  A pin you set yourself is replaced only after you confirm (the chat link works like any map link: it sets the pin
  at once and opens the map).
- Turn the reminders off with "Remind me about the next Fishing rank"; the line in the statistics window stays.

## Auction prices

1. Open the auction house and click its **Fish** tab, the last one of the tab row.
2. Press **Scan fish prices** (or use the statistics window's button, the minimap menu or `/okf scan`).
3. The addon looks up every item of the catch catalog, one at a time: first what you have caught, then the
   addon's bundled data, then items known from other players. Bound items cannot be sold and are skipped.

The **Fish** tab comes after the auction house's own tabs and after Auctionator's, in the same look. It shows the
scan button, a status line (the scan's progress, or why a scan cannot start now), where the prices come from with
the time of the last scan, and how many of your catches have which price; the window's title reads
**OneKeyFishing** while it is selected. Click **Buy** or any other tab to go back; the auction house always opens on
**Buy**. A scan goes on when you leave the tab, and the tab shows its progress when you come back.

To remove the tab, untick **Show the Fish tab on the auction house** on the **Auction prices** settings page; it is
gone the next time you open the auction house, on every character of the account, and the statistics window's
button, the minimap menu and `/okf scan` still scan. While Auctionator's prices are in use there is no tab, and the
checkbox is grey with your choice kept.

A scan never starts by itself. A price found less than 15 minutes ago is not looked up again, so a second press
right after a scan, or after closing the window halfway, only looks up what is left; when every price is that
fresh, the press looks up everything again. The first scan of a visit takes about a minute.

Sometimes the auction house stops answering (it then shows nothing until you log out and back in). The scan notices
it within 10 seconds, stops, keeps the prices it found and says so in chat; until it answers again the **Fish** tab's
status line and the minimap menu read **Auction house not answering**, and the scan buttons say why they cannot be
pressed. Log out and back in to bring it back. The item the scan was waiting for is not looked up
again until the next version of the addon; when it was an item known only from other players, none of those are.

The auction price of an item is the average price of the cheapest fifth of all pieces on sale, so a single lot far
below or far above the market does not decide it. When fewer than 5 pieces or fewer than 3 different offers are on
sale (the auction house shows sellers at the same price as one offer; one seller's stack is not a market), the price
is shown with **(few lots)** and the catch value uses the vendor price instead.

The tooltip of an item in the statistics window's lists shows this price as **Auction price (OneKeyFishing)**. An
auction addon's own line in the same tooltip may differ: it usually shows the single cheapest auction.

The catch value uses the higher of the vendor and the auction price at the moment of the catch (see **Value is a
receipt** under [Statistics](#statistics)). To use vendor prices only, turn off **Use auction prices for catch
value** on the **Auction prices** settings page (it switches Auctionator's prices off as well); catches already
made keep their value.

### Prices from Auctionator

When the [Auctionator](https://www.curseforge.com/wow/addons/auctionator) addon is installed and enabled for the
character, OneKeyFishing takes the auction prices from it. Scan the auction house with Auctionator as you do anyway;
the catalog and the price lists follow at once, without a reload, new catches are valued at its prices, and a catch
that waited for a fresh price takes it.

- **Which price**: Auctionator's price when it has one for the item (at any age); otherwise the price of the
  addon's own earlier scan, with its **(few lots)** rule; otherwise the vendor price. A catch is never valued below
  its vendor price.
- Auctionator's price is the single cheapest auction it saw, not the addon's average of the cheapest fifth, so the
  values can differ from the ones of the addon's own scan; they match the price in Auctionator's tooltips.
- **No second scan**: while Auctionator's prices are in use, the auction house's **Fish** tab, the statistics
  window's scan button and the minimap menu's scan entry are hidden, and `/okf scan` answers
  that the prices come from Auctionator. OneKeyFishing sends nothing to the auction house then.
- **Tooltips**: for an item Auctionator has a price for, the item tooltip shows Auctionator's own line and no
  **Auction price (OneKeyFishing)** line; that line stays for an item priced only by the addon's own scan.
- **The statistics window** says under the skill line that the values use Auctionator's prices and, when it has no
  price for some of your catches, how many; run Auctionator's scan to fill them in. Grey junk is not counted there:
  nobody lists it, so no scan would find a price for it.
- **To go back to the addon's own scan**, turn off **Take prices from Auctionator** on the **Auction prices**
  settings page. The prices of your earlier scans are kept and used again, and the scan buttons and the **Fish** tab
  return (the tab at the next opening of the auction house).

The **Auction prices** settings page (**Options → AddOns → OneKeyFishing → Auction prices**) holds both switches,
says which source is in use and counts your catches by where their price comes from: Auctionator, the addon's
scan, a vendor only, or no price at all (bound items, which cannot be sold at auction, are not counted). The
second switch is grey while auction prices are off or Auctionator is not installed; a version of Auctionator the
addon cannot use is named as such ("This version of Auctionator is not supported."). Should Auctionator fail, the
page says so and the addon's own scan is used until you log in again. The counts follow your catches while the page
is open.

## Notifications

**Options → AddOns → OneKeyFishing → Notifications**. Every notification is a short line that rises and fades (a red one stays 10 seconds, the others 3).

- **Colours**: yellow for the ordinary ones (a catch, nothing caught, the map pin), green for good news (a new trophy,
  a Fishing rank you can learn, the Extravaganza's 40 Tastyfish, rare fish and win), red for warnings (the skill cap, a camp bonus ending or ended, Luremaster without a
  lure, a map pin the game refused).
- **Position**: the notifications show at the top of the screen. **Move notifications** closes the
  settings and shows a sample (`/okf toasts` shows it too): drag it where you want them, **Reset** puts it back at
  the top, **Done** keeps the place and opens this page again. Escape or a fight ends it too; the place is kept
  for all your characters. Outside this the notifications never catch a mouse click. Not in combat.
- **Catches**: **Show catch notifications** (what you caught), **Show a notice when nothing is caught** (off at
  first: the game says "No fish are hooked." itself; on, it also marks a line that ran out without a press), **Show a
  notice for a new trophy** (off: the trophy is in the catch line like any item).
- **Warnings**: **Remind me about the next Fishing rank** (see [The next Fishing rank](#the-next-fishing-rank)),
  **Warn when a camp bonus is ending** (see [Camp bonus](#camp-bonus)), **Warn when Luremaster has no lure** (see
  [Luremaster](#luremaster)).
- **Fishing pools**: **Fishing pool notices** (the tip to hover a pool, once per session, and "Fishing pool nearby"; see
  [Fishing pools](#fishing-pools)).
- **Sound effects**: whether the fishing sounds and the warning sound are on, and a button to their page.

## Sound effects

**Options → AddOns → OneKeyFishing → Sound effects**, or `/okf sound`. Every option starts off.

- **Play fishing sounds**: while fishing mode is on, a bell rings when you cast, a sound plays
  when you hook (on the game's answer: the loot, or "Your fish got away!" / "No fish are hooked."), and a
  notification follows when the loot holds an Uncommon (green) or better item or a trophy new to your account. Walking away with the line out plays
  no hook sound. The minimap button's menu has the same switch: **Turn fishing sounds on** / **off**.
- **Volume**: how loud these sounds are, from 0 to 100 % in steps of 10; moving the slider plays a sample. It
  changes only the addon's sounds, never a game volume; the game's master volume and its "Enable Sound" switch still
  apply to them. Greyed out while the sounds are off.
- **Fishing sound in the background**: turns on the game's **Sound in Background** while fishing mode is on, so you
  hear the splash and the addon's sounds with another window in front. It covers all game sound (the game has no
  setting for one addon). Your own setting comes back when the mode ends.
- **Splash focus while fishing**: while fishing mode is on, music, ambience and dialog are silent and sound effects
  are on and at least 90 %, so the bobber's splash stands out. The addon cannot know when a fish bites (the game
  tells addons nothing about it), so this is how it helps you hear the bite.
- **Play a sound with warnings**: a red notification about the skill cap, a camp bonus or Luremaster plays the
  game's raid warning sound, in fishing mode or not. It is the game's own sound, so it follows the game's sound effects
  volume, not the slider above, and works with the fishing sounds off. Silent in a fight.

In a fight the addon plays none of its sounds and lifts the splash focus at once; both come back after the fight if
fishing mode is still on. Every game setting the page changes is put back when fishing mode ends (also after a
`/reload`, a logout or a crash); a setting you changed yourself while fishing keeps your value, also across a
`/reload`. The sounds are the author's own and ship under the addon's MIT license.

## Minimap button

- **Left-click**: toggle fishing mode.
- **Shift+Left-click**: statistics.
- **Right-click**: a menu with every action (mode, statistics, the catch catalog, the best places, the
  [Extravaganza](#stranglethorn-fishing-extravaganza) window with its status, settings, the fishing sounds on or off, auction scan,
  a map pin for the next Fishing rank when it has a place, reset indicator position, debug report).
- **Drag**: move the button around the minimap.
- The tooltip shows the mode, your Fishing skill and the next rank, the session time, your key bindings and short
  instructions; in fishing mode also the most likely catches of the place you stand at; from a day before the
  Extravaganza until its turn-in ends, its status. The button is grey while
  fishing mode is off.

The same entry is in the Addon Compartment (the addons button next to the minimap).

## Settings

**Options → AddOns → OneKeyFishing**.

- **Keys**: the two bindings and where to change them.
- **Features**, each with a checkbox:
  - Auto loot while fishing
  - Show the interact icon over the bobber
  - Leave fishing mode when attacked
  - Equip fishing pole and fishing gear
  - Apply lures automatically
  - Open clams and fished containers
  - Show the action indicator and cast timer
  - Lock the indicator position (drag the indicator to move it while unlocked)
  - Show session fishing time under the indicator
  - Open the compact statistics with fishing mode (on by default: the [compact window](#statistics) opens when
    fishing mode starts and closes when it ends)
  - Pause the fishing timer while AFK
  - Zoom the camera while fishing (set the distance with **−** and **+**)
  - Show the minimap button
  - Show catch chances in tooltips (the zones in item tooltips, the likely catches in the minimap tooltip)
  - Show fishing pools on the maps (the world map, the zone map and the minimap; see [Fishing pools](#fishing-pools))
- **Actions**: Toggle fishing mode, Debug report, Open statistics, Reset indicator position.
- **Language** (top right): **Game client language** follows your client and uses English when there is no
  translation for it (a Russian client gets English, and the addon says once in the chat where to change it). Pick
  a language from the menu to use it instead; Українська is only available this way, because the game has no
  Ukrainian client. The description in the game's addon list always follows the client language, because the game
  shows it before the addon loads. The new language shows after a reload: the addon asks **Reload now** or
  **Later**. Korean and Chinese may show as squares on a client in another language; pick **English** to get a
  readable interface back.
- **Fishing gear**: a page of its own, see [Fishing gear](#fishing-gear).
- **Shared database**: a page of its own: **Use the shared catch database**, **Use the public channel** (greyed out
  while the first is off) with the channel's state, what is shared and the current state; see [Shared catch
  database](#shared-catch-database).
- **Notifications**: a page of its own, see [Notifications](#notifications).
- **Sound effects**: a page of its own, see [Sound effects](#sound-effects).
- **Auction prices**: a page of its own: **Use auction prices for catch value**, **Take prices from
  Auctionator**, the price source in use and the counts of your catches; see [Auction prices](#auction-prices).
- **Import and export**: a page of its own, see [Import and export](#import-and-export).
- **Extravaganza**: a page of its own, the last one, see [Stranglethorn Fishing
  Extravaganza](#stranglethorn-fishing-extravaganza).

## Commands

Typing commands is optional: everything is also available from the menus. `/onekeyfishing` works the same as
`/okf`.

| Command | What it does |
|---|---|
| `/okf` | list all commands |
| `/okf toggle` | enter or leave fishing mode |
| `/okf stats` | show the statistics |
| `/okf config` | open the settings |
| `/okf best` | open the best places to fish |
| `/okf catalog` | open the catch catalog; `/okf catalog <name or item link>` searches or opens that item |
| `/okf event` | print the Stranglethorn Fishing Extravaganza's status and open its window |
| `/okf scan` | scan auction prices of the catch catalog's items (the auction house must be open; not while the prices come from Auctionator) |
| `/okf share` | show the state of the shared catch database; `/okf share export` and `/okf share import` open the Import and export page |
| `/okf sound` | open the Sound effects settings |
| `/okf toasts` | move the notifications: drag the sample to its place, then **Done** (not in combat) |
| `/okf debug` | show a report to copy into a bug report |

## Troubleshooting

- **"No key is bound to 'Fishing action'"**: bind it in Options → Keybindings → OneKeyFishing.
- **"Fishing mode is off"**: the action key only works in fishing mode. Press your toggle key first.
- **"The fishing key is paused in combat"** (the indicator shows "Paused in combat"): the mode is on, but the game
  does not let addons keep the key bound in combat, so it neither casts nor hooks a bobber that is still out. It
  works again when the fight ends.
- **"Leaving fishing mode after combat."**: an attack (with "Leave fishing mode when attacked" on) or the toggle key
  in a fight. The weapons come back as the fight starts; the rest of the gear when it ends. In the fight your toggle
  key puts the weapons back at once (if you had none in your hands before fishing mode, the pole stays until the
  fight ends).
- **"Press ... to take your weapons back."**: the attack came while your line was out, and the game does not let an
  addon swap weapons or end your cast by itself. Press the named key (your toggle key) once: it ends the cast and
  puts your weapons back in your hands.
- **"Cannot enter fishing mode while dead."**: the game does not let anyone change gear while dead or as a ghost.
  Fishing mode works again once you are alive; after a death in fishing mode your gear comes back by itself then.
- **The key stops working after switching the keyboard language**: it is a punctuation key, which WoW names by
  the current language. Bind it in the second slot of the same binding while the other language is on, or use a
  letter, number, F-key or mouse button (see [Quick start](#quick-start)).
- **The indicator shows "No bobber"**: the bobber is in the water but not soft-targeted (or still not after
  3 seconds). Turn the camera towards the bobber. In a dungeon the game does not tell which object you face, so
  the indicator shows "Hook!" there without this check.
- **"Cannot apply ..."**: the lure needs a higher Fishing skill. The addon knows the skill each lure needs and
  does not offer a lure before your skill reaches it; if the game still refuses one, the addon skips it until you
  turn fishing mode on again. A lure tried before the addon could read your skill comes back by itself once your
  Fishing skill reaches its requirement. A lure on cooldown is not skipped: the next ready lure is used instead (or
  none), and the lure is offered again when its cooldown ends.
- **"Cannot open ..."**: the container is locked. The addon skips it for the rest of the session.
- **"Not enough bag space to loot ..."**: a container was opened but its loot did not fit. Free a bag slot and the
  key opens it again.
- **"No free bag space to take off ..."**: free a bag slot, then leave fishing mode again.
- **"Fishing mode needs a free bag slot for ..."**: the two-handed pole pushes your off-hand item into the bags, and
  they are full. Free one bag slot and turn fishing mode on again (if it stayed on without the pole, because the
  bags filled while a swap was on its way, turn it off and on).
- **Something else**: see [Reporting bugs](#reporting-bugs).

## Reporting bugs

1. Type `/okf debug` (or use **Debug report** in the minimap menu or the settings).
2. Click the text in the window, press Ctrl+A and Ctrl+C.
3. Open an issue at https://github.com/jPee2k/wow-addon__one-key-fishing/issues (or a comment on the CurseForge
   page) with the report, what you did and what happened. Copy any Lua error text as well.

The section "Background work" says what the addon's work between frames cost since the login, and "Shared database" how
much of the stored catch data had to be checked again: useful when the game feels slow.

The report ends with the addon's recent errors and blocked actions ("Errors and blocked actions"): where each
happened, how often and when, with a few lines of the code behind it. An error listed there needs no separate copy.
When the game says "Interface action failed because of an AddOn" or offers to disable OneKeyFishing, the report has
what it blocked, whether you were in a fight and the addon's last menu: send it. When one part of the addon fails, the others
keep working.

## Requirements

- WoW Forever (Interface 16001), any client language.
- The Fishing skill.
- No other addons or libraries.

OneKeyFishing is free and open source (MIT license): https://github.com/jPee2k/wow-addon__one-key-fishing.
Changes are listed in `CHANGELOG.md` next to this file.

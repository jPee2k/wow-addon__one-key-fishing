# In-game checklists

The addon cannot be run outside the game, so every feature has a checklist the author walks through in game.
Claude writes the code and the checklist; the author ticks the boxes and reports back; a behaviour counts as
verified only after that (constitution, Principle IV).

## The checklists

| Checklist | Feature | Spec | Needs |
|---|---|---|---|
| [fishing-mode.md](fishing-mode.md) | the 1.0.0 core: fishing mode, the key, gear, lures, containers, statistics, auction prices, the minimap button, settings | none (built before Spec Kit) | one character with Fishing |
| [interface-language.md](interface-language.md) | the interface languages and the language setting | `specs/001-interface-language` | one client |
| [spike.md](spike.md) | the game facts the shared catch database was built on (`/okf spike`), run once before the four below | 002 to 006, their `verification.md` (006: the error log, V42) | a second player, several waters, the auction house |
| [catch-database.md](catch-database.md) | "What can be caught here", the bundled data, robust prices | `specs/002-local-catch-db` | one character, a real seed |
| [catch-exchange.md](catch-exchange.md) | the exchange with guild, group and friends | `specs/003-guild-group-sync` | a second player (and a third) |
| [public-channel.md](public-channel.md) | the hidden public channel and the protections; its chat channel number (step 12) | `specs/004-public-channel-sync`, `specs/022-channel-order` | three accounts sharing nothing |
| [catch-catalog.md](catch-catalog.md) | the catalog tab, map pins, subzones, tooltips | `specs/005-catch-catalog` | two client languages, a fresh item cache |
| [sounds.md](sounds.md) | the "Sound effects" page: the fishing sounds, their volume, background sound, splash focus | `specs/013-fishing-sounds` | one character, a mob for a fight, a second window |
| [catch-filters.md](catch-filters.md) | the item kinds of "What can be caught here" and the catalog: the kind headers, the Kinds menu, the remembered choice | `specs/014-catch-filters` | one character, the bundled data, a second interface language |
| [catalog-sort.md](catalog-sort.md) | the catalog's Sort button: by name, price and chance, the right column, the remembered order, the three rows of buttons | `specs/017-catalog-sort` | one character, the bundled data, an auction scan, a second character, French |
| [auction-scan.md](auction-scan.md) | the rebuilt auction scan: its pace, the catalog's items, fresh prices, the auction house that does not answer, the scan buttons | `specs/018-auction-scan`, its `verification.md` (V54 to V57) | one character at an auction house, a character with few catches, a grey item |
| [auctionator-prices.md](auctionator-prices.md) | Auctionator as the price source: catch values from its prices, the hidden scan entries, the "Auction prices" settings page, the statistics line, the debug section | `specs/019-auctionator-prices`, its `verification.md` (V59) | Auctionator 347 or later, one character at an auction house, a character with Auctionator disabled |
| [camp-buffs.md](camp-buffs.md) | catches with a camp bonus (the buff of a Fishing Rack or a Fishing Hut): the recording, the bonus tag and its chance, the "Camp bonus" filter with "Bonus catches only" and the two rows of buttons, the scrolling list of "What can be caught here", the percentages, the notices, the statistics rows and the bonus catches under the Hut, the colour of the tooltip lines, Camper's Lure, the exchange | `specs/020-camp-buffs`, its `verification.md` (V60 to V69) | Fishing 140 and a Fishing Rack, a campfire, a party member, a mob, French and German, a second player on the new version and one on 1.4.0, a character never buffed, Fishing 300 and a Fishing Hut |
| [skill-filter.md](skill-filter.md) | the cumulative Skill filter of both catch pages: the lists up to the chosen range, the miss rate of that range alone, the "Up to N" menu with "(yours)", the button's tooltip, the texts' width in all ten languages | `specs/021-cumulative-skill-filter` | Fishing 75 to 299, a place with only lower-skill data, an instance or a cave, a character without Fishing, every interface language |
| [item-kinds.md](item-kinds.md) | the item kinds Trophies and Quest and their order, the trophy collection in the catalog (count and check mark), the notice and the rare sound for a new trophy | `specs/023-item-kinds` | one character with Fishing, a water with weighed fish, the fishing sounds on |
| [best-places.md](best-places.md) | the best places tab: the top zones by gold per hour, Safe for me, Continent, the subzones and spots with pins, the tooltip; the catalog's three levels; the minimap menu entries and `/okf best`; V75, V76; Safe for me and the factions (V77) | `specs/024-best-places`, its `verification.md` (V75, V76); `specs/026-safe-faction`, its `verification.md` (V77) | one character with Fishing at level 30 or below, the bundled data, auction prices; a Horde and an Alliance character |
| [import-export.md](import-export.md) | the "Import and export" settings page: export, import on another account, sharing off, a large string, damaged strings, the commands | `specs/027-import-export`, its `verification.md` (V78 to V80) | two accounts, one with other players' data |
| [blocked-actions.md](blocked-actions.md) | the addon's own menus (the minimap button, the filters, the language, the Import and export choice) and a raid marker in a fight after them; the blocked actions in `/okf debug` | `specs/029-blocked-actions`, its `verification.md` (V81, V82) | one character, a mob, Auctionator disabled |
| [luremaster.md](luremaster.md) | the Luremaster spike before spec 028: the talent's rank calls, the lures' enchant IDs, the loot of four sessions (no lure, a lure, the Hut, the Hut with Camper's Lure) recorded by the throwaway OKFSpike addon | the spike of `specs/028-luremaster` (its results in [luremaster-research.md](../research/luremaster-research.md), section 6) | Luremaster rank 1, Fishing 300, ordinary lures, a Fishing Hut and a campfire, one spot of open water, about 2.5 hours |
| [luremaster-feature.md](luremaster-feature.md) | the Luremaster talent: the notice without a lure, the sort in `/okf debug`, the statistics rows, the "Luremaster" filter button with its menu, the talent tag and its tooltip line in the three tabs, the camp bonus count under the Hut and the Rack with a lure, German and Spanish; passed 2026-11-29 | `specs/028-luremaster` (no `VERIFY`; A2 confirmed and A1 seen in game, A3 accepted, in its `verification.md`) | Luremaster rank 1, Fishing 300, Bright Baubles, a Fishing Hut and a campfire, about 45 minutes |
| [tech-debt-batch.md](tech-debt-batch.md) | the tech-debt batch of 1.8.1: the statistics window's rows, Top catches and bottom row (also after a drag), the "Auction prices" page following the catches, its new label and the "not supported" note | `specs/031-tech-debt-batch`, its `verification.md` (V84, V85) | a character with and one without camp bonus casts and Luremaster procs, Auctionator |
| [gear-swap.md](gear-swap.md) | the gear swap that waits for the game's answer: entering and leaving 0.1 s apart both ways, full bags, one free slot, a fight, the exit while the line is out, a `/reload` right after entering | `specs/030-gear-in-flight` (SC-001 to SC-004), its `verification.md` (V83) | one character with a one-handed weapon and an off-hand item, the two-handed Fishing Pole, bags to fill, a mob |
| [honest-misses.md](honest-misses.md) | honest misses: a catch, a press too early and after the bite, a line that runs out, casts cut short (a step, a recast, another spell after a hit), the Cut short row and the sum, a pool's Nothing caught share, the tooltips in two languages | `specs/032-honest-misses`, its `verification.md` (V86) | one character with Fishing, a `/cast Fishing` macro, a mob, a pool if one is near, about 20 minutes |
| [weapons-interrupted.md](weapons-interrupted.md) | the weapons when fishing mode is interrupted: the toggle key in a fight (no cast, the line out, the setting off), the hint, a death and the revival, no entry while dead | `specs/033-weapons-interrupted`, its `verification.md` (V89 to V92) | one character with a one-handed weapon and an off-hand item, the two-handed Fishing Pole, mobs near water, a way to die, about 40 minutes |
| [notification-settings.md](notification-settings.md) | the "Notifications" settings page: the moved switches, the toasts' place and its placement mode (Move notifications, `/okf toasts`, Done, Reset, Escape, a fight), the three colours, the warning sound, no raid warning at the cap | `specs/034-notification-settings`, its `verification.md` (V93 to V95) | a character that played 1.8.2, water, a weak mob; helpful: a camp, Luremaster without a lure, a trophy left, a skill cap |
| [catch-receipt.md](catch-receipt.md) | the catch's value as a receipt: the one-time valuing of the older catches, a closed catch that no scan moves, an open catch that takes the first fresh price once (the addon's scan, Auctionator), few lots, a price learned on another character, an unknown item, the resets, the Value row's tooltip; passed 2026-12-03 (steps 1 to 3 and 9, step 4 in part) | `specs/035-catch-receipt`, its `verification.md` (V98 confirmed, V97 in part, V96 accepted) | a character with a catch history from 1.8.3, an auction house, Auctionator, a second character, about 30 minutes |
| [simple-batch.md](simple-batch.md) | the simple batch of 1.8.4: the fishing bonus by item stat, "Your items" and "Add all", the scrolling gear list with its greyed rows, the missing items named, Alt+Click only for items you have, the slot path, "Secret" Bait, the hostile towns of Safe for me, shift-click links; later the Wide-Brimmed Fishing Hat | `specs/037-simple-batch`, its `verification.md` (V99 to V101, V103; V102 accepted) | a character with a pole and a fishing item, a trinket with a "Use:" effect, an auction house, a mob, a Horde and an Alliance character |
| [best-catches.md](best-catches.md) | Best catches and the compact statistics window: the three orders and two buckets, the list filling the room above Zones, the fold and unfold on every tab, the compact row and its scrolling, Escape and a fight after it, fishing mode opening it, three languages | `specs/036-stats-window`, its `verification.md` (V105, V106) | a character with a long catch history, one with and one without the camp bonus or Luremaster rows, a second character, a mob near water, German, French and Ukrainian |

The steps still open after 1.2.0 are listed in [docs/release-plan.md](../release-plan.md).

## How a checklist is built

Every checklist has the same parts, so it can be followed top to bottom:

1. **Header**: the feature, its spec, what the checklist closes (the `VERIFY` ids of the feature's
   `verification.md`, when it has one) and what it needs (characters, accounts, clients, a second player).
2. **Setup**: install the build (`npm run install-addon`, or `npm run link` once), restart the game when a file was
   added to the TOC, log in on the right character.
3. **Steps**, numbered and grouped by screen or action. Each step says what to do, what to expect, and which
   assumption it closes (`V12`, `FR-007`). A `[ ]` box is ticked when the step passed; anything that looks wrong is
   noted next to it. `____` is a blank for a value or a report to paste.
4. **Results**: date, client language, build, problems found.

## Reporting back

- Paste the ticked checklist, the notes and every `/okf spike` or `/okf debug` report into the conversation.
- Facts about the game API go into `docs/forever-api.md`; a wrong assumption is fixed in the code with a test, and
  its `VERIFY` marker is removed only after the fix passed in game.
- A step that cannot be run (no second player, no pool nearby) is marked "skipped: why" and stays open.

# Developer documentation

| Read | For |
|---|---|
| [`../CLAUDE.md`](../CLAUDE.md) | the rules that always apply, the module map, the messages, the Forever API traps: the entry point |
| [`../.specify/memory/constitution.md`](../.specify/memory/constitution.md) | the project principles the rules come from |
| [development.md](development.md) | the tools (`npm run check`, `npm test`, build, link, harvest), the test suite, packaging, the definition of done |
| [forever-api.md](forever-api.md) | what is known about the WoW Forever API, how to check a call, the facts verified in game, the open questions for the spike |
| [fishing-investigation.md](fishing-investigation.md) | how fishing works in WoW Forever beyond the API: the camp features (Fishing Rack, Fishing Hut) and their fishing auras, what changes a catch, items and skill sources, profit, what it means for the catch database, the in-game checks still open |
| [research/best-places-research.md](research/best-places-research.md) | pre-spec research for the best places to farm (spec 024): gold per hour by place, the filters, the three-level place list, the agreed decisions; section 4, the factions of "Safe for me" (spec 026): the zones' territory in the game's data, the API, the decisions |
| [research/extravaganza-research.md](research/extravaganza-research.md) | pre-spec research for the Stranglethorn Fishing Extravaganza helper and the new item kinds (quest fish, weighed fish): schedule, NPCs, quests, items, yells, API, what other addons do, the in-game checks |
| [research/luremaster-research.md](research/luremaster-research.md) | pre-spec research for the Luremaster talent (spec 028): the Legacy tree and the talent in the game's data, what the extra fish does to the addon's numbers, the lures a pole can hold, the agreed decisions, the spike's in-game checks |
| [research/fishing-pools-research.md](research/fishing-pools-research.md) | pre-spec research for the fishing pools: why the loot cannot tell a pool, the pools' IDs and pool-only items in the game's data, the client's possible signals, what other addons do (the tooltip's name), the options and the spike's checks |
| [research/fishing-mode-combat-research.md](research/fishing-mode-combat-research.md) | pre-spec research for spec 033: the pole left in the hands after a death, a fight during a Fishing channel and the toggle key in a fight; how the addon and the client handle it, the options, the agreed decisions, the spike's checks |
| [research/import-export-research.md](research/import-export-research.md) | pre-spec research for the import and export of catch records (spec 027): what limits the exchange, the export-string pattern, what a string holds and how it is checked, the agreed decisions |
| [research/notifications-settings-research.md](research/notifications-settings-research.md) | pre-spec research for spec 034: one settings page for the notices on the screen, the toasts' own place and placement mode, one style of three colours, the warning sound, the raid warning dropped; how the addon and the client work, the options, the agreed decisions, the spike's checks |
| [research/catch-receipt-plan.md](research/catch-receipt-plan.md) | the plan for spec 035: the catch's value as a receipt (the value recorded at the catch instead of today's prices), the open receipt that takes the first fresh price, the snapshot of the old catches; how the addon works today, the agreed decisions, what was ruled out, the in-game checks |
| [research/best-catches-plan.md](research/best-catches-plan.md) | the plan for spec 036: "Best catches" instead of "Top catches" in the statistics tab, ordered by quality, price per piece or rarity, for all time or the session, taking the window's free height; the compact statistics window (the session in one row of numbers and a row of item icons, opened and closed with fishing mode); how the addon works today, the agreed decisions, what was ruled out, the in-game checks |
| [architecture/](architecture/) | the modules in detail: [core](architecture/core.md), [game data](architecture/game-data.md), [fishing mode](architecture/fishing-mode.md), [catches and statistics](architecture/catch-and-stats.md), [catch database](architecture/catch-db.md), [fishing pools](architecture/pools.md), [catalog](architecture/catalog.md), [exchange](architecture/exchange.md), [Extravaganza helper](architecture/contest.md), [UI](architecture/ui.md) |
| [notifications.md](notifications.md) | every way the addon tells the player something (toasts, chat lines, popups, sounds, the indicator, tooltips): the channels, how they differ, and each notice with its text, source and setting |
| [languages.md](languages.md) | the interface languages, how one is chosen, the rules for translation files |
| [publishing.md](publishing.md) | branches, release steps, Blizzard's add-on policy and the CurseForge requirements |
| [release-plan.md](release-plan.md) | the accepted assumptions and in-game checks left after 1.2.0, and what 1.2.1 waits for |
| [checklists/](checklists/README.md) | the in-game checklists, one per feature, with the template and the order |
| [ROADMAP.md](ROADMAP.md) | what is not built yet |
| [tech-debt.md](tech-debt.md) | the known issues with their severity, and the review history |
| [history/](history/) | finished plans kept as a record: the MVP, the 1.0.0 publication, the shared catch database design, the sound research ([sounds-plan.md](history/sounds-plan.md)), the auction scan and Auctionator prices ([auction-plan.md](history/auction-plan.md)) |
| `../specs/<nnn>-<name>/` | one folder per feature (Spec Kit): spec, plan, research, data model, contracts, tasks, `verification.md` (the `VERIFY` ids), `quickstart.md` (what the tests prove) |

The player manual is [`../OneKeyFishing/README.md`](../OneKeyFishing/README.md); it ships inside the addon.

# Research: Collection Mode (spec 045)

Facts were read in the code of 2026-12-31 (`a0c99a2`); "seen" means seen in the game by the author.

## R1. Where the switch acts

- **Decision**: `tools/install.mjs`. It copies `dist/OneKeyFishing` as today and then, with `OKF_COLLECT=1`, adds
  `Collect/` and its TOC lines to the installed copy.
- **Rationale**: `dist/` and its zip stay free of the mode, so no package made on this computer can hold it, whatever
  `.env` says (FR-002). `tools/build.mjs` does not change at all.
- **Alternatives**: a flag of `tools/build.mjs --dev`: `npm run dev` also makes a zip that could be handed on. A key in
  the game: a locked feature in every player's copy (constitution, Principle I), removed by editing one line.

## R2. Where the files are

- **Decision**: `Collect/` in the repository root, listed in the `ignore` block of `.pkgmeta`; installed as
  `OneKeyFishing/Collect/`.
- **Rationale**: the release service moves the whole folder `OneKeyFishing/` into the package, not only the TOC's files.
  `npm run check` already refuses a root entry that `.pkgmeta` neither packages nor ignores.
- **Alternatives**: `tools/collect/` (ignored already, but addon code is no tool); `OneKeyFishing/Collect/` with an
  ignore line (one missing line from shipping it).

## R3. What the addon has to offer for it

- **Decision**: nothing new for the mode, the page and the texts. The exchange gets two changes later (R12, R13).
- **Findings**: `Share.SetSessionRules` / `ResetSessionRules`, `Share.AddStatusLine`, `Debug.AddSection`,
  `MinimapMenu.AddEntries` and `SettingsUI.AddPage` are documented (`specs/027-import-export/contracts`).
  `SettingsUI.CreatePage(build)` makes a page at its first show. `/okf` reads `ns.COMMANDS` at each call, and
  `Core/Commands.lua` is the TOC's last file, so a file after it can add its entry in the sorted place.
- **Rationale**: the smallest change of what players get.

## R4. The translations

- **Decision**: `Collect/Locales/enUS.lua` sets its keys on `ns.L` as the addon's own does. Each other file wraps the
  fill function of its language: the addon's fill runs, then the mode's.
- **Findings**: `ns.translations[code].fill` runs once, in the addon's `ADDON_LOADED`, after every TOC file has loaded,
  and is then dropped. So a wrap made while the files load is in time, and only the language in use is built.
- **Alternatives**: a function `ns.ExtendTranslation` in `Core/Localization.lua` (code every player would carry); the
  texts in the addon's own locale files (the check refuses unused keys, rightly).
- A small helper for the wrap would be the same three lines in nine files; it is a local function of `enUS.lua`, which
  loads first, handed on as `ns.Collect.Translate(code, fill)`.

## R5. The session rules

- **Decision**: `{ gap = 25, strangerChance = 1, offerOthers = false }`, as measured and used so far; since the change of
  2026-12-31 also `budget = 200 * 1024` (R12).
- **Findings**: the node reads the rules at each start; the floor of `gap` is 15 s. The pause between two sessions with
  the same peer (10 minutes in the group, 30 minutes for the others), the session's size, and the flood limits
  cannot be set from outside.
- **The effect on others**: a peer gives at most one session per 30 minutes (10 in the player's own group), inside its
  own budget. With `offerOthers` off, a peer that lacks a record keeps asking after each pause; this ends with the mode,
  hence the time limit. Since the change of 2026-12-31 that holds only for an own record held back for the budget (R15):
  the records of others are not listed any more, so nobody asks for them (R13).

## R6. The reminder's moments (seen 2026-11-26)

- 5 minutes without input: the away mark (`PLAYER_FLAGS_CHANGED`, `UnitIsAFK`). 25 minutes later: `PLAYER_CAMPING`, then
  20 s of countdown. Moving the character clears the mark; a key press alone may not.
- **Decision**: the call 20 minutes after the mark, and at `PLAYER_CAMPING`; the next one 25 minutes after that when the
  mark stays. The mode's 10 s check also reads the mark, for one whose event was missed.
- `PLAYER_FLAGS_CHANGED` is registered with `ns.RegisterUnitEvent(event, "player", fn)`, as in `Catch/Stats.lua`.
- **Changed from the earlier build**: while the mode is off nothing is noted, so a start while away has no known
  beginning and calls a minute later. It saves the bookkeeping while off (FR-020).

## R7. The call (seen 2026-11-26)

- `FlashClientIcon()` flashes the taskbar icon with the game in the background. `PlaySound(8960, "Master")` is the
  game's ready check sound; rung three times, 1.5 s apart.
- The game mutes itself when its window loses the focus with "Sound in Background" off, and a later change does not
  unmute it. So that setting is on for the whole mode; the game's sound and master volume are raised for the call only,
  about 8 s.

## R8. Sound settings at a logout

- **Decision**: `PLAYER_LOGOUT` (also a `/reload`) puts back every sound setting the mode holds; after a `/reload` the
  resumed mode sets "Sound in Background" again. A crash is a known limit (spec.md, Edge Cases): the game writes no saved
  variables then, so nothing of the player's values reaches the next login (as for fishing mode, spec 015 review 4).
- **Rationale**: fishing mode does the same (`Fishing/Mode.lua`), its handler runs first (it registers earlier), so the
  mode's value is the last word. It also closes the case of an installation without the switch after a logout.
- **Changed from the earlier build**, which put them back only at the next login.

## R9. The player's own logout

- **Decision**: `hooksecurefunc` on `Logout` and `Quit`, set at the first start of the mode in a session (a `/reload`
  that resumes it included). A countdown within 30 s of such a call is the player's.
- **Rationale**: a hook cannot be taken off, so it is made only when the mode is used.

## R10. The rate (SC-003)

- **Decision**: a test of its own, `tests/collect/rate_test.lua`: one collecting node and one ordinary node among
  ordinary peers with differing records, one simulated hour, the budget counted. The network harness of
  `tests/exchange/channel/sim_test.lua` moves to a shared data file beside it that both load; no second copy.
- **Measured (2026-12-31)**: 5 times is not reached. 60 players with 12 records of their own each: 283 records in 18
  sessions against 90.8 (3.1 times); 30 players: 268 against 88.6 (3.0 times). The limit is the hourly sending budget: the
  `DIFF`s took 34 of the 50 KB, and 18 sessions of at most 25 records are 450 records, less than 5 times 91. In a network
  where the players hold mostly the same records, the collecting node got all or most of what it lacked (78 of 78; 179 of
  195), 1.2 to 2.3 times an ordinary one: there is no more to gather. SC-003 was changed on this (R13).
- **Alternatives**: a case inside `sim_test.lua` (it is among the slower files, and the area's tests belong together).

## R11. What is carried over and what is not

- Carried: the behaviour of the mode and the reminder, and their tests, rewritten for the new names.
- Not carried: other tools of that build, its history and its saved field. The old field `author` stays in the author's
  saved data unread; it is small and nothing depends on it.

## R12. How far the hourly budget can go

- **Seen in the game** (the author, 2026-12-31): on another realm the collecting client stands at 50 KB after 20 minutes.
- **Where 50 KB comes from**: a careful starting value ("starting values, to refine after the spike",
  `docs/history/shared-db-plan.md`), never measured against a limit of the game.
- **The client** (export of 1.60.1): no hourly limit in the API documentation; a send answers `AddonMessageThrottle` (3) or
  `ChannelThrottle` (8) when it is too much. By the Retail rules (Warcraft Wiki, `C_ChatInfo.SendAddonMessage`) a prefix
  has 10 messages and gets one back each second, and whispers outside instances are exempt; sessions with strangers are
  whispers. For Forever this is V10, accepted without a check.
- **The server's disconnect**: ChatThrottleLib holds 800 bytes a second safe (its note: 2,000 seem safe with nothing else
  going on). The addon's pace, one whisper of at most 255 bytes per 0.5 s, gives 510 a second, about 1.8 MB an hour.
- **The peers**: `MESSAGE_LIMIT` is 1,160 units of 240 bytes per sender and hour, about 278 KB; released versions have the
  same number. A budget below it cannot make any peer ignore the client, whoever gets the messages.
- **Decision**: 200 KB while collecting, which is also the rule's upper bound. Under the peers' limit with room for the
  small messages. Without the own record (R15) the most sessions a gap of 25 s allows, 144 an hour at about 0.7 KB, take
  100 KB, the half that R15 keeps for them.
- **Alternatives**: no budget (one mistake in the protocol would then send without an end); 400 KB (no gain in the
  simulation, and over what one peer takes).

## R13. The list of what is held

- **Finding**: in each session the client sends a `DIFF` with every unit of the differing 32nd parts of its database, about
  15 bytes each. The maintainer's 509 records make 7.6 KB, and on another realm nearly all parts differ: 50 KB are 6
  sessions. The peer uses the list to ask for what it lacks (never given with `offerOthers = false`) and to renew the
  `seen` of what both hold. What the client itself lacks it finds in the peer's list.
- **Decision**: with `offerOthers = false` the `DIFF` names the units of the own ID only, in both roles. The `SUM` stays
  over everything, so the same parts are compared.
- **Compatible**: a `DIFF` with fewer or no units is valid today (an empty part has none), so no version needs a change.
- **Side effects**: the peer no longer asks for records it will not get (good); it does not renew the `seen` of shared
  records, which only orders what goes first above 20,000 places (harmless for the mode's hours).
- **Measured** in a simulation with the whisper pace: 30 players, one hour, the collecting node holding 500 records of
  another realm.

  | Variant | Records gained | Sent |
  |---|---|---|
  | ordinary rules, 50 KB | 0 | 13 KB |
  | collecting, 50 KB (as first built) | 42 | 49 KB |
  | collecting, 100 KB | 83 | 97 KB |
  | collecting, 200 KB | 90 | 106 KB |
  | collecting, 50 KB, short list | 97 | 18 KB |
  | collecting, 100 KB, short list | 89 | 16 KB |

  Above that the number of players heard is the limit (20 to 24 sessions); 89 to 97 is chance.
- **Measured with the finished change** (`tests/collect/rate_test.lua`, 2026-12-31; 30 players, one hour, 200 KB):

  | Network | Records gained | Sent |
  |---|---|---|
  | R10's: each holds 12 records nobody else has | 314 in 18 sessions, an ordinary node 88.7 (3.5 times) | 17 KB |
  | another realm: 500 records held, a short own record | 74 in 21 sessions | 10 KB |
  | another realm, an own record of 26 KB | 109 in 21 sessions | 89 KB |

  With the whole list again the second network sends far over 50 KB, without the half kept free (R15) the third stands at
  the raised limit at the hour's end, and with 50 KB nobody gets the long own record: the test fails for each.
- **SC-003**: a factor alone says little, because it depends on the network: here the ordinary node gained nothing. So the
  criterion is both: 2.5 times in the network where everybody has something to give (3.0 measured before the change), and
  no stop at the sending limit with 500 records held.
- **Found in the review**: a peer that cannot see the others' records asks for nothing, so both sides take the session for
  one that moves nothing (`peer.idle`), and that mark outlived the mode until somebody's data changed. The mark now says
  under which rule it was made (contracts/session-rules.md); `own_list_test` covers it. The peer's own mark
  cannot know that the rule is over: it starts no session itself until some data change, but the client starts one at the
  peer's next `HELLO`.
- **Alternatives**: a new message that asks without a list (a protocol change, useless with released versions); a shorter
  list for everybody, for example more parts than 32 (the hash message grows, an own feature; not needed, R14).

## R14. The ordinary budget

- **Question** (the author): is 50 KB right for the players?
- **Measured**: 14 players with 500 records each, 95 % of them shared: 16 KB an hour on average, 21 KB at most, and the
  same gain with 200 KB. With 100 records each, 24 players: 20 KB on average, 38 KB at most.
- **Decision**: it stays 50 KB. An ordinary client starts 3 to 4 sessions an hour in the simulated channel (the 4 to 6 of
  spec.md are the game's, the answered ones counted), so its budget is not
  what limits it.
- **Limits of the measurement**: small records, the channel only (no guild or group), few players. A player who changes
  realms with a large database would meet the limit sooner, but with a gap of 120 s and the chance for strangers.
- **To check in the game**: the traffic line of `/okf share` after an ordinary hour in a busy guild.

## R15. The own record and the budget

- **Finding** (the analysis of 2026-12-31): the own record is the one record the mode gives, and on another realm nearly
  everybody lacks it. The records held in the maintainer's database encode to 2.0 KB on average (60 measured) and 9.9 KB
  at most; one may grow to 32 KB. Sessions a budget allows, at 0.7 KB plus the own record each:

  | Own record | 50 KB | 200 KB |
  |---|---|---|
  | none (after a harvest) | 70 | 285 |
  | 2 KB | 18 | 74 |
  | 10 KB | 5 | 19 |
  | 32 KB | 1 | 6 |

  The simulation of R13 had an own record of 3 places, so it did not show this.
- **Decision**: with `offerOthers = false` an own record goes only when at least half of the budget is still free after it:
  `Node:HasRoom(bytes)` is `env.canSend(bytes + budget / 2)` then, and `env.canSend(bytes)` else. No counter of its own is
  needed. `Comm.CanSend` adds 10 % for the part headers to the whole sum, so about 110 KB of the 200 stay free.
- **No repeated sessions**: a session in which nothing came and the only wanted record was held back marks the peer idle
  until there is room for it (`Node:Finish`, `Node:Idle`). `Idle` asked `canSend` for the record alone, which is true
  while half of the budget is free: such a peer would get a session after every pause, for nothing. It asks
  `Node:HasRoom` too. The mark keeps the record's size alone, so after the mode the ordinary check holds by itself.
- **Limit of that mark**: it names both sides' hashes, and the client's own changes with every record it gathers. So
  after the pause per peer (30 minutes for others) one more session of about 0.7 KB may move nothing. Accepted: the
  players heard are the limit, not the bytes (R13), and a mark of its own for the mode would be more state for little.
- **Rationale**: the first players heard still get it and pass it on, so it spreads all the same.
- **Alternatives**: never send it (unfair, and the player's own catches would not spread during the hours of the mode); a
  higher budget (over what one peer takes, R12); a separate count of the own bytes (more state for the same effect).

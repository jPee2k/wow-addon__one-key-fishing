# Architecture: collection mode (an optional build)

`Collect/` in the repository root, `ns.Collect` (spec `specs/045-collection-mode/`). A tool for whoever prepares the
bundled catch database: it makes one client gather the other players' records faster for a limited time, and calls the
player back before the game logs the character out. **No released package holds it.**

## The switch

`OKF_COLLECT=1` in the git-ignored `.env` (or in the environment) makes `npm run install-addon` add the folder to the
installed copy: the files as `OneKeyFishing/Collect/`, their lines at the end of the installed TOC. The command says
whether it did. `dist/`, `npm run dev`, `npm run build`, `npm run link` and the release never hold it, whatever the switch
says. Adding or removing it needs a restart of the game.

The switch is no protection: the code is open, and whoever builds the addon from source can set it. The network bears a
few such clients, because every other client keeps its own limits.

`npm run check` keeps it out (`collectProblems` in `tools/addon.mjs`): no TOC line and no folder of that name inside
`OneKeyFishing/`, `Collect` in the ignore list of `.pkgmeta`, no file of the addon naming `ns.Collect`. It also holds the
folder to the addon's code rules and its texts to all ten languages (`collectTextProblems`), and wants the full set of
files.

## What it does to the exchange

While on, it sets the session rules of the client's own node (`Share.SetSessionRules`, [exchange.md](exchange.md)):

| Rule | Ordinary | Collecting |
|---|---|---|
| between two session starts | 120 s | 25 s |
| a stranger's channel `HELLO` with other data | answered by chance, about 2 hearers in all | never left out by chance |
| other players' records (`offerOthers`) | listed and given | neither listed nor given, only the own record |
| the own record | given while the budget lasts | given only while half of the budget stays free after it |
| sent in an hour (`budget`) | 50 KB | 200 KB, at the same pace |

A stranger's `HELLO` heard during a session or in the 25 s after a start is not remembered: that player waits for its next
one. Guild, group and friends are remembered, as always.

Everything else stays: one session at a time, the pause before the same player is asked again (10 minutes in the group,
30 for others), 25 records and 8 KB a session, a whisper every 0.5 s, the flood limits, the silence in a fight. The 200 KB
are below what a released client takes from one sender in an hour (about 278 KB), so no peer ignores the collecting one.

**The effect on other players**: each gives this client at most one session per pause, out of its own hourly budget. The
records of others this client holds are not listed, so nobody learns of them or asks for them meanwhile; while collecting
it passes nothing on but its own record. That one, when it is long, goes to the first players heard and is held back for
the others, who get it in a later session. All of this ends with the mode, hence its time limit.

**After the mode** the ordinary 50 KB hold at once. When more was sent in the last hour, the client is silent until enough
of that hour has passed, an hour at most: rare with a short own record, usual on another realm with a long one.

**The rate** (`tests/collect/rate_test.lua`, 30 simulated players, one hour; SC-003 asks for 2.5 times and for no stop at
the sending limit). The limit is how many players are heard, not the bytes:

| Network | Records gained | Sent |
|---|---|---|
| each player holds 12 records nobody else has | 314 in 18 sessions; an ordinary client 89 (3.5 times) | 17 KB |
| the collecting client holds 500 records the others lack | 74 in 21 sessions | 10 KB |
| the same with an own record of 26 KB | 109 in 21 sessions | 89 KB |

## Files

Loaded after every file of the addon, in this order. They use the addon's extension points (spec 027), `ns.COMMANDS` and
`ns.translations`; the addon has no code for them.

| File | Job |
|---|---|
| `Locales/enUS.lua` | makes `ns.Collect`; the keys on `ns.L`; `Collect.Translate(code, fill)`, which wraps the fill of the addon's translation |
| `Locales/<code>.lua` | the nine translations |
| `Mode.lua` | the state, start and end, the 10 s check, the log, `/okf collect`, the lines of `/okf share` and `/okf debug` |
| `Reminder.lua` | the absence, the call, the sound settings; hangs on `Collect.private` (`OnStart`, `OnStop`, `OnCheck`, `Test`) |
| `Page.lua` | the settings page (the last one) and the last entry of the minimap menu |

- Off at first and after every login; a `/reload` keeps it with the time left. 2 hours by default, 30 minutes to 12
  hours. Sharing turned off ends it at once.
- Known limit: while the one-time notice about the exchange has never been closed (a fresh account), the exchange does not
  run yet; the mode can be on and gathers nothing. `/okf share` says so.
- `/okf collect` (on or off), `collect <minutes>`, `collect stop`, `collect alarm` (a test call), `collect log`.
- It fires `SETTINGS_CHANGED("collect")` at a start, an end and a new length; it adds no message.
- Saved in `OneKeyFishingDB.collect` (the fields: `specs/045-collection-mode/data-model.md`), made at the first use, never
  sent. The log keeps 40 events with the time and the number of records, no names.
- Off it costs nothing: no timer, no question to the game, the hooks on `Logout` and `Quit` only from the first start of
  a session on, the page built at its first show.

## The reminder

The game marks a character as away 5 minutes after the last input and starts its logout 25 minutes later, with 20 s of
countdown. While the mode is on, the player is called 20 minutes after the mark, once for the absence, and when the
countdown starts (`PLAYER_CAMPING`); after that again 25 minutes later when the mark stays. When the beginning of the
mark is not known (the mode was turned on while away), the call comes a minute later. A logout or an exit the player asked
for calls nobody.

A call is a flash of the taskbar icon, the game's ready check sound three times, and a chat line. **It only calls**: it
gives no input, stops no logout and does not touch the away mark. The player comes back and moves the character, or is
logged out as usual.

## The sound settings

Constitution, Principle III: saved before the change, put back only while they still hold the mode's value.

- "Sound in Background" is on for the whole mode, because the game mutes itself at the moment its window loses the focus,
  and turning the setting on later does not unmute it.
- The game's sound and its master volume are raised for a call, 8 s.
- They come back after the call, at every end of the mode, and at a logout or a `/reload`.
- Fishing mode may hold "Sound in Background" too (`settings.backgroundSound`). Whichever ends first leaves it on for the
  other, and the player's value comes back after both.
- Turned off by the player's hand while the mode is on, "Sound in Background" stays off until the next start, also
  through a `/reload` (`backgroundLeft`); the call is then not heard in the background.
- Known limit: a crash. The game writes saved variables only at a logout, a `/reload` or the exit, so the player's values
  are lost with it; where the game kept the changed ones, the player sets them by hand (as for fishing mode).

## Tests

`tests/collect/` (the real addon with the folder: `load_addon_with_collect`, or `login_with(..., true)`) and
`tests/tools/collect_build_test.mjs`. The rate test shares its simulated network with the channel's
(`tests/exchange/channel/sim_net.lua`). In the game: [collection-mode.md](../checklists/collection-mode.md).

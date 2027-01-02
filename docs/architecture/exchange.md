# Architecture: catch exchange

`Exchange/Comm.lua` and `Exchange/CommReceive.lua` (the transport, `ns.Comm`), `Exchange/Channel.lua` (the hidden public
channel) and `Exchange/Share.lua` (the protocol, other players' records and the state). The spec, model and contracts
are in `specs/003-guild-group-sync/` (`data-model.md`, `contracts/sync-protocol.md` for the wire format,
`contracts/share-api.md`) and, for the public channel and the protections against strangers, in
`specs/004-public-channel-sync/`; the in-game checklists are [catch-exchange.md](../checklists/catch-exchange.md) and
[public-channel.md](../checklists/public-channel.md).

The exchange is one module, `ns.Share`, in five files (TOC order, after `Comm.lua`, `CommReceive.lua` and
`Channel.lua`): `Share.lua` (the module table, the limits and timings, the store of other players' records, the bucket
hashes, the Base64/CBOR codec), `ShareNode.lua` (the protocol node: its summary, peers and sessions),
`ShareProtocol.lua` (the messages HELLO, SUM, DIFF, WANT, BYE, REC, the records sent and merged, the hello rounds, a
node's activity and status) and `ShareGame.lua` (the one node bound to Comm, its pauses and rounds, the setting, the
state, the session rules) and `ShareTransfer.lua` (the import and export of spec 027). The files share their internals through `Share.private` (not an API); none of those names is ever reassigned,
the one reassigned counter (`dataVersion`) lives with its only reader in `ShareNode.lua`. The one-time popup is the
view's (`UI/ShareNotice.lua`).

## Exchange/Comm.lua and Exchange/CommReceive.lua

The transport of the catch exchange; it knows nothing about records. One module, `ns.Comm`, in two files sharing
`Comm.private` (not an API; the tests read the send paths there): `Comm.lua` sends (the queue, the pace, the budget,
the send results, the paths, the pause, the chat filter, the state for the debug report), `CommReceive.lua` takes
messages in (`OnReceive`, `OnActivity`, `SetPartFilter`, `OnFlood`; long messages put together from their parts
within the buffer limits, parts nobody asked for dropped, a flooding sender reported once).

- Prefix `OKF1` (the digit is the protocol version). `C_ChatInfo.SendAddonMessage` to `GUILD`, `PARTY`/`RAID`
  (home group) and `WHISPER`; `C_BattleNet.SendGameData` to Battle.net friends playing Forever. Addresses
  `w:<name>` and `b:<gameAccountID>`. A name is kept as the game gives it ("First Last" on Forever, a realm only when
  the game adds one): a character friend is `"w:" .. info.name`, the address the friend's own messages come from.
- Messages over 255 bytes go in parts `<type><sid>#<msg>.<part>.<total> <chunk>` (joined in any order, 64 KB per
  sender, dropped 15 s after the last part).
- One queue: broadcasts 2 s apart, whispers 0.5 s, 50 KB per hour (`Comm.BUDGET`; `CanSend` counts the queued
  bytes too; above it only `BYE`). `Comm.SetBudget(bytes)` sets the budget in force, from `Comm.BUDGET` to four times it
  (`Comm.GetBudget()`; nil: the ordinary one); only the session rules call it (below). The receiving limits
  (`Share.MESSAGE_LIMIT`, `PART_FLOOD_LIMIT`) come from `Comm.BUDGET` and never move.
- Every send result is read:
  - throttle: back-off 2-8 s, under the protocol's 15 s timeouts;
  - `AddOnMessageLockdown`: pause 60 s-15 min;
  - `TargetOffline`: `Comm.OnOffline`;
  - any other refusal of a whisper or Battle.net message also drops the rest to that player and reports them
    offline, so it counts once per player;
  - 5 refusals in a row leave a path out until logout; all paths out = "unavailable";
  - `Comm.Refused()`: nothing went out since the login and every path tried with more than a greeting is out,
    which the state shows as unavailable too.
- The result codes are read from `Enum.SendAddonMessageResult` (the 1.60.1 numbers only as a fallback).
- Pause rule (`Comm.GetPause()`, fires `SHARE_PAUSE`): combat, loading screen, instance,
  `Chat`/`Encounter`/`ChallengeMode`/`PvPMatch`/`Map` restrictions (read on the frame after
  `ADDON_RESTRICTION_STATE_CHANGED`, which fires before a restriction is active), chat lockdown
  (`InChatMessagingLockdown`; not `AreOutgoingAddonChatMessagesRestricted`, which is about chat messages by addons
  and true on a normal realm), the lockdown back-off. While paused nothing is sent or received.
- A `CHAT_MSG_SYSTEM` filter (`ChatFrameUtil.AddMessageEventFilter`) hides "No player named" for names whispered
  in the last 10 s. On Forever a whisper to an offline player returns 0, so that hidden line is the offline signal:
  it ends the session to that address and drops what is queued to it (the offline handlers), once per line.
- Names live only in the queue, the part buffers and that list.
- The channel path: `Comm.ChannelBroadcast` queues a `HELLO` with chat type `CHANNEL` only while
  Channel.lua is in its channel, at the broadcast pace; the channel's number is read when the message goes out. A
  `CHANNEL` message counts only from one of `Channel.NAMES` (the `name` argument, else `target`), as
  `via = "channel"`. Two refusals in a row (`InvalidChannel`, `GeneralError`, any result but a success, a
  throttle or a lockdown) call `Channel.OnRefused()` (the next channel), through `Comm.ChannelRefused()`. The
  server's `NOT_ALLOWED_IN_CHANNEL` notice calls `Comm.ChannelRefused(true)`, counted apart on the current join: two
  call `Channel.OnRefused("server")`, which stops the channel for the session (spec 016). The channel path never
  counts toward "every path left out", since it carries `HELLO` only.
- Parts: never from the channel, and only from an address the part filter takes (`Comm.SetPartFilter`: Share's
  session peer); at most 128 KB of parts over all senders (the buffer that got its last part longest ago goes first).
  More refused parts from one sender in 10 minutes than an honest client's whole hourly budget carries (402) call
  `Comm.OnFlood` once and drop that sender until logout; what a peer still sends after its session ended here
  never reaches that.

## Exchange/Channel.lua

The hidden public channel; it knows nothing about records. It was off in 1.2.0 (spec 010: the server refused addon
messages in a custom chat channel, V19) and ships again since spec 016 (`specs/016-public-channel-return`; V19 passes
since 2026-11-16). `Channel.AVAILABLE = false` is the kill switch: no join, and a channel of ours an earlier build
left joined is left once at `PLAYER_ENTERING_WORLD`, out of the chat windows and with no chat line. The tests run the
channel as it ships; the stub flag `channel_off` switches it off for the tests of that case.

- Names: `OneKeyFishingShare`, then `OneKeyFishingShare2`..`6`, walked in this order by every client. The switch
  `Channel.AVAILABLE` takes the channel out of a release if the server refuses it for good.
- Joined with `JoinTemporaryChannel(name)` 30-60 s after a login (at once after the setting or after slots free
  up), only with both settings on, the notice that names the channel closed, no pause, and two free chat channel
  slots of the 20. After a `/reload` a joined channel is taken as it is.
- The channel's number (spec 022, `specs/022-channel-order`): a join gets the lowest free chat channel number, and
  General's is free while the player is not in General, so the channel once took number 1 and General came back
  behind every channel (seen 2026-11-22). Two parts keep the game's channels on their numbers:
  - A join waits for General: while `C_ChatInfo.GetGeneralChannelLocalID()` gives nothing, `Update` joins nothing (the
    state stays `waiting`). After 120 s without General it joins anyway (a player may have left General). The wait
    counts from the first look that found no General when a join wanted it, and ends for good only when General is
    seen: from that first look on a timer looks every 5 s (`PollGeneral`, through a pause, a fight and the setting
    turned off), and every `Update`, `CHANNEL_UI_UPDATE` and join notice of another channel looks too, so the next
    wait is a whole one. Once General is seen after a look had missed it, the join waits 10 s more
    (`GENERAL_SETTLE`), so that the channels coming back with General take their numbers first. A `/reload` starts
    the wait anew. A game without the call joins as before. Every join goes through it: the login, a
    `/reload`, the setting, the end of a pause, slots given back, a kick's rejoin, a fallback name.
  - `FixOrder` trades the channel's number with one channel of the game through
    `C_ChatInfo.SwapChatChannelsByChannelIndex` (what a drag in Chat Settings > Channels calls) in two cases. Rule G:
    General's number is above the channel's. It is owed once after each join; `channelSession.generalOwed` carries
    it over a `/reload`, where a record without the field (a version before spec 022) counts as owed, so General
    left behind by an older version is put back once and General dragged behind the channel later stays. Rule N: a
    channel of the game (`GetChannelInfoFromIdentifier(...).zoneChannelID > 0`) that was not listed at the join
    (neither its name nor its number) turns up above the channel; it took the lowest free number, which without the
    addon was the channel's, so the swap gives the order the game would have had (but for a channel the player joined
    between the two, which keeps its number: the game's channel then stands before it). The names and numbers known
    at the join go over a `/reload` in `channelSession.known`, and whatever is listed in the 10 s after a `/reload`
    counts as there before it (the list may still be filling; also beside a join made at the `/reload`, and after a
    record without the channels). A new channel with a free number below it is left alone: it did not take the
    lowest free number, the game kept that one for it (a row dragged in an earlier session). Several are handled one swap at a
    time, the lowest first; one the game tells nothing about yet (only its number is kept) is looked at again, as is
    a list or a number the game hides (secret values), every 5 s. It
    runs after a join, on `CHANNEL_UI_UPDATE`, on the join notice (`YOU_CHANGED`) of another channel, on the 5 s
    timer while General is away, on each channel round and after a fight.
  - It never moves a channel that was listed at any look since the join (known names and numbers are only added
    to, until the next join: a look that misses a channel after a loading screen does not make it new), the player's own channels or another addon's, or a row the
    player dragged, and it does not write `ChatTypeInfo` (a colour stays with its number). It holds back in a fight
    and while the channel list holds secret values; a swap counts once the channel has the other number (looked at
    after 2 s, the gap between two swaps), one that changed nothing after 10 s is a failure and is tried again, two
    failures in a row or six swaps stop the repair for the session. A limit: rule G cannot tell General kept behind
    a free lower number on purpose from a broken order, so each new join of the channel there puts General back.
  - `/okf debug` shows the channel's chat number beside the index of its name ("name 1, chat number 7") and the line
    "channel number: General N, swaps, failed, repair on|stopped, waited for General".
- Hidden: taken out of every chat window that lists it (`RemoveChannel`, also on `UPDATE_CHAT_WINDOWS`), and five
  `ChatFrameUtil` filters drop every line whose channel is ours (secret values untouched). The password popup for
  our names is closed in the same frame.
- The player's channel limit: the game's limit text while in (not during its own join) makes it leave at once, print
  one line per session and wait until two slots are free (`CHANNEL_UI_UPDATE` or the next channel round).
- Locks: a refused join (`WRONG_PASSWORD`, the password request, `BANNED`, `WRONG_FACTION`, no confirmation by
  three checks 5 s apart) locks that name for the session and joins the next. A password or moderation set by a player
  not heard announcing (`Share.HeardInChannel`): the owner clears a password at once (it learns ownership from
  `OWNER_CHANGED` or the `CHANNEL_OWNER` answer to `DisplayChannelOwner`, asked only after a lock); otherwise, and
  for moderation, which has no undo call, it moves on after a random 10-20 s unless a heard player undoes it. Kicks
  rejoin after 60 s, the third counts as a ban; a ban or a mute moves on. `TRIAL_RESTRICTED`, `INVALID_NAME` or a
  failed join call: refused by the game (`refused = "game"`), no fallback. A join that returns nothing (the
  20-channel limit, seen 2026-11-17, also while the active count lags the player's own joins) waits for two free
  slots like a slot given up (no line), and tries the same name again; the third in a session counts as the game's
  refusal. Two `NOT_ALLOWED_IN_CHANNEL` on the current
  join: refused by the server (`refused = "server"`), the channel left and no fallback tried, since the server refuses
  every custom channel alike (spec 016 research R1). Either refusal lasts until the next real login (the session
  record keeps it over a `/reload`; a 1.2.0 record's `true` reads as `"game"`). `SET_MODERATOR` (the new owner's
  first name only) is not read. Each leave by the addon (`Leave`, a second name of ours once per join, the
  clean-up after a `/reload`) owes one `YOU_LEFT` of that name; one that comes within 5 s (15 s while a join of the
  same name waits) uses it up. Any other `YOU_LEFT` of the name joined (also before the join is confirmed) is a leave
  by hand: out until the next login. After a `/reload` a channel found locked (or any, while refused) that the client
  is still in is left, and one the player joined again by hand after a leave is left alone. Ticking the setting counts
  as reading the notice.
- `Channel.GetState()` (unavailable, off, notice, paused, left, noslot, locked, waiting, in) fires `CHANNEL_STATE`
  (state, index, joins) on each change; a new `joins` is a new join (Share's first channel round, Comm's refusal
  count), the same one after a pause is not. Both refusals show as `locked`. `Channel.Describe()` for `/okf debug`
  (with `refused false|game|server`).

## Exchange/Share.lua: the store

`Share.Store` keeps received records in `shared.records` under `<id>@<epoch>` with `seen`:

- only the record fields of `specs/002-local-catch-db/data-model.md`; a higher `seq` replaces;
- the own ID and versions the seed holds whole are refused; a newer version of a unit it holds in part is kept and
  passed on;
- those held whole and damaged ones are deleted, and above 20,000 places the oldest `seen` goes (never one of the
  own ID), at `ADDON_LOADED` and after a merge; an evicted version is not wanted back this session;
- `SHARED_DATA_CHANGED` carries the changed keys so CatchDB updates its one index of other players' cells in place,
  and the store, so a protocol node's cached summary (versioned per store) and CatchDB (only the game's store) know
  whose data changed.
- A record needs a proof (`CatchDB.CheckRecord`), and a newer version of a held unit must continue its chain
  (`CatchDB.CheckVersion`, walked by the merge `PROOF_CHUNK` (4) links a chunk; or at once with `verified`
  unset). A record of
  an ID in the seed's `blocked` is refused without blame, deleted at login, not wanted and not offered; the own
  blocked record still counts locally. Eviction goes by class (half the places saturated in the seed, stale over 60
  days, the rest, mostly rare places), then by `seen`. The copies of units the seed holds in part must continue the
  seed's proof: the job `seed check` ([core.md](core.md), "Background work") walks their chains after the login, 4
  links a chunk (`Store.SeedChainWork`, `Store.CheckSeedChains`).
- The checked mark (spec 044): `store.checked[unit]` names the stored version and the seed's version its chain was
  walked down to, so the next login leaves it out; a change of either makes the mark another text and the chain is
  walked again. Written only by the store: by the seed check, and by `Store.Accept` for a version whose chain was
  walked down to the seed's or to a stored version that had its mark. A mark of any other shape counts as none. It is
  saved, never sent, and goes with its record (`Changed`, `Store.CleanUp`), like `imported`. Without the field (the
  first login after the update) every record is walked once.
- `Store.Encode(record, encode)`: another player's record as it is sent, its text kept by record table for the session
  (`ENCODE_CACHE_RECORDS`, 50, then emptied), so several peers cost one encode.
- `CleanCell` rebuilds each kept cell from a fixed field list; since spec 020 it also copies the camp bonus parts
  `q` (per key a fresh `{ c, m, i }`, [catch-db.md](catch-db.md) "Camp bonus parts"). A 1.4.0 client reads only the
  fields it knows, so such a record passes its checks (the parts are inclusive: `seq <= casts` over `c + m` is
  untouched), and its `CleanCell` drops `q` and relays the totals under the same `seq`: the totals stay right, the
  split is lost on that path, nobody is ignored (FR-011). Nothing else of the exchange changes (no message, version
  or limit). A cell fished under a bonus lists its items twice: a place with a part costs about 1.4 times a place
  without, and 500 busy places with parts stay under the 32 KB a peer takes (V67, accepted on a measurement outside
  the game on 2026-11-20; research R16 of spec 020: should a record grow over the limit, the roll counts a place
  with a part as two).

- Spec 028: `CleanCell` also copies the Luremaster part `l` (per rank a fresh `{ c, i }`, [catch-db.md](catch-db.md)
  "The Luremaster part"). It is outside the totals, so a client before 028 drops it and relays a clean base. A record
  grows with it: measured outside the game on 2026-11-28, 500 busy places encode in about 23 KB without `l` and 30 KB
  with `l` at every place, under the 32 KB a peer takes (research P17 of spec 028; V18 checks it in game).
- Spec 032: `CleanCell` also copies a cell's `u` (the casts cut short among its misses) and `CleanPart` a camp
  part's `u` with its `m` ([catch-db.md](catch-db.md) "The casts cut short"). It is inclusive in `m`, so a client
  before 032 drops it, passes its checks and relays the totals under the same `seq`; a newer version relayed only by
  such clients reaches others without `u`, and a receiver keeps that copy, since the owner's copy of the same `seq` is
  not newer: the cut casts of that version count as misses there until the owner's next version (the same limit as
  `q` and `l`). The
  hourly limits and the record budget do not change: `u` adds a few bytes to a cell with cut casts and none to the
  others. An import string carries it the same way (`Store.Accept`, `CleanCell`).
- Spec 040: `CleanPart(part)` copies the pool part `p` with its misses and cut casts (`{ c, m, u, i }`, like a camp
  part; a client before 040 keeps `c` and `i` only, and its copy still passes, the part being inclusive). The record
  gains the pool knowledge `k = { n = { { l, t, i, v } }, s = { { m, x, y, i, v } } }` ([pools.md](pools.md),
  [catch-db.md](catch-db.md) "The pool knowledge"): `CleanRecord` and `Store.ForSending` keep it through
  `Share.CleanKnowledge(k)`, fresh tables of the fixed fields cut to what this version keeps: the object IDs not in
  `GameData.Pools.ORDER` dropped and at most 8 kept, an entry left with none dropped, a name of an unknown locale or
  breaking `Pools.IsRecordName` dropped, visits at most 10,000, at most 32 names and 200 points (nil for none).
  `CatchDB.CheckRecord` checks only its shape before (a broken shape refuses the record), so a later version's wider
  `k` never costs its record. A client before 040 drops `k` and relays the record; 32 names and 200 points add under
  4 KB before compression, and the own record goes without `k` when only `k` takes it over `MAX_RECORD_BYTES`
  (`OwnSendable`). With sharing off nothing is sent; the imported records' `k` still counts (`CatchDB/Pools.lua`).
- Spec 041: the record gains the problem report `r = { v, a, u, e }` ([catch-db.md](catch-db.md) "The problem
  report"): `CleanRecord` and `Store.ForSending` keep it through `Share.CleanReport(r)`, fresh tables of what fits the
  rules (data-model.md of the spec), every text cleaned again by `ns.ReportText` and each stack line kept only when it
  is its own `ns.ReportStackLine` (a peer may send raw ones); nil when neither items nor entries are left. No check
  reads `r` (`CheckRecord` stays as it was), so a broken report never costs its record. `OwnSendable(record, encode,
  withReport)`: without `withReport` `r` is left out at once; over `MAX_RECORD_BYTES` the record goes without `r`
  first, then without `k`. `Node:OwnData` asks with it (the node sends only with sharing on); the export asks with
  `Share.IsEnabled()`, so with sharing off every own unit (the live record and those a roll kept) goes into the string
  without `r`. A client before 041 drops `r` when it relays a record (it copies a fixed field list).

## Exchange/ShareNode.lua and ShareProtocol.lua: the protocol

- `Share.NewNode(store, env)` is a protocol node with its clock, scheduler and transport injected. The tests run
  several over a fake network; the game makes one bound to Comm on `PLAYER_LOGIN`, once the one-time popup was
  closed (`OneKeyFishingDB.shareNotice`).
- Message names are logical: on the wire each message starts with its first letter, the session messages with the
  session ID right after it (`S<sid> ...`); format in `specs/003-guild-group-sync/contracts/sync-protocol.md`.
- `HELLO` (on the wire `H <node tag> <epoch> <count> <hash>`) goes to guild and group and to up to 20 friends per
  round (known peers first, the rest from a cursor): 60-120 s after login, then every 10-15 min, and 5-30 s after
  the group grew. One extra HELLO waits at a time.
- The hearer of a differing hash starts a session after 2-20 s:
  - `SUM`: 32 bucket hashes by the ID's first base32 character, polynomial hash mod 4294967291 in plain
    arithmetic;
  - `DIFF`, `WANT`;
  - `REC`: `C_EncodingUtil` CBOR + Deflate + Base64;
  - `BYE`.
- One session at a time: others get `BYE busy`, and so does a peer whose last `SUM` was answered with a `DIFF`
  less than 8 min ago.
- 8 KB and 25 records per direction (own record first, only records a peer would accept, each checked again
  before it goes); 15 s timeout and 5 min in all; cooldowns 2 min / 10 min (group) / 30 min.
- Crossing `SUM`s: the smaller node tag leads, also when the two know each other by different addresses (a `SUM`
  is matched to the session by the tag).
- One client on two paths (a guildmate or group member who is also a Battle.net friend) is one peer: a `HELLO`
  whose tag was heard from an address of the other kind in the last 30 min only notes the tag there. The client
  keeps that path's cooldown: a Battle.net friend who joins the group stays on the 30 min cooldown (seen in game
  2026-11-12). `Node:ClientKey(address)` (`ShareNode.lua`: the peer's tag, else the address) is the one definition
  of the same client; `SameClient` compares it.
- `Node:Activity` (`/okf share`, the status line, the debug report) counts clients, not addresses (spec 015): the
  addresses of one `ClientKey` count once in "heard", under the path of the one whose `HELLO` was taken last (the
  path that greeted first with the current tag), and once in "exchanged". A partner who relogs gets a new tag; the
  first `HELLO` with it, by whichever path, moves the client's address of the other kind (`w:` / `b:`, not a channel
  peer) that still carries the old tag to the new one and drops the old tag from `byTag` (`DropOldTag`), so the partner counts once at once (before
  spec 015 it counted twice for an hour).
  Channel peers count per address, in "heard" under the channel.
- Received records are decoded, checked and stored one after another by the job `merge`;
  whether a chain must be walked is asked in the chunk that would store (`Node:NeedsWalk`), since another job may have
  changed the store after the check. The node never names
  `ns.Work`: its environment carries `work(name, step)` (the game's is `ns.Work.Run`, a test gives its own runner).
- A sender of broken, unwanted or too much data is ignored until logout (not for an item this client does not
  know; the hourly limits are twice what an honest client can send to one peer, derived from `Comm.BUDGET` and the
  session limits).
- A session that moved nothing is not repeated with that peer until one of the two hashes changes.
- The records of the own ID (the live one and those a roll kept) are offered only when a peer would take them
  (`node:OwnData`: checked and encoded once per version; never while the proof is not ready or the ID is blocked).
  The summary asks `Node:CanSend(unit, record)`, which encodes only when the size is in question: a unit whose last
  encode was below three quarters of `MAX_RECORD_BYTES` is offered on the check alone, since a record grows by bytes a
  minute (spec 044). Should its encode for a `WANT` fail after all, the summary is made again without it.
- The public channel (research R5 of `specs/004-public-channel-sync/`):
  - the game node sends a channel `HELLO` 30-90 s after joining, then every 30-50 min, and 5-30 s after a move to
    a fallback; from the channel only whole `HELLO`s are handled, sessions go by whisper;
  - a stranger's channel `HELLO` starts a session with the chance `min(1, 2 / H)`, `H` being the channel
    `HELLO`s heard in the last 40 min (about the number of clients), and not while a guild, group or friend peer
    heard in the last 15 min is about to get one (its start armed, its busy retry due, or waiting for a session or a
    start to end);
  - near peers (guild, group, friends) keep the timing above: one that answered `BYE busy` is tried once more 120-180 s
    later, and one skipped because a session ran (or a start was under 2 min ago) is considered again when that is over;
  - at most 300 peers known only from the channel; a channel peer has the 30 min cooldown, and a guild, group or
    friend `HELLO` from it upgrades its path;
  - the full refresh of every record's `seen` (a `HELLO` with the same hash) runs at most every 10 min.
- `tests/exchange/channel/sim_test.lua` runs many nodes through one fake channel (`OKF_SIM_NODES`); measured numbers in
  research R5 of `specs/004-public-channel-sync/`.

## Exchange/ShareGame.lua: setting and state

`Share.SetEnabled` (the setting), `Share.GetStatus()` / `StatusLine()` / `PrintStatus()` / `Describe()` (states
off, notice, unavailable, paused, alone, active; the status line has its own text for one player, spec 012); `Share.ChannelLine()` is the channel's line for `/okf share`
and the settings page, and `GetStatus` carries the channel fields (`channel`, `channelIndex`, `channelPeers`,
`population`, `blocked`, `ownBlocked`). `Describe()` has the seed check's line (spec 044: the records and links walked at
this login, the ms a link, the records left out by their mark). The one-time notice names the channel: closing the popup sets
`shareNotice` and, while the release has the channel, `shareNoticeChannel`; a player who closed an earlier notice
that did not name the channel sees it once more. The popup itself is the view's (`UI/ShareNotice.lua`): Share says
whether one is owed (`Share.NoticeOwed()`), what closing it means (`Share.NoticeRead()`: the exchange starts) and
hides it by `Share.NOTICE_POPUP` when a setting on the page counts as reading it (`Share.CloseNotice()`).

### Session rules and status lines (spec 027, extension points)

- Each node has `rules` (`P.DefaultRules()`: `gap` 120 s = `SESSION_GAP`, `strangerChance` nil = the formula
  `min(1, CHANNEL_TARGET / H)`, `offerOthers` true, `budget` = `Comm.BUDGET`). `ShareNode.lua` reads `self.rules.gap` where it read `SESSION_GAP`;
  `ShareProtocol.lua` reads the chance for a stranger's channel `HELLO`.
- With `offerOthers == false` (spec 045) a `DIFF` names the units of the own ID only and a `WANT` is answered with them
  only; the hashes stay over all units. A peer asks for what it sees in the list, so nobody asks for a record that is not
  given. An own record goes only while half of the budget stays free after it: `Node:HasRoom(bytes)`, asked by
  `SendRecords` and, for a record held back, by `Idle`, so a peer that lacks only that record gets no session until there
  is room or either side's data changed.
- `Share.SetSessionRules(changes)` sets the game node's rules (`gap` at least `P.MIN_SESSION_GAP`, 15 s;
  `strangerChance` 0..1, `false` for the formula; `offerOthers`; `budget`, handed to `Comm.SetBudget`, which holds its
  bounds), `ResetSessionRules()` and `SessionRules()` (a copy). The pause per peer, the session size, the pace and the
  flood limits are not rules. `Share.Describe()` lists the
  rules in force.
- `Share.AddStatusLine(fn)`: each `fn()` (through `ns.Safe`) adds a line after the addon's own in `/okf share`.
- Nothing in the addon calls these; they are for code loaded after it (contracts/extension-points.md of spec 027), which is
  collection mode ([collect.md](collect.md), spec 045), in no released package.

## Exchange/ShareTransfer.lua: import and export

Spec `specs/027-import-export/` (format in `contracts/export-string.md`, research R1-R6).

- The string: `OKF:1:<count>:<check>:<token>,...:END`; a token is one record as the exchange sends it
  (`Share.Encode(Store.ForSending(record))`), `<check>` = `ns.Base32(Share.Hash(tokens joined by ","), 7)`. Whitespace
  and text around the markers are ignored.
- `Share.Export(store)`: `CatchDB.FlushSeq()`, then the own units (proof ready, cells of a game version,
  `CheckRecord`, at most 32 KB; their problem report `r` only with sharing on, spec 041), then others' by `seen`, newest first, each checked again (with sharing off only the
  imported ones), until `EXPORT_LIMIT` (256 KB; V78 accepted 2026-11-26, strings up to 149 KB seen in the edit box). The job `export`, one record a chunk.
- `Share.Import(text, store)`, the job `import`: the parse (`empty`, `cut`, `format`), the checksum in slices of 16 KB per step
  (`damaged`); then one record per step: `Decode`, the own ID (`own`), `IsBlocked` and `CheckRecord`, a newer version's
  chain walk by `CheckVersion` in `PROOF_CHUNK`s, then `Store.Accept(..., true)` and `Store.Evict`.
  The tally: `new`, `known` (`same`, `older`, held whole by the seed), `own`, `refused`. A second call while one runs
  answers `busy`. No message: the store's change fires `SHARED_DATA_CHANGED` as for a merge.
- The marks `shared.imported[unit] = true` are set before `Store.Accept` (the index update inside it sees them) and
  taken back when the record did not stay; a record already held is marked and gets a `Changed` of its own.
  `Share.IsImported(unit)` reads them; `Store.CleanUp` drops the marks of units no longer stored. Import works
  whatever `settings.shareDB` says.
- `Share.TransferState()` (a copy: `state`, `export`, `result`, `progress`) is polled by `UI/TransferPage.lua`;
  `Share.TransferLine()` is the debug report's line.


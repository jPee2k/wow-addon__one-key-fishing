# Architecture: fishing mode

The fishing key, entering and leaving the mode, gear, camera, lures and containers, and the skill. Principle III
of the constitution says what must be restored when.

## Fishing/Action.lua

The single fishing key.

- Keys bound to `ONEKEYFISHING_ACTION` (Bindings.xml) are overridden only while the mode is on.
- When the player is not channeling, the key clicks `OneKeyFishingButton` (SecureActionButtonTemplate). Its
  `PreClick` resolves the action by priority (`Action.Resolve`: `hat | lure | open | cast`): the worn lure hat's lure
  (spec 037), a lure from the bags, a fished container, then cast Fishing. The hat is used from its slot (`type`
  `"item"`, `item` `"1"`, `target-slot` 16), never by `item:<ID>`, which the game resolves to a bag copy first
  (`VERIFY(V101)`; the hat's targeting of the pole is accepted without a check, V102). `PreClick` writes an attribute
  only when its value changes (spec 044).
- While channeling Fishing, the key is bound to `INTERACTTARGET` (soft-target interact hooks the bobber).
- The overrides are owned by a `SecureHandlerStateTemplate` frame whose `[combat]` state driver clears them inside
  combat. The driver passes the state as a number, so the handler compares `tonumber(newstate) == 1` (spec 009,
  research R1; V45). The hook (`INTERACTTARGET`) goes too, so a bobber still out cannot be hooked in a fight.
  `Action.IsPaused()` is true from `PLAYER_REGEN_DISABLED` to `PLAYER_REGEN_ENABLED` while the key is enabled, and
  the start fires `ACTION_STATE("paused")` for the indicator.
- `Action.Enable` picks up a Fishing channel that is already running (`UnitChannelInfo`), because no
  `CHANNEL_START` comes for a cast begun before a `/reload` or before the mode was switched on.
- The keys are re-read on `UPDATE_BINDINGS` and after combat; our own overrides fire that event too, so it rebinds
  only when the keys changed.
- **The toggle key in a fight** (spec 033, [research](../research/fishing-mode-combat-research.md)): while fishing mode is on,
  and after it while its weapons are still owed (an exit with the line out waits for the cast's end, a death for the
  revival; review round 1), the keys of `ONEKEYFISHING_TOGGLE` (`Action.ToggleKeys()`, one or two) are overridden to
  click `OneKeyFishingWeaponsButton` (`SecureActionButtonTemplate`, `type = "macro"`, clicks `AnyDown` with `useOnKeyDown`:
  one action and one `PostClick` per press). Their owner is `OneKeyFishingToggleOwner`, a plain frame with no state
  driver, so the `[combat]` handler above leaves them alone and they work in the fight (an override set before a
  fight stays through it, spike W1). `PostClick` runs `Mode.Toggle()`: out of combat the key leaves the mode as its
  own binding does; in a fight `Mode.Exit` sets the pending exit.
- The button's macro text (`Action.RefreshWeapons()`, out of combat only; at `Action.Enable`,
  `PLAYER_EQUIPMENT_CHANGED`, `PLAYER_REGEN_DISABLED` before the lockdown and `PLAYER_REGEN_ENABLED`; it also binds or
  frees the toggle keys) comes from `Gear.WeaponsToReturn()` (only a slot that still holds the addon's item, or whose
  swap is still on its way; a weapon the player put on by hand is theirs; an item no longer owned is left out): `/stopcasting [combat,channeling:<the client's name of the Fishing spell>]`, `/equipslot
  [combat] 16 item:<ID>`, `/equipslot [combat] 17 item:<ID>`; the off hand only with a main hand, the `/stopcasting`
  line only with an equip line, nothing (`macrotext` nil) without a main hand to bring back. Out of combat the
  `[combat]` lines do nothing; in a fight one press ends a Fishing channel (never another cast) and equips both
  hands in the same frame (spike S2, S3). The game runs these commands itself; the addon cannot end a cast
  (`SpellStopCasting` from addon code is blocked). `Action.DescribeWeapons()` gives `/okf debug` the keys and what a
  press brings back. Open: V89 (two identical one-handers), V91 (the name for other ranks and languages).
  Accepted limits (review round 2): the press names the weapons by item ID, so with two copies of one ID in the bags
  (random-suffix items) it may take the other copy, which the restore then leaves to the player; and the macro text
  is fixed at the fight's start, so a weapon the player puts on by hand during the fight is replaced by the press.
  The restore after the fight brings everything else back either way.

## Fishing/Mode.lua

Enter and exit fishing mode.

- Every changed CVar, the gear swap and the camera zoom are stored in the character DB *before* changing anything.
  As a result, exit, logout, `/reload` (which also fires `PLAYER_LOGOUT`) and crashes restore the CVars
  (`PLAYER_LOGIN` restores any left over) and the gear. WoW writes saved variables only at a logout, a
  `/reload` or the exit, never at a crash (general WoW behaviour, not checked on Forever: `docs/forever-api.md`), and the logout restores the CVars before that write: a crash leaves no
  record on disk, so the login restore covers what an earlier session left (spec 015 review 4).
- The saved zoom (Camera.lua) survives a `/reload` but is dropped on a real login (`isInitialLogin`), so after a
  logout, crash or disconnect in fishing mode the previous zoom is not restored.
- `PLAYER_LOGOUT` with the mode on restores the CVars, sets `resumeMode`, and keeps the live rows the player owns
  (below; the "Sound effects" rows, which their switch takes back; the others are set again by the resume) in
  `charDB.resumeOwned`; `PLAYER_ENTERING_WORLD` takes and clears both and resumes only
  when `isReloadingUi` is true too, starting with those rows as the player's (a real login or a resume that does not
  happen drops them), after a 1 second delay, because bindings and the spellbook are not ready then.
  If it cannot resume (combat), the camera comes back at once and the gear after combat.
- Leaving in combat only sets a pending exit and says "Leaving fishing mode after combat." once; nothing is equipped
  in the lockdown, and the whole exit (gear, camera, CVars) runs on `PLAYER_REGEN_ENABLED`.
- An attack with "Leave fishing mode when attacked" on (`PLAYER_REGEN_DISABLED`, before the lockdown) swaps the
  weapons back, sets the pending exit and prints the same line once; the key hint waits 5 s before repeating it. When
  a Fishing channel keeps the weapons in the bags (`Action.IsChanneling()` and `Gear.WeaponsDeferred()`) and a toggle
  key is bound, the line is "Press %s to take your weapons back." with `GetBindingText` of the first toggle key
  (spec 033); with the setting off, no line.
- A death (`PLAYER_DEAD`) ends fishing mode whatever "Leave fishing mode when attacked" says (spec 033): in a fight
  the death comes first, still in the lockdown, so `Mode.Exit` sets the pending exit and the `PLAYER_REGEN_ENABLED` of
  the same frame leaves; out of a fight it leaves at once. The CVars and the camera come back then, the gear at the
  revival (Gear). `Enter` refuses while `ns.IsPlayerDead()` (dead or a ghost; not a hunter's Feign Death) ("Cannot enter fishing mode while dead."), the
  resume after a `/reload` too.
- While the mode is on, the plain binding body of the action key only runs when combat dropped the overrides, so
  `OneKeyFishing_ActionKeyIdle` says why the key does nothing.
- The CVars are rows of `CVARS` (`name`, `value` or `value(old)`, `setting`, `live`, `combat`); `Mode.CVAR_NAMES`
  lists them for the debug report. `SyncCVars()` brings every row to what it wants now (the mode on, its setting
  on, not lifted by a fight): a wanted row not yet saved is recorded in `charDB.savedCVars` (`name -> old value`)
  and then set (recorded also when it already holds the value, so a later hand change is seen); a saved row no
  longer wanted is restored. The login line "Restored game settings..." shows only when a value came back. Enter
  (after `active`)
  syncs every row, `PLAYER_REGEN_DISABLED` / `ENABLED` only the `combat = "lift"` rows, `SETTINGS_CHANGED` only the
  `live` rows of that setting, so the other rows keep their "next time" behaviour; exit, logout and `PLAYER_LOGIN`
  restore every saved row. `Mode.InFight()` tells the fight (from `PLAYER_REGEN_DISABLED` to `ENABLED`, at load from
  the lockdown, for a `/reload` in a fight); Fishing/Sound.lua reads it.
- A restore puts the old value back only while the CVar still holds the row's applied value (numbers compared as
  numbers); a value the player changed while fishing stays and only its record is dropped (constitution Principle
  III, spec 013). Such a row is not set again in the same session (a fight's end does not silence the music the
  player turned up), also across a `/reload` that resumes the mode (spec 015), until its setting is switched on
  again or the next entry. A lifted row the player changes during
  the fight is marked the same way: its value right after the lift is kept and compared at the fight's end. A saved name without a row (an older
  build's) is set back as it was.
- The rows of the "Sound effects" page (spec 013): `Sound_EnableSoundWhenGameIsInBG` (`backgroundSound`, live, kept
  in a fight) and the splash focus (`splashFocus`, live, `combat = "lift"`): `Sound_MusicVolume`,
  `Sound_AmbienceVolume`, `Sound_DialogVolume` to 0, `Sound_EnableSFX` to 1, `Sound_SFXVolume` to `max(old, 0.9)`.
  A fight restores the focus rows at its start (before the lockdown) and sets them again at its end while the mode
  stays on. The other rows keep their "next time you enter fishing mode" behaviour.

## Fishing/Sound.lua

The fishing sounds of the "Sound effects" page (spec 013), `ns.Sound`, loaded after `Catch/Catch.lua`.

- Plays the author's files from `Media/Sounds/` through `PlaySoundFile(path, "Master")` in `pcall`, one handle per
  event, the event's previous sound stopped first: `bell` on `FISHING_CAST_START` (once per cast), `hook` on the
  result of the hook press (`FISH_CAUGHT` or `FISH_ESCAPED` of the cast, Catch.lua, once per cast), `rare` 0.4 s
  after the hook sound when an item of the loot has `quality >= Enum.ItemQuality.Uncommon` or when
  `ITEM_FIRST_CAUGHT` names a trophy (`GameData.ItemKinds`, spec 023; it comes after Sound's own `FISH_CAUGHT`) or a
  `CONTEST_NOTICE` asks for `"rare"` with the cast's ID (a rare contest fish, spec 025), at most once per cast. The fishing key runs the game's
  interact action while the line is out, so no addon code sees the press; its result is what the addon hears.
- Only while `settings.fishingSounds` is on, fishing mode is on and no fight is running (`Mode.InFight()`);
  `MODE_CHANGED(false)`, `Sound.SetEnabled(false)` and `PLAYER_REGEN_DISABLED` stop every sound (a delayed rare sound
  checks a token).
- The volume (`settings.soundVolume`, 0-100 in steps of 10, `Sound.Volume()` clamps a saved value) picks the file:
  100 % the master `Media/Sounds/<name>.ogg`, a step its copy in `Media/Sounds/Volume<step>/` (rendered by
  `npm run sounds`: `PlaySoundFile` has no volume argument), 0 % nothing (`Sound.Path`).
- `Sound.SetEnabled` is the only writer of `settings.fishingSounds` (fires `SETTINGS_CHANGED`); `Sound.Preview()`
  plays the hook sound at the current volume for the settings slider, also outside fishing mode, not in a fight.
- The game audio settings of the same page are rows of Mode.lua (above), not of this module.
- The warning sound (spec 034): `Sound.PlayWarning()` plays the game's sound kit `GameData.SoundKits.warning` (8959,
  `SOUNDKIT.RAID_WARNING`) through `PlaySound`, on the game's sound effects channel and volume (not the addon's
  volume), when `settings.warningSound` is on and no fight is running (`Mode.InFight()`), in fishing mode or not, at
  most once a second. `UI/Toast.lua` calls it with a red notice of an event (the skill cap, a camp bonus, Luremaster).
  `Sound.SetWarningEnabled` is the only writer of `settings.warningSound` (fires `SETTINGS_CHANGED("warningSound")`).

## Fishing/Gear.lua

- Equips the chosen pole (or the best pole by fishing bonus) plus user-picked extra items. The best pole passes
  over a pole whose `GameData.FishingPoles[id].skill` is above the Fishing skill (an unknown skill, or a pole not
  listed, holds nothing back; the pole already in the main hand is usable, so it is never passed over); a pole
  chosen by hand is kept.
- It records only the slots it changed (`charDB.gearSwap`). On exit a slot is restored only if it still holds
  what the addon put there.
- The fishing bonus (`ns.GetFishingBonus`, spec 037 research R1) is the item stat `ITEM_MOD_FISHING_SHORT` of
  `C_Item.GetItemStats("item:<ID>")` (`VERIFY(V99)`), else the tooltip line that matches the client's own
  `TOOLTIP_ITEM_STAT_SKILL_FISHING_INCREASE` as a whole-line pattern (`%1$d` becomes the captured number,
  `VERIFY(V100)`), else `GameData.FishingPoles[id].bonus`, else 0. A "Use:" line never counts (the Wide-Brimmed
  Fishing Hat's "increasing Fishing by 25"), and no line is searched for the Fishing word, which in Korean and Chinese
  was one glyph. Kept per item once the item's data is cached and a stat table or tooltip lines were read.
- **The gear page's lists** (spec 037): `Gear.Has(itemID)` (in the bags or worn); `Gear.Candidates()` the poles, lure
  hats (`GameData.LureHats`) and items with a bonus that fit a gear slot, worn or in the bags, one entry per item,
  without the listed items and the chosen pole (poles first, then by slot, then by bonus); `Gear.AddAll()` adds every
  candidate but the poles and fires `GEAR_LIST_CHANGED` once; `Gear.Conflicts()` gives, for a listed item that finds
  no free slot, the item planned in the last slot it fits (the page greys it). `BuildPlan` returns the plan, the
  missing items (a list, named by link in fishing mode's "Not in your bags: %s") and these blocked items.
- Alt+Click (`Gear.ToggleItem`, from `UI/ItemHooks.lua`) removes a listed item or the chosen pole wherever it is
  clicked, and adds only an item the player has: the game routes an Alt+Click on a chat link, or on another
  character's item in a bag addon, the same way ("Not in your bags."). The UI asks it only for a left click while
  `settings.gearAltClick` is on (spec 039); the gear page's own buttons call `AddItem`, `RemoveItem`, `AddAll` and
  `ClearPole` whatever the switch.
- Weapons return before the combat lockdown (`PLAYER_REGEN_DISABLED`), or in the fight on the toggle key's press
  (Action, the weapons button); a restore asked for in the lockdown waits for `PLAYER_REGEN_ENABLED` (Gear's
  `restoreAfterCombat`: only a restore the lockdown refused, done there when fishing mode is off; Mode's exit does it
  otherwise). An attack during a cast defers the swap past the fight's start (`Gear.WeaponsDeferred()`); the toggle
  key's press then brings the weapons, and the restore at the fight's end drops the records of the slots the press
  changed (they no longer hold the addon's item), so nothing is equipped twice.
- **Dead or a ghost** (spec 033): the game refuses an equip then (`UI_ERROR_MESSAGE` 174, no answer), so
  `RestoreSlots` checks `ns.IsPlayerDead()` first (`UnitIsDeadOrGhost`, but not a hunter's Feign Death, which no
  revival event ends) and asks nothing: the records and any queued action stay,
  and `restoreAfterRevival` (memory only) is set. `PLAYER_UNGHOST`, or `PLAYER_ALIVE` with the character alive (the
  release fires it as a ghost), runs the full restore while fishing mode is off; in a fight it waits for the fight's
  end. A login or `/reload` while dead reaches `RestoreSlots` again and waits the same way. Open: V90 (the spirit
  healer, another player's resurrection). The order in `RestoreSlots`: dead or a ghost, the lockdown, the wait for
  answers, a cast.
- `Gear.WeaponsToReturn()` (the main hand's previous item from the record, the off hand's only with it),
  `Gear.WeaponsDeferred()` (a weapon slot waits for the cast's end) and `Gear.DescribeWait()` (`revival`, `the fight's
  end`, `the cast's end`, for `/okf debug`) serve Action, Mode and the report.
- `C_Item.EquipItemByName` fails silently while casting or channeling ([forever-api.md](../forever-api.md)).
- **The wait for the game's answer** (spec 030, [research](../../specs/030-gear-in-flight/research.md)): the server
  answers a swap 150 to 250 ms after the call, and the slot shows the old item until then. Every slot Gear asks to
  change (`Ask`: `EquipItemByName`; `UnequipToBags`; the off hand a two-handed pole empties) waits in memory until its
  `PLAYER_EQUIPMENT_CHANGED`, or `SWAP_WAIT` (5 s) when the game refused the swap and sends no event. While a slot they
  judge waits (any slot for `Gear.Equip` and `Gear.Restore`, a weapon slot for `Gear.RestoreWeapons`, so a refused hat
  does not keep the weapons in the bags at a fight's start), they neither judge nor change a slot: they queue themselves
  (one action, the last one asked for; a weapons-only restore keeps a queued full restore full) and run on the frame
  after the last answer (the main hand's and the off hand's answers come in one frame), an equip only while fishing mode
  is on and not leaving, a restore only while it is off or leaving. A queued equip found in the combat lockdown stays
  queued and runs after the fight (Gear's `PLAYER_REGEN_ENABLED`), one found while casting after the cast (the cast
  ends' handler; `Gear.Equip` called during a cast, an entry while a mount is summoned, queues itself the same way); leaving cancels a queued equip, also with no record left. A fight that starts while the mode is off
  and a queued full restore waits only for other slots brings the weapons back at once (Gear's `PLAYER_REGEN_DISABLED`).
  A queued equip asks `Gear.HasRoomForPole()` again (the bags may
  have filled meanwhile) and, without room, prints the line and equips nothing, the mode staying on. In `RestoreSlots`
  the death is checked first (spec 033), then the combat lockdown, then the wait, then the cast. Nothing of it is saved: after a `/reload` the
  records are, and the login restore runs after the answer. Before, an exit 0.1 s after entering dropped the records and
  left the pole in hand for good.
- `Gear.HasRoomForPole()`: false (and the off-hand item's link) when the gear setting is on, the pole to equip is
  two-handed and not in the main hand, the off hand holds an item and no regular bag (`bagType == 0`) has a free
  slot. `Mode.Enter` asks it before anything is enabled and stays off with a chat line: the game refuses the whole
  swap then ("Inventory is full."), and one free slot is enough.
- `Gear.DebugState()` gives `/okf debug` the waiting slots and the queued action ("swap in flight").

## Fishing/Camera.lua

- Zooms to `settings.cameraDistance` on entering fishing mode and back on exit.
- The previous zoom is kept in `charDB.savedCameraZoom`, so it survives a `/reload`; `Camera.Forget` drops it on
  a real login (Mode.lua).
- A zoom is animated, so for 1.5 s after one the target, not `GetCameraZoom()`, is the starting point.

## Fishing/Bags.lua

Lures and fished containers.

- `FindLure` takes the best lure in the bags (`GameData.Lures` by `order`, best first) that is usable, not on its
  own cooldown (`C_Container.GetItemCooldown`, the global cooldown does not count) and not above the Fishing skill.
  It fires `LURE_READY` for lures passed over because of a cooldown, when the soonest one is ready: one timer, which a
  shorter wait replaces (the worn hat's cooldown is asked first and must not hide a bag lure's).
- The skill rule: a lure whose `skill` is above `Skill.Get()` (the base rank, without bonuses: `VERIFY(V44)`) is
  never offered. Once the skill reaches it, the next `FindLure` offers it, in the same session. While the skill is
  unknown, nothing is held back. The values come from the original game and match the items'
  tooltips in game (V43, `specs/008-architecture-alignment/verification.md`). A lure not in `GameData.Lures` is never offered.
- An attempt counts as failed only when, 8 s later, the pole has no lure and the lure is not on cooldown; a failed
  lure is skipped until fishing mode is entered again. `skippedLures` keeps the skill of the refusal (0 when not
  known): a skill event clears a lure whose requirement that skill did not meet and the skill meets now (offered
  while the skill was unknown; spec 012). A lure refused with its requirement met stays skipped: it was refused for
  another reason, and a retry on every skill point would only repeat the failure.
- **The worn lure hat** (spec 037 research R4-R6): `Bags.FindWornLureHat()` gives the head slot and the item when
  the item worn there is a lure hat (`GameData.LureHats`: the Wide-Brimmed Fishing Hat, +25 for 10 minutes, a
  10-minute cooldown), not skipped and off cooldown; Action uses it before the bag lures (it costs nothing). Only a
  worn hat is used: its use needs it worn, and the key never equips one. Its cooldown is read from the head slot
  (`GetInventoryItemCooldown`), which also shows the 30 s cooldown of putting an item on (the item ID does not, seen
  2026-12-04); while that one runs (`EQUIP_COOLDOWN`: the gear swap of fishing mode starts it) `FindWornLureHat`
  returns `nil, nil, true` and `Action.Resolve` spends no bag lure (FR-015a). A hat on cooldown tells the indicator
  when it is ready (`LURE_READY`); a use that leaves no lure and no cooldown after 8 s skips it like a bag lure (the same
  record, the same line), until fishing mode is turned on again. It has no skill rule (`SkillAllows` is true for an
  item not in `GameData.Lures`). Every reader asks `ns.IsLureHat(itemID)` (Gear.lua): `LureHats.lua` came with an
  update, and until a game restart loads it no item is a hat and nothing breaks.
- "Secret" Bait (268880, spec 037) is a lure of `GameData.Lures`: +25, no skill, after the Shiny Bauble.
- `Bags.FreeSlots()`: the free slots of the regular bags (the container rule; the Extravaganza's checklist, spec 025).
- `Bags.DescribeLures` feeds the debug report, with the worn hat's line (`worn lure hat <id>: ready`, `cooldown N s`
  or `skipped`).
- A container's loot window is matched to the open attempt by the item GUID (`GetLootSourceInfo`); nothing is
  opened over an open loot window; a container whose loot did not fit waits for free bag space, a locked one is
  skipped for the session.
- A press right after a container was caught, while its loot window is still open or before the container lands in
  the bags (about 0.8 s, seen in game 2026-11-29), casts: the container is opened at the next stop of the channel,
  with the same number of presses. Kept on purpose (the author's choice, 2026-11-29): a press that waited for the
  container would do nothing.
- Everything looted from fishing goes into `fishedItems`, by the ID of its loot link (also an item the client does
  not know yet), so new Forever containers are opened without a list update. Bags reads the loot on its own
  `LOOT_READY`, where it also tracks the open loot window, not from `FISH_CAUGHT`, which comes only for the first
  loot of a counted cast.
- `FindContainer` runs at every press: it walks the bags with `ns.ForEachBagItemByID`, which asks the game for an item's
  info only when its ID is a fished container's (spec 044).
- The bag iterators `ns.ForEachBagItem` and `ns.ForEachBagItemByID` are in Data.lua ([core.md](core.md)).

## Game data

The game data fishing mode reads is the model `ns.GameData` ([game-data.md](game-data.md)): the Fishing spells and
the rank steps with the NPC names (`Skill.lua`), the lures and fished containers (`Bags.lua`), the poles, the pole's
item class and the equipment slots (`Gear.lua`, `Action.lua`), the bobber (`Core/Data.lua`).

## Fishing/Skill.lua

- The Fishing skill (`Skill.Get`), rank names (`Skill.GetRankName`: the rank spell's subtext in the client's
  language, else `L`), and the next-rank advice `Skill.GetNextRank()` (state `later` / `now` / `level` / `cap`,
  the where sentence, the pin target, where each name came from). It stores the session's starting rank.
- Every game name is read by ID in the client's language (`C_Map.GetAreaInfo`, `C_Item.GetItemNameByID`,
  `C_QuestLog.GetTitleForQuestID`; the book and quest are requested at login), NPC names from a creature tooltip
  (kept once the client gave it), then `ns.GameData.NpcNames`, then English.
- Notices: "can learn" once per session per rank (chat and toast, waits for the character level), the cap with a
  loud toast the first time per session (red, with the warning sound when that is on; no raid warning since spec
  034) and a chat line on later fishing mode entries; the chat line carries a `worldmap:` link when a pin is possible
  (`Core/MapPin.lua`). The chat lines are here; the toast goes through `SKILL_WARNING`, shown by `UI/Toast.lua`. It
  checks on skill events, a level-up, after login, on entering fishing mode and at the end of a fight
  (`PLAYER_REGEN_ENABLED`). In a fight (`InCombatLockdown()`) the check does nothing: weapon skill-ups fire the skill
  events there, and a notice owed then comes after the fight.
- A name the game gives as a secret value (a creature tooltip line in an instance fight, seen 2026-11-08) counts
  as missing: the fallback name is used and nothing is cached.
- `Skill.DescribeNextRank` is the line of the statistics window and the minimap tooltip.

## Fishing/Camp.lua

The camp bonuses (spec 020), `ns.Camp`: the fishing buffs of a Fishing Rack or a Fishing Hut placed by a campfire,
listed in `GameData.CampBonuses` ([game-data.md](game-data.md)). It only reads: nothing is cast, used or placed,
and it creates no frame (FR-008).

- The state per bonus, `state[key] = { known, expires, first }`: `known` once read this session, `expires` the
  `GetTime()` at which the buff ends (nil when not active; an aura without an end reads as `math.huge`), `first` the
  seconds left when this `expires` was first seen. Unknown (a login or `/reload` inside a fight), active, or not
  active; a read sets it, the clock ends an active bonus, nothing else changes it. `Camp.IsActive(key)` answers
  `true`, `false` or nil (unknown), `Camp.TimeLeft(key)` the seconds left.
- `Camp.Read()` reads each aura by its spell ID (`C_UnitAuras.GetPlayerAuraBySpellID`), never by name, and never
  while auras are restricted (`InCombatLockdown()`, the player's combat flag `UnitAffectingCombat("player")`, set
  before the lockdown at a fight's first moment (V69), or `C_Secrets.ShouldAurasBeSecret()`): in a fight the call
  returns nothing for an aura that is up. A table with a plain `expirationTime` is an active buff, nothing is no buff,
  anything else (a secret value) changes nothing. It reads on `PLAYER_ENTERING_WORLD`, `UNIT_AURA` for `"player"`
  only (the event comes for every unit; its payload, secret tables in a fight, is never read), `PLAYER_REGEN_ENABLED`,
  `FISHING_CAST_START` and when a notice timer comes due. In a fight the state kept from before stands, and a buff
  ends there by the clock.
- `Camp.Mask()` is nil when any bonus is unknown, else the sum of the bits of the active bonuses (0: none).
  `FISHING_CAST_START` (Catch.lua, earlier in the TOC, has numbered the cast) reads and keeps the start mask under
  the cast's ID (`false` when unknown). `Camp.CastMask(castID)` answers the start mask when it is a number equal to
  `Mask()` now, else 0: a buff that began or ended during the cast, or a state not known, counts for no bonus. It
  drops the masks of earlier casts and keeps this one, because Catch.lua settles a miss a second after the cast
  stopped, maybe after the next cast started, and two modules (CatchDB and Stats) ask for the same cast; masks more
  than 8 casts old are dropped at a cast's start. The mask is never sent in a message: `FISH_CAUGHT` and
  `FISH_MISSED` keep their arguments.
- `Camp.HasBit(mask, key)`, `Camp.KnownBonuses(itemID)` (the keys of the bonuses whose known list names the item,
  in rank order, or nil: a Bloated fish is both bonuses', spec 020 decision 32) and `Camp.IsBonusCatch(mask, items)`
  (the statistics' bonus catches, decision 33: with a mask above 0, the catch holds a known item of one of the
  mask's bonuses, or two loot slots or more once the quest items of `GameData.FishedQuestItems` are left out, by
  their list or their class through `C_Item.GetItemInfoInstant`; `items` is `FISH_CAUGHT`'s list, one entry per loot
  slot; V68, accepted 2026-11-20: without a buff a catch has one slot).
- The notices (research R10): a check runs after every allowed read and when a timer comes due; the clock alone
  never shows one. Each active buff arms two `C_Timer.After` timers, a second past the five-minute threshold and a
  second past the end, so the timer's own check finds the crossing; while auras are restricted a timer does nothing
  and the read at the fight's end checks. A crossing ("ends in 5 minutes": the last check saw more than 300 s left,
  now 300 s or less; "has ended": the last check saw it active, now it is gone) is marked as passed the moment it is
  found, whatever the mode and the setting; it fires `CAMP_BONUS_WARNING(text)` only when fishing mode and
  `settings.campBonusWarning` are on then, the five-minute one only within 30 s of the crossing. A crossing passed
  silently is not shown later. A renewed buff (a later expiration on a read) starts a new pair and cancels the old
  one's end. With "Leave fishing mode when attacked" on, Mode.lua (registered earlier) leaves the mode at the fight's
  end before Camp reads, so a buff lost in a fight ends silently; with it off the end notice comes after the fight.
  The texts are read when a notice fires, not at load.
- `Camp.Describe()` gives the debug report's "Camp bonus" lines (English): each bonus's state, whether aura reads
  are restricted, the last mask `CastMask` answered, the setting.
- Its assumptions: V62, V63 and V68 accepted without a check or on a small one; V64, V65 and V69 confirmed
  ([verification.md](../../specs/020-camp-buffs/verification.md)).
- Spec 028: `Camp.CastKnown(castID)` (whether the start mask was known and equal at the settle, what `CastMask` reads
  as 0 otherwise), `Camp.IsFishedQuestItem(itemID)`, and `Camp.IsBonusCatch(mask, items, sorted)`: with the sorted
  catch of `Luremaster.Sort`, a later slot makes a bonus catch only when the sort gave it to the camp, so the
  Luremaster talent's second fish or merge is no camp bonus catch; without `sorted` the rule above.

## Fishing/Luremaster.lua

The Luremaster talent (spec 028), `ns.Luremaster`: the Legacy talent's extra fish with a lure on the pole, kept out of
the shared numbers ([catch-db.md](catch-db.md) "The Luremaster part"). It only reads: nothing is cast, used or
applied, and it makes no frame. Facts and decisions: [luremaster-research.md](../research/luremaster-research.md), research
P1 to P18 of [specs/028-luremaster](../../specs/028-luremaster/research.md).

- The rank: `C_Traits.GetConfigIDByTreeID` and `GetNodeInfo` with the IDs of `GameData.Luremaster`, out of combat, on
  `PLAYER_ENTERING_WORLD`, `PLAYER_REGEN_ENABLED`, `TRAIT_CONFIG_LIST_UPDATED` (the configs are readable a few seconds
  after a login, at once after a `/reload`), `TRAIT_CONFIG_UPDATED`, `TRAIT_NODE_CHANGED` / `TRAIT_TREE_CHANGED` of the
  talent, and at a cast's start while unknown. `Luremaster.Rank()` answers the rank (0, 1, 2, or nil) and its source
  (`"traits"`, `"spell"`: `C_SpellBook.IsSpellKnown` with the tree unreadable, `"none"`). Kept for the session only.
- The lure: `Luremaster.LureEnchant()` is the main hand's temporary enchant ID with a fishing pole equipped
  (`C_PaperDollInfo.GetTemporaryEnchantmentInfo`, else `GetWeaponEnchantInfo`'s fourth value), false without one
  (an empty answer of the first counts as none only on the second's explicit answer), nil when not readable; `IsLure` matches it against `GameData.LureEnchants`. The time left is never read (it read 0
  for lures the key applied). `Luremaster.HasLureItem()`: an item of `LureEnchants` (a lure, a lure hat) in the bags
  or worn (the notice without a lure; the Extravaganza's checklist, spec 025).
- A cast's state: `FISHING_CAST_START` keeps `{ rank, enchant }` under the cast's ID (eight casts kept);
  `CastState(castID)` answers `{ rank, lure }`, the lure nil when not readable or changed by the settle, the first
  answer kept; `CouldProc(state)` is a lure and rank 1 or 2.
- The sort: `Luremaster.Sort(items, castID)` gives the sorted catch of `FISH_CAUGHT`'s items (`base`, `camp`,
  `talent` by slot index, `procs`, `state`; data-model.md of spec 028): the first slot that is not a fished quest item
  is the base at its `sourceQuantity` (a slot quantity above it is a merge, the talent's); without a lure or with
  rank 0 read nothing is the talent's (the stack whole, later slots the camp's); a later slot is the talent's with a
  lure and no camp bonus, and with both (or either state unknown) the camp's when it is a known camp bonus item or of
  the kinds `reagents` / `other` (`ns.ItemKind`; an item the client does not know yet is no camp item), the talent's
  otherwise, the talent taking one extra at most. The last sort per cast is kept, so `Catch/Stats.lua` and `CatchDB/Events.lua` get one
  answer.
- The notice: at the first cast after fishing mode starts once the rank is read (a cast before the tree answers
  leaves it to the next), with the talent known (a rank of 1 or 2, or the spell known), `settings.luremasterWarning`
  on, no lure enchant on the pole and no item of `GameData.LureEnchants` in the bags or worn (on cooldown counts), it
  fires `LURE_WARNING(text)` once per entry; the text is read when it fires.
- `Luremaster.Describe()` gives the debug report's "Luremaster" lines (English): the rank and its source,
  `loadDeprecationFallbacks`, the pole's enchant, the last three sorted catches with each slot's side, the setting.

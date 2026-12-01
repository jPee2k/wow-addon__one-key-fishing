# Fishing mode interrupted: a death and a fight (research for spec 033)

**Status**: built in spec 033 ([specs/033-weapons-interrupted](../../specs/033-weapons-interrupted/spec.md)) on the
decisions below and the clarification of 2026-11-30 (`SpellStopCasting` is blocked for addon code, so D11 stays).

Pre-spec research for three bugs where the fishing pole stays in the hands after fishing mode is interrupted: a death,
a fight that starts during a Fishing channel, and leaving the mode with its key in a fight. It replaces the ROADMAP
item "The weapons when fishing mode is interrupted" (2026-11-30). Order agreed with the author: this research, then a
spike in game (section 6), then spec 033 on the spike's facts, released as 1.8.2 after its checklist.

Sources: **[Addon]** this repository (`Fishing/Gear.lua`, `Fishing/Mode.lua`, `Fishing/Action.lua`, as of 1.8.1);
**[Client]** the author's interface export (build 1.60.1.70685, see [forever-api.md](../forever-api.md)), paths relative
to its `Interface/AddOns/`; **[Game]** seen by the author in play.

## 1. The three cases

- **After a death** (**[Game]** 2026-11-29, Azshara): the character died in fishing mode and the pole stayed in the
  hands; `/okf debug` showed fishing mode off and `pending restore: slot 16 [Bigger Rock on Bigger Stick] -> 6367
  (restoring)`.
- **A fight that starts during a Fishing channel** (**[Game]** 2026-11-30, the spike of spec 032): a mob hit the
  character during a channel (a hit does not end the channel); fishing mode would leave after the fight, but the pole
  stayed in the hands for the whole fight.
- **Leaving fishing mode in a fight**: the toggle key in a fight only sets the pending exit ("Leaving fishing mode
  after combat."); with "Leave fishing mode when attacked" on (the default) that is set already, so the press adds
  nothing. The author wants the toggle key to leave the mode in a fight with the weapons back at once.

## 2. How the addon works today [Addon]

### The death

The likely chain behind the Azshara report:

1. A fight starts. `Mode.lua`'s `PLAYER_REGEN_DISABLED` handler calls `Gear.RestoreWeapons()`. During a channel the
   equip waits for the channel's end (`deferredSlots`) and then meets the lockdown (case 2); with "Leave fishing mode
   when attacked" off nothing is restored.
2. The death ends the fight: `PLAYER_REGEN_ENABLED` runs `Mode.Exit()` (the pending exit), which calls
   `Gear.Restore()`. `RestoreSlots` marks the slot's record `restoring = true` and asks `C_Item.EquipItemByName`
   (`Gear.lua`, `Ask`).
3. The game refuses an equip while the character is dead or a ghost (assumed: section 6, S6). A refused swap sends
   no `PLAYER_EQUIPMENT_CHANGED` (spec 030), so the slot's wait ends after `SWAP_WAIT` (5 s) and nothing asks again.
   The record stays with `restoring` and the pole stays in the hands.
4. Only the next entry into the mode (`Gear.Equip` clears `restoring`), a loading screen or a login
   (`PLAYER_ENTERING_WORLD` with the mode off runs `Gear.Restore`) puts the weapons back.

No module listens to `PLAYER_ALIVE` or `PLAYER_UNGHOST`; `Fishing/Bags.lua` hears `PLAYER_DEAD` only to forget its
last lure attempt. A death out of a fight (a fall), or in a fight with "Leave fishing mode when attacked" off, leaves
the mode on.

### A fight during a channel

`C_Item.EquipItemByName` fails silently while casting or channeling, so `RestoreSlots` sets `deferredSlots` and
waits for the channel's end (`OnCastEnd`, +0.2 s). By then the lockdown is on, `RestoreSlots` sets
`restoreAfterCombat`, and the weapons come back only after the fight. The addon cannot stop the channel itself:
`SpellStopCasting` is called only by secure code (the `/stopcasting` command, the key binding).

### The toggle key in a fight

`ONEKEYFISHING_TOGGLE` runs `OneKeyFishing_ToggleMode()` (plain Lua, `Bindings.xml`); in the lockdown `Mode.Exit`
only sets `pendingExit`. The secure `[combat]` handler of `Action.lua` (`_onstate-combat`) only clears the fishing
key's overrides.

### What already fits

When the weapons come back by another way during the fight, the restore after the fight already does the right
thing: `RestoreSlots` finds the slot no longer holding what the addon put there (`stillOurs` false) and drops the
record, so nothing is equipped twice; the hat and the rest of the gear come back as today.

## 3. What the client export says [Client]

- **`/equip` and `/equipslot`** are secure slash commands (category EQUIPMENT) that call `C_Item.EquipItemByName`
  (`Blizzard_ChatFrameBase/Shared/SlashCommands.lua:420-445`). Both read macro conditions first
  (`SecureCmdOptionParse`), so `/equipslot [combat] 16 item:<ID>` is valid. `/equipslot` reads `^(%d+)%s+(.*)`,
  checks the slot with `PaperDoll_IsEquippedSlot` and passes the item through `SecureCmdItemParse`
  (`Shared/ChatFrameUtil.lua:1197-1211`): `"<bag> <slot>"` is a bag slot, a lone number is an **inventory slot**, and
  anything else passes unchanged, so the item must be written `item:<ID>`. Neither command checks the lockdown.
- **`/stopcasting`** is a secure command (category COMBAT) that calls `SpellStopCasting()` after
  `SecureCmdOptionParse` (`SlashCommands.lua:390-394`), so `/stopcasting [channeling:<name>]` is valid.
- **Blizzard treats weapons as swappable in a fight.** `INVSLOTS_EQUIPABLE_IN_COMBAT` is the main hand, the off hand
  and the ranged slot (`Blizzard_FrameXMLBase/Constants.lua:158-162`); `EquipmentManager_RunAction` skips every
  other slot in combat (`Blizzard_FrameXML/Mainline/EquipmentManager.lua:268-271`). The addon's own
  `C_Item.EquipItemByName` is blocked in combat by taint (verified in game, [forever-api.md](../forever-api.md)); a
  secure click is not addon code.
- **Secure buttons.** `type = "macro"` with `macrotext` runs `C_Macro.RunMacroText` (`Blizzard_FrameXML/
  SecureTemplates.lua:450-464`); no length limit was found beyond the chat edit box's 255 bytes. `type = "item"`
  equips one item with `C_Item.EquipItemByName(name)` without a slot (`SecureTemplates.lua:418-439`).
  `type = "stop"` only stops spell targeting (`:499`): **no secure action stops a cast without a macro text**.
  `type = "click"` clicks another button (`:557`).
- **The click's edge.** `SecureActionButton_OnClick` acts on the down edge when the button's `useOnKeyDown`
  attribute is true (else the `ActionButtonUseKeyDown` CVar), on the up edge otherwise (`SecureTemplates.lua:793-826`).
  A button registered for `AnyDown` only, with `useOnKeyDown` true, acts once per press and runs `PostClick` once.
- **Secure snippets.** `HANDLE:SetBindingClick(priority, key, name)` and `ClearBindings` call the override binding
  functions on the handle's frame (`Blizzard_RestrictedAddOnEnvironment/RestrictedFrames.lua:537-562`); the only gate
  is that the frame is protected or the player out of combat, so an `_onstate-combat` snippet may bind a key in a
  fight. `HANDLE:SetAttribute` may set a string attribute on another protected button reached by `SetFrameRef`
  (`RestrictedFrames.lua:522-535`, `SecureHandlers.lua:557-584`).
- **Death.** `PLAYER_DEAD`, `PLAYER_ALIVE`, `PLAYER_UNGHOST`, `PLAYER_SKINNED` and `RESURRECT_REQUEST` exist
  (`Blizzard_APIDocumentationGenerated/DeathInfoDocumentation.lua`); `UnitIsDead`, `UnitIsGhost` and
  `UnitIsDeadOrGhost` too (`UnitDocumentation.lua`). Blizzard's equip code has no death check; `ERR_PLAYER_DEAD`
  is what Blizzard shows when it refuses something itself while `UnitIsDeadOrGhost("player")`
  (`Blizzard_AzeriteUI/AzeriteEmpoweredItemPowerMixin.lua:578-580`). A refusal of an equip while dead would come
  from the server, likely as `UI_ERROR_MESSAGE` with no `PLAYER_EQUIPMENT_CHANGED` (section 6, S6).
- `C_Item.EquipItemByName`, `EquipCursorItem` and `C_EquipmentSet.UseEquipmentSet` carry only
  `SecretArguments = "AllowedWhenUntainted"` in the docs: their combat protection is known only from the game.

## 4. Options considered

- **A. Bind in the secure combat handler** (the ROADMAP's direction): `_onstate-combat` binds the toggle key to a
  secure weapons button with `SetBindingClick` as a fight starts, the keys handed in as attributes before it. It
  swaps bindings inside the fight, and the order of the state driver and `PLAYER_REGEN_DISABLED` is not known.
- **B. A standing override while the mode is on** (chosen, if the spike confirms it): while fishing mode is on the
  toggle key is bound to a hidden secure button of the addon, under an owner frame of its own that the combat
  handler's `ClearBindings` does not touch. Its macro text, written out of combat from the saved weapons:

  ```
  /stopcasting [combat,channeling:<the client's name of Fishing>]
  /equipslot [combat] 16 item:<main hand ID>
  /equipslot [combat] 17 item:<off hand ID>
  ```

  Out of combat the lines do nothing and `PostClick` runs `Mode.Toggle()`, as the key does today. In a fight the
  press stops the Fishing channel, brings the weapons back, and `PostClick`'s `Mode.Exit()` sets the pending exit;
  the rest (hat, gear, CVars, camera) comes back after the fight. No binding changes inside the fight.
- **No macro text** (`type = "item"` buttons chained by `type = "click"`): no way to stop the channel, so case 2
  would stay broken until the channel ends. Rejected.
- **An equipment set** (`type = "equipmentset"`, which swaps only weapons in combat): it would create a set the
  player sees in the game's equipment manager. Rejected.
- **The addon stops the channel by itself at the fight's start**: `SpellStopCasting` is reachable only from secure
  code, and an automatic action is against the add-on policy. Not possible.

## 5. The author's decisions, 2026-11-30

A quiz with the author; the recommended answer was taken each time unless noted.

- **D1. One spec, 033**, for the three cases; a spike in game first, then the spec on its facts. Released as
  **1.8.2** after the in-game checklist.
- **D2. A death ends fishing mode**, always (also out of a fight, and with "Leave fishing mode when attacked" off):
  the CVars and the camera come back at once, the gear once the character is alive again.
- **D3. While dead or a ghost the restore asks nothing of the game**: it is kept (like `restoreAfterCombat`) and
  finished when the character is alive (`PLAYER_UNGHOST`, or `PLAYER_ALIVE` with `UnitIsDeadOrGhost` false); a
  revival in a fight waits for the fight's end as today.
- **D4. Entering fishing mode dead or as a ghost is refused** with a line, "Cannot enter fishing mode while dead."
  (nine translations), as in a fight.
- **D5. The key**: the same key (or key combination) that enters and leaves fishing mode; in a fight it brings the
  weapons back and leaves the mode. Nothing for the player to create (the author's words: "without a macro"; the
  hidden button's macro text is the addon's own). Option B of section 4, with A as the fallback if the spike refutes
  B.
- **D6. The fishing key does not change** in a fight (it still says "The fishing key is paused in combat.").
- **D7. `/stopcasting` only for the Fishing channel**: `[combat,channeling:<name>]`, the name from
  `C_Spell.GetSpellName` in the client's language (derived from the client's data, as the addon's tooltip needles),
  the macro text rebuilt out of combat. Another cast of the player is never stopped.
- **D8. The same press whatever "Leave fishing mode when attacked" says**: weapons now, the exit after the fight.
- **D9. No weapon before the mode** (the main hand was empty): `/equipslot` cannot take an item off, and moving it to
  the bags is blocked in a fight, so the pole stays until the fight ends; the press still leaves the mode.
- **D10. A restore the game never answers**: shown in `/okf debug` (as today) and tried again at the known chances
  (the cast's end, the fight's end, the revival); no chat line, unless the spike finds another real reason for a
  refusal.
- **D11. A hint when the weapons could not come back at a fight's start** (a channel was running) with "Leave
  fishing mode when attacked" on: "Press %s to take your weapons back." (the toggle key from `GetBindingKey`, nine
  translations) instead of "Leaving fishing mode after combat."; without a bound key the old line. **D12.** No hint
  with the setting off (the player fishes on in fights on purpose).
- **D13. The spike** runs in a build outside this repository, with its own test key (not the toggle key), an event
  log and commands; this repository gets its results (`docs/forever-api.md`, this file).

What spec 033 changes beyond the code: constitution Principle III and the hard rule of `CLAUDE.md` (a death ends
fishing mode; a revival finishes the gear's restore; the toggle key in a fight brings the weapons back through a
secure button), `docs/architecture/fishing-mode.md`, the player manual and `CHANGELOG.md`.

## 6. The spike's checks

Each check names what it decides. The spike build arms a hidden secure button with the macro text of option B on a
test key, out of combat, from the weapons worn at that moment, and logs with timestamps: the presses (`PreClick` /
`PostClick`, the edge, the lockdown, the channel, slots 16 and 17 before and 1 s after), `PLAYER_DEAD`,
`PLAYER_ALIVE`, `PLAYER_UNGHOST`, `PLAYER_REGEN_DISABLED` / `ENABLED`, `PLAYER_EQUIPMENT_CHANGED`, `UI_ERROR_MESSAGE`,
the Fishing channel's start and stop, `ADDON_ACTION_BLOCKED` / `FORBIDDEN`, and fishing mode's `MODE_CHANGED`.

| # | Check | Decides |
|---|---|---|
| S1 | Out of combat, the armed key: nothing is equipped, `PostClick` runs once per press (down edge) | B's out-of-combat path (D5) |
| S2 | In a fight, not channeling, the weapons in the bags (pole in hand): one press brings both weapons, no "Interface action failed", no `ADDON_ACTION_BLOCKED` | B at all (D5); else A |
| S3 | In a fight during a Fishing channel, one press: the channel stops and the weapons come back in the same press, or only at a second press | D7, and whether the macro needs one press or two |
| S4 | S3 without the `/stopcasting` line: the equip fails during the channel | that `/stopcasting` is needed (D7) |
| S5 | Two identical one-handers in both hands: both slots filled by one press | the macro's lines for the same item ID twice |
| S6 | Dead, then as a ghost: an equip by a typed command; the answer (`UI_ERROR_MESSAGE` type and text, no `PLAYER_EQUIPMENT_CHANGED`) | D3: the refusal and its sign |
| S7 | A death in fishing mode, in a fight, with the public addon's own restore: the order of `PLAYER_DEAD` and `PLAYER_REGEN_ENABLED`, and the refused `Ask` | where D2 and D3 hook in |
| S8 | A revival (at the corpse, at the spirit healer, a resurrection by another player): which of `PLAYER_ALIVE` / `PLAYER_UNGHOST` comes, and `UnitIsDeadOrGhost` at each | D3's trigger |
| S9 | `[channeling:<name>]` matches the channel of every Fishing rank (the name of spell 7620) | D7 |

## 7. The spike's results, 2026-11-30

Run by the author with the checklist of the spike build (build 71139, a level 10 paladin, Apprentice Fishing 7620, a
one-handed mace 1415 and a shield 2212, the two-handed Fishing Pole 6256, enUS client, the test key `;`); the log was
read from the saved file. The facts are in [forever-api.md](../forever-api.md), "Weapons in a fight, a death, a revival".

| # | Result |
|---|---|
| S1 | **Confirmed.** Out of combat a press equips nothing; one `PostClick` per press (also a press held a second) with `AnyDown` and `useOnKeyDown` |
| S2 | **Confirmed.** In the lockdown one press brought both weapons (`PLAYER_EQUIPMENT_CHANGED` 16 and 17 in one frame, 147 ms after the press); no blocked action. The override under a plain owner frame stayed through the fight. Option B works; option A is not needed |
| S3 | **Confirmed.** During a Fishing channel in a fight one press ended the channel and equipped both weapons in the same frame (120 ms) |
| S4 | Skipped: the equip fails during a channel (already verified), and `/stopcasting` stays in the macro whatever S4 would show |
| S5 | **Not checked** (the author's character cannot wear two one-handers): two identical one-handers by one press stay open for the spec (a `VERIFY` row, or accepted) |
| S6 | **Confirmed.** Dead and as a ghost an equip is refused with `UI_ERROR_MESSAGE` type 174 "You can't do that when you're dead.", no `PLAYER_EQUIPMENT_CHANGED` |
| S7 | **Confirmed.** `PLAYER_DEAD` (still in the lockdown), then `PLAYER_REGEN_ENABLED` in the same frame; fishing mode's exit there asked for the weapons, got the type 174 line 200 ms later, and the records stayed `restoring` (the Azshara report reproduced). The second case reproduced on the way: a fight that started during a channel with "Leave fishing mode when attacked" on left the pole in the hands |
| S8 | **Partly confirmed.** The release fires `PLAYER_ALIVE` as a ghost; the revival at the corpse fires `PLAYER_UNGHOST`, alive; nothing restored the weapons by itself, and an equip right after it was answered. The spirit healer and a resurrection by another player before the release were not checked: D3's rule (`PLAYER_UNGHOST`, or `PLAYER_ALIVE` with `UnitIsDeadOrGhost` false) covers both by its check, to be accepted or confirmed in the spec's checklist |
| S9 | **Confirmed for enUS and spell 7620**: `[channeling:Fishing]` (the name from `C_Spell.GetSpellName(7620)`) matched the channel. Other ranks and client languages share the spell's name in the client's data; not checked in game |

What this settles for spec 033:

- **D5 is option B**, as written: the standing override, its macro text and `PostClick`; one press is enough also
  during a channel.
- **D2 and D3 hook in at `PLAYER_DEAD`** (still in the lockdown: `Mode.Exit` only sets the pending exit there, and
  the `PLAYER_REGEN_ENABLED` of the same frame leaves) and in `RestoreSlots` (dead or a ghost: no `Ask`, the restore
  kept); the revival is `PLAYER_UNGHOST` or `PLAYER_ALIVE` with `UnitIsDeadOrGhost` false. Type 174 is the refusal's
  sign, if the spec wants one.
- Open for the spec: S5 (two identical one-handers), S8's other revivals, S9's other ranks and languages.

A check after the spec's first draft (the author asked for the weapons to come back by themselves also during a
channel): `SpellStopCasting` from a timer during a channel is blocked ("\*\*\* ForceTaint_Strong \*\*\* has been
blocked from an action only available to the Blizzard UI."). Fishing mode cannot end the channel at a fight's start;
D11 stays (the hint and one press).

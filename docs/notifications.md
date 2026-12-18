# Notifications and messages

Every way the addon tells the player something: the channels it uses, how they differ, and each notice with its
text, channel, source and setting. Read it before adding a notice, so a new one takes the channel its kind already
uses. The texts are the English keys of `Locales/enUS.lua`; the player sees them in the addon's language.

## The channels

| Channel | How it shows | Code | How long | Switched by | Used for |
|---|---|---|---|---|---|
| Toast | a line in one of three colours that rises and fades at the toasts' own place (the top of the screen, in the raid warning's band, by default, moved with "Move notifications" or `/okf toasts`); up to 4 lines, a new one pushes the others up | `ns.Toast(text, kind)`, `UI/Toast.lua` | 3 s, the last second fading | each notice's own switch on the "Notifications" page (spec 034) | every notice shown on the screen: a catch, a miss, a gain, a warning the player should see now |
| Chat line | a line in the default chat frame, prefixed with the addon's name | `ns.Print(msg, ...)`, `Core/Core.lua` | stays in the chat log | none | the answer to a key press or a command, and a problem the player acts on later (bag space, a missing key, an auction scan) |
| Popup | the game's dialog (`StaticPopup`) with buttons | `ns.ShowPopup(key, text, onAccept, acceptText, cancelText, onCancel, onHide)`, `Core/Core.lua` | until a button is pressed | none | a question (reset, replace, reload) or a one-time notice that needs to be read |
| Sound | a sound file of the addon (`Media/Sounds/VolumeNN/`) | `Fishing/Sound.lua` (`PlaySoundFile`) | the sound's length; every sound stops in a fight | "Play fishing sounds" (`settings.fishingSounds`) and its volume; only in fishing mode | the cast, the hook's answer, a rare catch |
| Warning sound | the game's warning sound (sound kit 8959, `GameData/SoundKits.lua`) at the game's sound effects volume | `Sound.PlayWarning()`, `Fishing/Sound.lua`, called by `UI/Toast.lua` | the game's | "Play a sound with warnings" (`settings.warningSound`, off by default, "Sound effects" page); never in a fight; once a second | a red notice of an event: the skill cap, a camp bonus, Luremaster without a lure (spec 034) |
| Indicator | the small frame of the fishing key: an icon, a label, the key, the session's time | `UI/Indicator.lua` | always while shown | "Show the action indicator and cast timer" (`settings.indicator`), "Show session fishing time under the indicator" (`settings.sessionTimer`) | what the fishing key does next, and why it cannot |
| Tooltip | lines in a tooltip on hover | `UI/ItemHooks.lua`, `ns.ShowItemTooltip`, row and button tooltips of `UI/` | while hovered | "Show catch chances in tooltips" (`settings.tooltipChances`) for the item lines | facts to look up: chances, places, a tag's meaning, why a button is disabled |
| Copy window | a window with selectable text | `ns.ShowCopyWindow(title, text)`, `UI/CopyWindow.lua` | until closed | none | `/okf debug` (English, not localized) |
| Chat filter | hides lines the game would print | `ChatFrameUtil.AddMessageEventFilter`, `Exchange/Channel.lua`, `Exchange/Comm.lua` | | none | the hidden channel's own lines; "No player named ..." after an addon whisper to a player who went offline |

How they differ:

- **Toast or chat.** A toast is for what happens at the water (it is gone in 3 seconds and cannot be scrolled
  back); a chat line is for what the player may need later, or the answer to something they pressed. A notice about
  the next rank goes to both.
- **Switches.** Every toast has a switch of its own on the "Notifications" page (spec 034): the catch line
  (`toasts`), "Nothing caught" (`missToasts`), a new trophy (`trophyToasts`), the rank (`skillCapWarning`), the camp
  bonus (`campBonusWarning`), Luremaster (`luremasterWarning`), the fishing pools' tip and notice (`poolNotices`, spec
  040, checked by `Pools/Hover.lua`). The map pin's answers have none: they answer the
  player's click. The source modules check the warning switches before they fire; `UI/Toast.lua` checks the others.
- **Kinds and colours of a toast** (spec 034, one style): **default**, yellow (`1, 0.82, 0`): a fact (a catch, a miss,
  the map pin). **gain**, green (`0.1, 1, 0.1`): a new trophy, a rank that can be learned. **warning**, red
  (`1, 0.125, 0.125`): the skill cap, a camp bonus ending or ended, Luremaster without a lure, the refused pin. The red
  notices of an event (not the refused pin) also ask for the warning sound.
- **No raid warning.** The skill cap used the game's raid warning until 1.8.2; in Forever `RaidNotice_AddMessage` is
  a deprecation fallback, loaded only with the CVar `loadDeprecationFallbacks` (on in the author's client, seen
  2026-12-02 in `/okf debug`, so the warning did show there). Spec 034 removed it for one style of notice: the red toast, its sound and the chat line carry the cap.
- **Layers.** A module of layers 1 and 2 never shows a frame: it fires a message (`SKILL_WARNING`,
  `CAMP_BONUS_WARNING`, `LURE_WARNING`, `MAP_PIN_SET`, `ITEM_FIRST_CAUGHT`, `POOL_NOTICE`) and `UI/Toast.lua` shows it. `ns.Print`
  and `ns.ShowPopup` are layer 0 and may be called from any layer.
- **Language.** Every text goes through `ns.L`, except the `/okf` command list and the debug report.

## Every notice

### Toasts (`UI/Toast.lua`)

| Notice | Text | Kind | Source | Setting |
|---|---|---|---|---|
| A catch | "Caught: %s" (the items, "x2" for a stack) | default | `FISH_CAUGHT` (`Catch/Catch.lua`) | "Show catch notifications" (`toasts`) |
| A miss | "Nothing caught" (not for a cast cut short, spec 032) | default | `FISH_MISSED` | "Show a notice when nothing is caught" (`missToasts`), off by default: the game shows "No fish are hooked." itself |
| A new trophy | "New trophy: %s (%d/%d)", in place of its "Caught" line | gain | `ITEM_FIRST_CAUGHT` (`CatchDB/CatchDB.lua`) with the cast's `FISH_CAUGHT` (spec 023) | "Show a notice for a new trophy" (`trophyToasts`); off: the trophy is in the catch line |
| A rank can be learned | "You can learn %s Fishing now." | gain | `SKILL_WARNING(text, false)` (`Fishing/Skill.lua`); also a chat line | "Remind me about the next Fishing rank" (`skillCapWarning`) |
| The skill cap | "Fishing skill capped (%d/%d): learn %s Fishing to go on." and, with a low level, "%s Fishing needs character level %d." | warning, with the warning sound | `SKILL_WARNING(text, true)`, once per rank; also a chat line | `skillCapWarning` |
| A camp bonus ends soon | "The Fishing Rack bonus ends in 5 minutes." / "The Fishing Hut bonus ends in 5 minutes." | warning, with the warning sound | `CAMP_BONUS_WARNING` (`Fishing/Camp.lua`, spec 020) | "Warn when a camp bonus is ending" (`campBonusWarning`) |
| A camp bonus ended | "The Fishing Rack bonus has ended." / "The Fishing Hut bonus has ended." | warning, with the warning sound | `CAMP_BONUS_WARNING` | `campBonusWarning` |
| Luremaster has no lure | "Luremaster works only with a lure on the pole, and there is none in your bags." (the first cast of fishing mode once the rank and the pole's enchant are read) | warning, with the warning sound | `LURE_WARNING` (`Fishing/Luremaster.lua`, spec 028) | "Warn when Luremaster has no lure" (`luremasterWarning`) |
| The fishing pools tip | "Hover a fishing pool with the mouse before you cast: its catches are then counted apart." (once per session, fishing mode on within 60 yards of a spot; also in the chat) | default, 10 s like a warning | `POOL_NOTICE` (`Pools/Hover.lua`, spec 040) | "Fishing pool notices" (`poolNotices`) |
| A fishing pool nearby | "Fishing pool nearby: %s" (the name under the mouse; once per spot and session) | default | `POOL_NOTICE` (`Pools/Hover.lua`, spec 040) | `poolNotices` |
| The map pin is set | "Map pin: %s. Open the world map to see it." | default | `MAP_PIN_SET(placeName)` (`Core/MapPin.lua`) | always (answers a click) |
| The map pin was refused | "The game did not accept the map pin." | warning, no sound | `MAP_PIN_SET(nil)` | always |

### The toasts' place and the placement mode

The toasts show at a place of their own (`db.toastPos`, account-wide; by default `TOP` at `UIParent`'s `TOP`
`0, -220`), not above the indicator. "Move notifications" on the "Notifications" page, or `/okf toasts`, starts the
placement mode: the page's button closes the Settings panel (without the game menu; it stays open while game settings
wait to be applied, and the command leaves it open), a sample shows the area the lines use with a line in
each colour, and dragging it moves the place; "Reset" puts back the default, "Done" ends the mode (and opens the page
again when the mode started from it), Escape and a fight end it too. Outside the mode the toasts never take the mouse.

### Chat lines (`ns.Print`)

| Notice | Text | Source |
|---|---|---|
| Fishing mode on / off | "Fishing mode %s." with "ON" (green) or "OFF" (red) | `Fishing/Mode.lua` |
| Fishing mode refused | "Cannot enter fishing mode in combat."; "Cannot enter fishing mode while dead." (spec 033); "Fishing mode needs a free bag slot for %s." | `Fishing/Mode.lua`, `Fishing/Gear.lua` |
| A fight starts during a Fishing cast with "Leave fishing mode when attacked" on (the weapons stay in the bags) | "Press %s to take your weapons back." with the first toggle key (instead of "Leaving fishing mode after combat."; spec 033) | `Fishing/Mode.lua` |
| The fishing key pressed when it cannot act (the same line at most every 5 s) | "Fishing mode is off. Press your 'Toggle fishing mode' key first."; "Leaving fishing mode after combat."; "The fishing key is paused in combat." | `Fishing/Mode.lua` |
| Settings restored after a crash or a logout in fishing mode | "Restored game settings from an unfinished fishing session." | `Fishing/Mode.lua` |
| The toggle key without Fishing or a binding | "You have not learned Fishing."; "No key is bound to 'Fishing action'. Bind one in Options -> Keybindings -> OneKeyFishing." | `Fishing/Action.lua` |
| The gear swap cannot find or store something | "No fishing pole found in your bags."; "Not in your bags: %s" (the listed items' links); "No free bag space to take off %s." | `Fishing/Gear.lua` |
| Alt-click on an item (add or remove it as a fishing item) | the item's link and the result; red when refused ("Not in your bags." for an item the player does not have) | `UI/ItemHooks.lua` |
| A lure or a fished container fails | "Cannot apply %s, skipping it until fishing mode is turned on again."; "Not enough bag space to loot %s. It will be opened again when you free a bag slot."; "Cannot open %s, skipping it for this session." | `Fishing/Bags.lua` |
| The next rank | the rank toast's text with the trainer's map link (`MapPin.Link`); the cap line at every entry into fishing mode | `Fishing/Skill.lua` |
| The auction scan | "Scanning auction prices of %d item(s)..."; "Auction scan finished: %d of %d price(s) found."; "Auction scan stopped: %d of %d price(s) found."; "Auction scan stopped: the auction house does not answer (%d of %d price(s) found). Log out and back in."; "Nothing to scan yet: catch some fish first."; why a scan cannot start | `Catch/Auction.lua` |
| The hidden channel gave up its slot | "OneKeyFishing left its hidden channel to free a chat channel slot. Try joining again." | `Exchange/Channel.lua` |
| `/okf share` | "Shared database" and the state lines | `Exchange/ShareGame.lua` |
| Saved data of a newer version | "Your saved data comes from a newer version of OneKeyFishing. Update the addon to avoid problems." | `Core/Core.lua` |
| The client's language has no translation (once) | "Your game client has no translation, so the addon is in English. Others, such as %s, are in /okf config." | `Core/Core.lua` |
| `/okf` | the command list (English) | `Core/Core.lua` |
| Settings cannot open | "Settings cannot be opened in combat."; "Settings panel is not available in this client." | `UI/Settings.lua` |

### Popups (`ns.ShowPopup`)

| Popup | Text | Buttons | Source |
|---|---|---|---|
| The catch exchange notice (once, nothing is exchanged before it is closed) | "OneKeyFishing now shares your catches under a random ID ..." and how to turn it off | "Got it", "Settings" | `UI/ShareNotice.lua` (`Share.NoticeOwed`) |
| Reset the session's statistics | "Reset the fishing statistics of this session?" | "Yes", "No" | `UI/StatsFrame.lua` |
| Reset every statistic | "Delete ALL fishing statistics of this character?" | "Yes", "No" | `UI/StatsFrame.lua` |
| Replace the map pin | "Replace your map pin with this place?" | "Replace", "Cancel" | `Core/MapPin.lua` |
| A new language | "The language changes after reloading the interface." | "Reload now", "Later" | `UI/Settings.lua` |
| The game's channel password popup | (the game's) | closed by the addon when its hidden channel turns out to be locked | `Exchange/Channel.lua` |

### Sounds (`Fishing/Sound.lua`)

| Sound | When |
|---|---|
| bell | the line is cast (`FISHING_CAST_START`) |
| hook | the hook press is answered: a catch (`FISH_CAUGHT`) or the fish got away (`FISH_ESCAPED`) |
| rare | a catch with an Uncommon or better item, or a trophy new to the account (`ITEM_FIRST_CAUGHT`), a moment after the hook; once per cast |
| warning | the game's sound kit 8959 with a red notice of an event (the skill cap, a camp bonus, Luremaster), when "Play a sound with warnings" is on; in fishing mode or not, never in a fight, once a second (spec 034) |

### Indicator (`UI/Indicator.lua`)

| State | Label |
|---|---|
| The key casts, hooks, applies a lure, opens a fished container | "Cast", "Hook!", "Apply lure", "Open" |
| The bobber is out of reach | "No bobber" (red) |
| A fight dropped the key | "Paused in combat" (gold) |
| Session time | the time fished this session, under the label; the cast timer while the line is out |
| Hover | "Drag to move. Lock it in the settings." |

### Tooltips

| Where | What it adds | Source |
|---|---|---|
| Any item tooltip (bags, auction house, links, the addon's rows) | "Caught in:" and up to three places with their chances; the best place's camp bonus line; its Luremaster line (spec 028); the auction price | `UI/ItemHooks.lua`, `Catch/Prices.lua` |
| A row of the catch lists | the item's tooltip with the row's camp bonus and Luremaster lines; an item the client does not know yet: "Unknown item", where it was reported, its ID | `ns.ShowItemTooltip`, `UI/CatchHere.lua`, `UI/CatalogTab.lua` |
| The minimap button | fishing mode's state, the next rank, "Likely catch here:", how to use the keys | `UI/Minimap.lua` |
| A filter button | its state and what it does (Skill, Camp bonus, Luremaster) | `UI/CatchHere.lua`, `ns.ShowSkillTooltip` |
| A disabled button | why it is disabled | `ns.ShowReasonOnHover` |

# Contract: Alt+Click, its Switch and the Key Group

**Feature**: [../spec.md](../spec.md) | **Research**: [../research.md](../research.md)

This contract covers what the player sees and does; there is no new module function and no new message.

## The click (`UI/ItemHooks.lua`, the hook on `HandleModifiedItemClick`)

The hook checks, in this order:

| # | Condition | Result |
|---|---|---|
| 1 | `settings.gearAltClick` is not `true` | nothing: no gear change, no chat line |
| 2 | the call carries an item location (a slot) and `GetMouseButtonClicked()` gives a non-empty name other than `"LeftButton"` | nothing; a chat link (no item location) is not asked |
| 3 | not Alt alone (Shift or Ctrl held too, or no Alt) | nothing, as today |
| 4 | the link has no item ID | nothing, as today |
| 5 | otherwise | `Gear.ToggleItem(itemID)` and its chat line, as today |

- The same hook serves the bags, the character panel, bag addons that call the game's handler, and item links in
  chat.
- An empty button name (a click path that sets none, V124) passes step 2.

## The texts by the switch

| Place | Switch on (as today) | Switch off |
|---|---|---|
| Item tooltip, listed item | "OneKeyFishing: fishing gear (Alt+Click to remove)" | "OneKeyFishing: fishing gear" |
| Item tooltip, a fishing item the player has, not listed | "OneKeyFishing: Alt+Click to add to fishing gear" | no line |
| Minimap tooltip | "Alt+Click items in your bags to add fishing gear." | no line |
| "Fishing gear" page, hint under "Add an item" | "Add an item from Your items above, or Alt+Click it in your bags when this window is closed." + "Alt+Click it again to remove it. You can also type an item's name." | "Add an item from Your items above, or type its name. Remove it with Remove in the list." |
| "Fishing gear" page, unknown name | "Item not found. Check the name, or Alt+Click the item in your bags." | "Item not found. Check the name." |

All of these are translated through `ns.L`; the colour stays outside the strings.

## The "Fishing gear" page

- A checkbox "Alt+Click items to add or remove fishing gear" under the "Add an item" header. It is ticked when
  `gearAltClick` is `true`, and a click writes the setting and fires `SETTINGS_CHANGED("gearAltClick")`.
- The hint and the unknown-name message follow the switch at once, while the page is shown.
- "Add", "Add all", "Remove", a typed name and "Use the best pole automatically" work whatever the switch.

## Options -> Keybindings

- A group "OneKeyFishing" holds "Fishing action (cast / hook)" and "Toggle fishing mode", in that order, with no
  spacer row above them. "AddOns" no longer lists them.
- Keys bound before the update stay bound and work.
- The main settings page's hint reads "Change them in Options -> Keybindings -> OneKeyFishing."
- The toggle key's error without a bound fishing key reads "No key is bound to 'Fishing action'. Bind one in Options
  -> Keybindings -> OneKeyFishing."

# Verification: A Switch for Alt+Click on Fishing Gear

These are assumptions only the game can confirm. The code carries a `-- VERIFY(<id>)` marker for each one until the
author confirms it in game or accepts it without a check. The steps are in [quickstart.md](quickstart.md), "In game",
and in `docs/checklists/gear-alt-click.md`.

| ID | Where | Assumption | How to check | Status |
|---|---|---|---|---|
| V124 | `UI/ItemHooks.lua`, the hook | Inside `HandleModifiedItemClick`, `GetMouseButtonClicked()` gives the button of the click: `"LeftButton"` or `"RightButton"` for a bag slot, a character panel slot and a bag addon's slot (the calls with an item location). An empty value lets the click through; a chat link, without an item location, is not asked. | Alt+left-click and Alt+right-click a listed item in each place; `/run` of the hook's condition if a place fails | Confirmed 2026-12-14: Alt+left-click adds and removes, Alt+right-click does nothing, in the bags, on the character panel and in Baganator (which uses the game's slot code); an Alt+left-click on a chat link right after a right click on a bag item still works (not asked). Marker removed. |
| V125 | `Core/Core.lua`, `BINDING_HEADER_ONEKEYFISHING` | With `category="BINDING_HEADER_ONEKEYFISHING"` and no `header` in `Bindings.xml`, Options -> Keybindings shows a group "OneKeyFishing" with both keys and no spacer above them. "AddOns" no longer lists them. Keys bound before the update are kept and work. | After a game restart: open the window, press both keys | Confirmed 2026-12-14: after a game restart the window shows the group "OneKeyFishing" with "Fishing action (cast / hook)" and "Toggle fishing mode", both keys of each as bound on 1.10.0; the keys work. Marker removed. |

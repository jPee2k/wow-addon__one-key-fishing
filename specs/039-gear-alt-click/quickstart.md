# Quickstart: A Switch for Alt+Click on Fishing Gear

**Feature**: [spec.md](spec.md) | **Contract**: [contracts/alt-click.md](contracts/alt-click.md) | **Data**:
[data-model.md](data-model.md) | **Verification**: [verification.md](verification.md)

## Run

```text
npm run check
npm test -- alt_click            # while building, and likewise for the other files below; the full npm test once at the end (constitution V)
npm run dev                      # package the working folder; restart the game (Bindings.xml changed)
```

## What the tests prove

| Test | Proves (spec) |
|---|---|
| `tests/ui/alt_click_test.lua` | With the switch off, an Alt+click changes nothing and prints nothing: a bag item, a listed item, the chosen pole, a chat link (FR-002). With it on, the left button adds and removes as before (FR-003). A right click does nothing. An empty button name lets the click through (V124's fallback). Shift or Ctrl with Alt still does nothing. A change of the switch counts at the next click (FR-004). |
| `tests/ui/tooltips_test.lua` | With the switch off, a listed item shows "OneKeyFishing: fishing gear" and a held fishing item shows no add hint. With it on, the lines are as before (FR-005, SC-003). |
| `tests/ui/minimap_tooltip_test.lua` | The Alt+Click line shows only with the switch on (FR-005). |
| `tests/ui/gear_page_test.lua` | The checkbox is on by default and writes the setting. The hint and the unknown-name message follow the switch at once. "Add", "Add all", "Remove" and a typed name work with the switch off (FR-001, FR-006, FR-007). |
| `tests/ui/settings_main_test.lua` | The keys hint names Options -> Keybindings -> OneKeyFishing (FR-008). |
| `npm run check` | Every new text is in `enUS.lua` and in the nine translations, and the two replaced keys are gone everywhere, including the toggle key's error in `Fishing/Action.lua`, which no test reads (FR-008, FR-009). The manual is in step. |

## In game (`docs/checklists/gear-alt-click.md`)

1. After an update with keys bound, restart the game and open Options -> Keybindings. Expect a group "OneKeyFishing"
   with both keys as before, and nothing of the addon under "AddOns". Then both keys work (V125, US4). If
   "Character Specific Keybindings" is on for the character, the keys of that set are kept too (spec edge case).
2. On the main settings page, the keys hint names the new place (FR-008).
3. With the "Fishing gear" page's checkbox on (default), Alt+left-click a fishing item in the bags: it is added. Do it
   again: it is removed. Alt+right-click a listed item: nothing happens (V124, US3).
4. Repeat step 3 on the character panel and on an item link in chat, and in a bag addon's window if one is installed
   (V124).
5. Untick the checkbox. Alt+click items in every place from steps 3 and 4: no change and no chat line. The item
   tooltips, the minimap tooltip and the page's hint do not mention Alt+Click. Type an unknown name: the message has
   no Alt+Click (US1, US2). On the "Fishing gear" page at the game's default UI scale, the whole page shows,
   with the status line under the name box not cut off (research R6).
6. With the checkbox off, add and remove an item with the page's "Add" and "Remove" (FR-007). Then `/reload` and log
   in on another character: the checkbox is still off (US1 scenario 4).
7. Tick the checkbox again: the texts are back and Alt+left-click works at once (US1 scenario 5).

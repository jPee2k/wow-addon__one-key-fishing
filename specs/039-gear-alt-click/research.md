# Research: A Switch for Alt+Click on Fishing Gear

**Feature**: [spec.md](spec.md) | **Date**: 2026-12-14

The facts come from the author's export of the game client's interface code (build 1.60.1.70685, Forever's `Camelot`
files where they differ from `Mainline`) and from the addon's own code; the decisions are the author's quiz of
2026-12-14.

## R1. Why the key itself cannot be chosen

- **Fact.** A bag slot (`Mainline/ContainerFrame.lua`, `ContainerFrameItemButtonMixin:OnClick`) and a character panel
  slot (`Camelot/PaperDollFrame.lua`, `PaperDollItemSlotButton_OnModifableClick`) call `HandleModifiedItemClick` only
  when `IsModifiedClick()` is true, that is when Alt, Ctrl or Shift is held. A chat link reaches it the same way:
  `SetItemRef` calls it only on `IsModifiedClick()`. With any other key held, the click is a plain click: it picks the
  item up or uses it, and the addon never sees it.
- **Fact.** The Keybindings window ignores a modifier pressed alone (`IsKeyPressIgnoredForBinding` returns true for
  `IsMetaKey`). A binding also answers a key press, not a modifier held during a click.
- **Fact.** A `<ModifiedClick>` of the addon (`SetModifiedClick`) has no row in Forever's Settings: the game shows only
  a few of its own through a game drop-down. Those drop-downs are game menus, which the addon never opens (spec 029).
- **Decision (author).** No choice of key. One switch turns the addon's Alt+Click on or off.
- **Alternatives considered**:
  - A menu of Alt, Ctrl and Shift on the addon's page: dropped by the author for simplicity.
  - A Keybindings row whose chord's modifier is used: it takes up a real key chord, is not obvious to a player and
    cannot express "off".
  - A plain key plus click: it never reaches the addon (above).

## R2. Where the switch is read

- **Decision.** In the hook of `UI/ItemHooks.lua` (`OnModifiedItemClick`), before anything else: with
  `ns.db.settings.gearAltClick` false, the hook returns at once. The click then does nothing of the addon's: no
  `Gear.ToggleItem`, no chat line.
- **Rationale.** `Gear.ToggleItem` has one caller, this hook, and the page's own buttons call `Gear.AddItem` /
  `RemoveItem` / `ClearPole`. Reading the switch in the hook leaves the layer 1 module unchanged and keeps the page's
  ways working whatever the switch (FR-007). The hook stays installed. It is a `hooksecurefunc`, which cannot be
  removed, and it costs nothing when it returns early.
- **Alternatives considered.**
  - A check in `Gear.ToggleItem`: it would mix a UI choice into the gear rules.
  - Installing the hook only while the switch is on: a hook cannot be undone, so turning the switch off would still
    need a check.

## R3. Only the left mouse button

- **Fact.** `HandleModifiedItemClick(link, itemLocation)` gets no button. The bag slot's `OnModifiedClick(button)`
  knows it but does not pass it on, and neither does `SetItemRef(link, text, button)`. `GetMouseButtonClicked()`
  exists in Forever (`InputDocumentation.lua`, a string, not nilable) and is the button of the click being handled.
- **Decision.** In the hook, after the switch, and only when the call carries an item location (a slot's `OnClick`:
  `ContainerFrame.lua` and `Camelot/PaperDollFrame.lua` pass `itemLocation`):
  `local button = GetMouseButtonClicked and GetMouseButtonClicked()`. If `button` is a non-empty string other than
  `"LeftButton"`, return. An empty or missing value lets the click through, as today. A call without an item location
  (`SetItemRef` passes the link alone, from `OnHyperlinkClick`, no `OnClick`) is not asked: there the answer could be
  an earlier click's button, and an Alt+left-click on a chat link would be lost (the code review of 2026-12-14). That
  way, if the assumption is wrong, the left button keeps working. The second review round noted that the loot
  window, a merchant, the mail, the guild bank and some bag addons also pass the link alone, so an Alt+right-click
  there still changes the gear: that is today's behaviour, kept on purpose (FR-003), because asking the button for
  every call except a chat link cannot be done (the hook cannot tell a chat link from the others).
- **Assumption (V124).** Inside `HandleModifiedItemClick`, `GetMouseButtonClicked()` gives the button of the bag slot's,
  the character panel's and a bag addon's `OnClick`. Only the game can show it.
- **Alternatives considered.** Hooking `ContainerFrameItemButtonMixin.OnModifiedClick` and
  `PaperDollItemSlotButton_OnModifiedClick`, which get the button: this would miss bag addons and chat links, and would
  reach into Blizzard's mixins.

## R4. The setting

- **Decision.** `ns.db.settings.gearAltClick`: a boolean, default `true`, in the defaults of `Core/Core.lua`, account
  wide. A new key needs no `DB_SCHEMA` bump: `ApplyDefaults` fills it. The page's checkbox writes it through the page's
  `CreateSettingCheckbox`, which fires `SETTINGS_CHANGED("gearAltClick")`, as for the main page's switches. No setter
  function: no other module acts on a change, and everything that reads it (the hook, the tooltips) reads it when it
  runs. `/okf debug` lists it in "Addon settings" by itself, since that section walks every setting.
- **Rationale.** This is the pattern of `tooltipChances` and `auctionTab`: a plain switch read by the UI.

## R5. The texts

Four new texts, two replacements. Each has nine translations, in the same change.

| Key (English) | Where | Status |
|---|---|---|
| `"Alt+Click items to add or remove fishing gear"` | the checkbox on the "Fishing gear" page | new |
| `"Add an item from Your items above, or type its name. Remove it with Remove in the list."` | the page's hint, switch off | new |
| `"Item not found. Check the name."` | the page's message for an unknown name, switch off | new |
| `"OneKeyFishing: fishing gear"` | the item tooltip of a listed item, switch off | new |
| `"Change them in Options -> Keybindings -> OneKeyFishing."` | the main page's keys hint | replaces `"... -> AddOns -> OneKeyFishing."` |
| `"No key is bound to 'Fishing action'. Bind one in Options -> Keybindings -> OneKeyFishing."` | the toggle key's error (`Fishing/Action.lua`) | replaces `"... -> AddOns -> OneKeyFishing."` |

- The two replaced keys leave `enUS.lua` and every translation, because keys and code must stay in step (constitution
  II).
- With the switch on, the page, tooltip and minimap texts are the ones of today.
- With the switch off:
  - the add hint "OneKeyFishing: Alt+Click to add to fishing gear" is not shown at all;
  - the minimap tooltip drops "Alt+Click items in your bags to add fishing gear.", and nothing replaces it.

## R6. The "Fishing gear" page

- **Fact.** The page is laid out at fixed offsets:
  - the "Add an item" header at -440;
  - the two-line hint at -458;
  - the name box at -492;
  - the status line at -520.
- **Decision.** The checkbox goes under the "Add an item" header (-458). The hint, the name box with its button and the
  status line each move down by one checkbox row (28 px: -486, -520, -548); the review moved the name box and the
  status line 6 px further (-526, -554), so a hint of three lines (German, French) does not touch the box. The page's `Refresh` chooses the hint by
  the switch, and the name box's message is chosen by it when shown. The page redraws on
  `SETTINGS_CHANGED("gearAltClick")`, so the hint changes at once (spec US2 scenario 4).
- **Check.** The page's bottom then sits about 28 px lower. The in-game checklist step looks at the whole page, the
  status line included, at the game's default UI scale.

## R7. The key group "OneKeyFishing"

- **Fact.** The Keybindings window groups bindings by the binding's `category`, and the group's title is
  `_G[category]` when that is a string, otherwise the category itself (`Blizzard_SettingsDefinitions_Frame/Keybindings.lua`,
  `GetBindingCategoryName`). The window is built at the Settings registration and rebuilt at every `ADDON_LOADED` of an
  addon with bindings. The addon sets `BINDING_HEADER_ONEKEYFISHING = "OneKeyFishing"` while `Core/Core.lua` loads,
  before its `ADDON_LOADED`.
- **Fact.** A binding with a `header` attribute adds an entry `HEADER_<name>`, which the window draws as an empty
  spacer row in the group.
- **Fact.** The client stores a binding by its action's name (`ONEKEYFISHING_ACTION`, `ONEKEYFISHING_TOGGLE`), not by
  its group. Moving the group keeps the player's keys, in the account set and in a character's set alike.
- **Decision.** In `Bindings.xml`, both bindings get `category="BINDING_HEADER_ONEKEYFISHING"` and the `header`
  attribute goes, since a spacer at the top of the addon's own group serves nothing. The comment in `Core/Core.lua`
  ("Options -> Keybindings -> AddOns") names the new place. The group comes after the game's groups, at a place the
  window chooses.
- **Assumption (V125)** in `Core/Core.lua` next to `BINDING_HEADER_ONEKEYFISHING`: the window shows a group
  "OneKeyFishing" with the two keys, the keys bound before the update are kept and work, and "AddOns" no longer lists
  them. The marker sits in the Lua file because `npm run check` reads markers in Lua files only.
- **Note.** `Bindings.xml` is read at game start: the checklist step needs a game restart.

## R8. Tests and documents

- **Tests**:
  - `tests/ui/alt_click_test.lua`: the switch off means no change and no chat line, in the bag and chat routes alike; a
    right click does nothing; a left click works; an empty button name lets the click through.
  - `tests/ui/tooltips_test.lua`: the tooltip line with the switch off.
  - `tests/ui/minimap_tooltip_test.lua`: no Alt line with the switch off.
  - `tests/ui/gear_page_test.lua`: the checkbox and its default; the hint and the message by the switch; the redraw on
    the setting's change.
  - `tests/ui/keys_test.lua` or `settings_main_test.lua`: the new keys hint.
  - `tests/wow.lua`: a stub `GetMouseButtonClicked`.
  - `.luacheckrc`: the global.
  - No test reads `Bindings.xml`. Its group is the checklist's (V125).
- **Documents**:
  - `CHANGELOG.md` `[Unreleased]`: the switch, the left button only, the key group.
  - `OneKeyFishing/README.md`: the Alt+Click paragraph and the setup step "Options → Keybindings → OneKeyFishing" (two
    places).
  - `docs/notifications.md`: the error's text.
  - `docs/architecture/ui.md` (ItemHooks, the gear page) and `docs/architecture/fishing-mode.md` (Alt+Click).
  - `docs/architecture/core.md`: the settings field list.
  - `docs/forever-api.md`: the facts of R1, R3 and R7, once confirmed.
  - `docs/checklists/gear-alt-click.md`, listed in its `README.md`.
  - `CLAUDE.md`: no module, message or cross-module rule is new, but a new saved field updates this file (its
    "Workflow"). The module table's row of `UI/ItemHooks.lua` names the switch `settings.gearAltClick` and the left
    button, as spec 038 named `settings.auctionTab` in its row. The field also goes into `core.md`.

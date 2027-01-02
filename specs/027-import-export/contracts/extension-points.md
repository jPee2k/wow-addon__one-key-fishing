# Contract: extension points

Documented module functions for code that loads after the addon's own files. With none of them called, the addon
behaves exactly as it does without them (SC-004). None fires a message.

## Session rules (`Exchange/ShareGame.lua`)

```lua
ns.Share.SetSessionRules({ gap = 30, strangerChance = 1, offerOthers = false, budget = 100 * 1024 }) -- any subset
ns.Share.ResetSessionRules()
local rules = ns.Share.SessionRules() -- a copy: { gap, strangerChance, offerOthers, budget }
```

- `gap`: whole seconds between two session starts, at least 15 (a smaller value is raised to 15, a fraction is
  cut). Default 120.
- `strangerChance`: the chance of starting a session with a stranger whose channel `HELLO` differs, 0..1. With nil
  the default formula applies, `min(1, 2 / H)`. Near peers (guild, group, friends) keep their own timing either way.
- `offerOthers`: with false, a session lists (`DIFF`) and gives the own units only, and an own record only while half
  of the budget stays free after it. Default true. The hashes stay over every unit, so they differ from those of a peer
  that lacks one, and it starts a session again after each cooldown (30 min), a few small messages each time. Meant for a
  limited time only. (Until spec 045 the `DIFF` still listed every unit.)
- `budget` (spec 045): bytes sent an hour, 51,200 (the default) to 204,800; a value outside is brought to the nearest.
  The pace does not change. Details: `specs/045-collection-mode/contracts/session-rules.md`.
- Not settable: the pause per peer, the session size and record limit, the pace, the timeouts and the flood limits.
- The rules apply to the game node at once. A node made later (after `Share.SetEnabled(true)`) starts with the
  current rules. `/okf debug` lists them under "Shared database".

## `/okf share` lines (`Exchange/ShareGame.lua`)

```lua
ns.Share.AddStatusLine(function() return "some line" end) -- nil: no line this time
```

Each function's line is printed after the addon's own lines of `Share.PrintStatus`, in the order added. A function
that raises an error adds nothing; the error goes to the error log (`ns.Safe`).

## Debug report sections (`Core/Debug.lua`)

```lua
ns.Debug.AddSection("Title", function(add) add("value %d", 1) end)
```

It runs like the report's own sections, after them: an error becomes a `!! failed: ...` line.

## Minimap menu (`UI/Minimap.lua`)

```lua
ns.MinimapMenu.AddEntries(function(root) root:CreateButton("Text", onClick) end)
```

It is called while the menu is built, after "Debug report", in the minimap button's menu and the Addon
Compartment's. It runs in `pcall`, so an error leaves the addon's own entries. Since spec 029 the menu is the addon's
own (`ns.OpenMenu`), not the game's: `root` offers `CreateButton(text, onClick, data)`,
`CreateRadio(text, isSelected, onClick, data)` and `CreateCheckbox(text, isSelected, onClick, data)` only (no title,
divider or spacer); an element offers `SetEnabled(enabled)` only, with a boolean (the game's also takes a function),
and no tooltip or submenu.

## Settings pages (`UI/Settings.lua`)

```lua
local open = ns.SettingsUI.AddPage(frame, "Title")
```

- The frame is registered as a subcategory of "OneKeyFishing" after the addon's own pages, at the `PLAYER_LOGIN`
  registration; it is queued when called before. The frame should start hidden.
- The function returned opens the page (not in combat, like the addon's own `SettingsUI.Open*`).

# Data Model: A Switch for Alt+Click on Fishing Gear

**Feature**: [spec.md](spec.md) | **Research**: [research.md](research.md)

## Alt+Click setting

| Field | Where | Type | Default | Written by | Read by |
|---|---|---|---|---|---|
| `gearAltClick` | `OneKeyFishingDB.settings` (account wide) | boolean | `true` | the "Fishing gear" page's checkbox (`CreateSettingCheckbox`, fires `SETTINGS_CHANGED("gearAltClick")`) | `UI/ItemHooks.lua` (the click and the item tooltip), `UI/Minimap.lua` (its tooltip), `UI/Settings.lua` (the page's hint and message) |

- A new key: `ApplyDefaults` fills it for every existing saved file, so no `DB_SCHEMA` bump and no migration
  (constitution III). Nothing else is renamed, moved or reshaped.
- There are no states beyond on and off. A change takes effect at the next click or the next tooltip; the page redraws
  its hint on the message.
- `/okf debug` shows it in "Addon settings", which lists every setting.

## Unchanged

- The fishing gear itself (`OneKeyFishingCharDB.gear`: `pole`, `items`) and its rules (`Fishing/Gear.lua`).
- The key bindings: the client stores them by action name (`ONEKEYFISHING_ACTION`, `ONEKEYFISHING_TOGGLE`), which
  does not change. Only their group in the Keybindings window does.

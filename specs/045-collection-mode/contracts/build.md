# Contract: the switch, the installed copy, the check

## Commands

| Command | Holds the mode |
|---|---|
| `npm run install-addon` | with `OKF_COLLECT=1` in `.env` or the environment |
| `npm run dev`, `npm run build`, `npm run link`, the release workflow | never |

`npm run install-addon` ends with one more line: `Collection mode: added (OKF_COLLECT=1)` or `Collection mode: not in
this build`.

`.env.example` gets, commented out: `# OKF_COLLECT=1`, with a sentence and the document's path.

## Functions (`tools/addon.mjs`)

- `envValue(name)`: the environment's value, else the last matching line of `.env`, without quotes; null when neither
  has it. `addonsDir` uses it.
- `COLLECT_DIR = "Collect"`; `collectFiles(root = ROOT)`: its Lua files in load order: `Locales/enUS.lua`, the other
  locales by name, `Mode.lua`, `Reminder.lua`, `Page.lua`. It lists the files that exist (none without the folder), so
  the tests run while the mode is being built; an unknown Lua file is an error.
- `collectMissing(root = ROOT)`: the files of the full set that do not exist (the three modules, `enUS.lua` and one file
  per language of the addon). The installation with the switch and `npm run check` refuse an incomplete set.
- `collectToc(tocText, files)`: the TOC with a comment line and `Collect\<file>` lines at its end, its line ends kept.

## The installed copy

`<AddOns>/OneKeyFishing/Collect/...` and the TOC's added lines; every other file is byte for byte that of
`dist/OneKeyFishing`. Without the switch the copy is exactly `dist/OneKeyFishing`; the target is emptied first, so
nothing of an earlier installation stays. Adding or removing the mode needs a restart of the game.

## `npm run check`

For the Lua files of `Collect/`: syntax, line length, ASCII (its translations excepted), declared globals, packager
keywords, `SetFont`, no `<Module>.private` of the addon.

- `Collect/` is a layer above `UI/`: it may use every module; a file of the addon that names `ns.Collect` is an error.
- A TOC line under `Collect/`, a folder `OneKeyFishing/Collect`, or `.pkgmeta` without `Collect` in its ignore list is
  an error that names the file.
- Texts: a key used in `Collect/` is in its own `enUS.lua` or in the addon's; a key of its `enUS.lua` is used in
  `Collect/` and not also in the addon's list; every other locale file has every key and no other one. The error names
  the key and the language.
- The test folder `tests/collect/` follows the naming rule: no test is named after a file of `Collect/`.

## Tests (`tests/tools/collect_build_test.mjs`)

The package list of the real TOC with and without the switch is the same and holds no `Collect/`; `collectToc` with LF
and CRLF; an installation into a temporary folder with and without the switch, compared with `dist` file by file; each
error of the check on a small example.

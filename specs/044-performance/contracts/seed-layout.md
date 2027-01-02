# Contract: The Bundled Database's Layout

`OneKeyFishing/CatchDB/SeedData.lua`, written only by `tools/harvest.mjs` ([research.md](../research.md) R5). The values
are those of `specs/002-local-catch-db/contracts/seed-data.md` and its later additions; only how equal two-number
entries are written changes.

## The file

```lua
-- (the header comment, as today)
local _, ns = ...
local P = {
  { 1, 1 }, { 1, 2 }, { 2, 2 }, ...
}
ns.SeedData = {
  epoch = 26,
  ...
  cells = {
    ["1434:1:11"] = { c = 56, m = 91, ...
      i = { [3820] = P[17], [6308] = P[4], ... },
      p = { c = 2, i = { [21150] = P[1], [21151] = P[2] } } },
    ...
  },
}
```

- `P` holds every different `{ catches, pieces }` entry once, sorted by the first number, then the second.
- Every entry of a cell's `i`, and of `i` inside its parts `q`, `l` and `p`, is `P[n]`. No other value is shared.
- The file stays ASCII, within the line length rule, with no function and no call.
- The file changes its layout once by itself, without new data and with the same epoch and date (read by `parseSeed`,
  written by `seedText`, tasks.md T074). A harvest whose text did not change leaves the file as it is, as today; one
  that finds a file still in the old layout rewrites it with a new epoch.

## Who reads it

| Reader | Rule |
|---|---|
| The addon (`ns.SeedData`) | Sees the same tables as before: `cell.i[itemID][1]`, `[2]`. Two equal entries may be the same table. **No code writes into a table of `ns.SeedData`**; a test compares the seed with a fresh copy after every view was built. |
| `tools/harvest.mjs` (`parseSeed`, the harvest's reading of the last seed) | Resolves `P[n]` to a copy of the entry; a `P[n]` out of range, a `P` that is no list of two-number tables, or any other expression is an error. |
| `npm run check` (`seedProblems`) | As today on the resolved values; also: `P` is present, every entry is used, no two entries are equal, every `i` entry is a reference. Until the bundled file is rewritten (T074 switches `requireShared` on), a file wholly in the old layout (no `P`, no reference) passes; a mixed file never does. |
| The tests that load the seed | Through the addon's loader, unchanged. |

## Compatibility

- The numbers the addon shows from the seed are the same before and after (SC-007): the catalog's values of a fixed set
  of items are compared by a test, and the values `parseSeed` reads from the rewritten file are deeply equal to the old
  file's.
- A client of 1.12.0 never reads this file of a later version; nothing of the layout is exchanged between players.
- A later spec that adds data to the seed (spec 042, the openings of fished containers) decides in its plan whether its
  numbers use `P` too, and extends this contract, the reader and `seedProblems` with it; until then `P` holds the
  entries named above only.
- `VERIFY(V132)`: the game's Lua 5.1 loads the file (the tests load it in Lua 5.3).

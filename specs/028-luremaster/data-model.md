# Data Model: The Luremaster Talent

**Feature**: [spec.md](spec.md) | **Research**: [research.md](research.md)

Added fields only: nothing is renamed, moved or reshaped, so `DB_SCHEMA` stays; defaults fill the new setting, and a
missing bucket field reads as 0 or empty.

## Game data (layer 0)

### `GameData.LureEnchants` (`GameData/Lures.lua`, new table)

Enchant ID -> true: the temporary enchants of every lure (research section 3 of the feature's research document).

| Enchant | Lures |
|---|---|
| 263 | Shiny Bauble, "Secret" Bait, the Wide-Brimmed Fishing Hat's use |
| 264 | Nightcrawlers, Aquadynamic Fish Lens |
| 265 | Bright Baubles, Flesh Eating Worm |
| 266 | Aquadynamic Fish Attractor |
| 8773 | Camper's Lure |

### `GameData.Luremaster` (`GameData/Luremaster.lua`, new file)

`{ tree = 1187, node = 110293, spell = 1225455, maxRank = 2 }`: the talent's IDs (Principle II), in a file of its
  own (one file per entity, Principle VI; after `GameData\Lures.lua` in the TOC).

## Runtime state (not saved)

### Rank (`Luremaster`)

| Field | Values |
|---|---|
| `rank` | 0, 1, 2, or nil (unknown) |
| `source` | `"traits"` (the talent tree answered), `"spell"` (the spell is known, the tree is not readable), `"none"` |

Transitions: `"none"` -> `"spell"` or `"traits"` on a read; `"traits"` stays `"traits"` (a later read updates the rank).
A read in combat is skipped (the last answer stands).

### Cast state (`Luremaster.CastState(castID)`)

`{ rank, lure }`, kept from `FISHING_CAST_START` until the cast settles or is eight casts old:

- `rank`: the rank at the start (0, 1, 2 or nil).
- `lure`: `true` (a lure enchant on a fishing pole at the start and the same at the settle), `false` (no lure enchant
  at either), `nil` (not readable at the start, or it changed during the cast).
- "Could have had a proc": `lure == true` and `rank` is 1 or 2.

### Sorted catch (`Luremaster.Sort(items, castID)`)

| Field | Meaning |
|---|---|
| `base` | index in `items` -> pieces: the first non-quest slot at its source quantity (whole without a lure or with rank 0) |
| `camp` | index -> true: later slots given to the camp |
| `talent` | index -> pieces: the one extra a catch can have: a later slot given to the talent, or the base slot's merge (`quantity - sourceQuantity`) |
| `procs` | 1 when `talent` holds anything, else 0 |
| `state` | the cast state above |

Quest item slots (`GameData.FishedQuestItems`, the quest class) are in none of the three. Every other slot is in
exactly one, except the base slot, which may also hold a merge in `talent`.

## `FISH_CAUGHT` item (extended)

`{ link, itemID, quantity, quality, sourceQuantity }`: `sourceQuantity` (new, optional) is the sum of the quantities
`GetLootSourceInfo(slot)` gives for the slot; nil when the call gives none.

## Catch database cell (extended)

The cell of `specs/002-local-catch-db/data-model.md` with `q` of spec 020, plus:

```text
l = {
  ["1"] = { c = <catches with a lure at rank 1>, i = { [itemID] = { <extra catches>, <extra pieces> } } },
  ["2"] = { ... rank 2 ... },
}
```

- Written by `Settle` into the own lifetime cell (`shared.mine`) and the own record's cell, for a caught cast whose
  state could have had a proc; a miss and an unknown state write nothing to `l`.
- Exclusive of `c`, `i` and `q`: the cell's `i` holds the base and the camp's slots only; the talent's pieces are only
  in `l`. `l[r].c` counts catches that are also in `c`.
- A talent slot adds one extra catch and its pieces to its item; a merge adds pieces only.
- Pieces per catch and item are capped at `MAX_PIECES` (20), as in `i`.

### Validation (`CheckCell`, `checkCell` in `tools/harvest.mjs`)

- `l` absent, or a table of at most 2 entries, keys `"1"` or `"2"` only.
- Each entry a table with `c` a count, `c <= cell.c`, and the entries' `c` together `<= cell.c` (a catch counts in one
  rank; added in the code review, and the harvest's scaling keeps it after rounding); `i` absent or a table keyed by valid item IDs; each item entry
  two counts `{ x, p }` with `x <= c`, `p >= x`, `p <= MAX_PIECES * c`, and `p >= 1`.
- Any fault refuses the record (a peer's data is refused, not cleaned), as for the other fields.

### Older clients

A client before this version cleans a received cell by its field list and drops `l`; its totals (`c`, `i`, `q`) are
the clean base, so what it relays carries no extras. A record such a client writes itself holds its player's extras
in `i` (accepted: R10).

## Statistics bucket (extended)

| Field | Meaning |
|---|---|
| `talentProcs` | catches with a talent slot or a merge (any cast state) |
| `talentItems` | item ID -> extra pieces of the talent |

In the session, the current zone and the total, as the other fields (`Catch/Stats.lua`). `items` keeps every piece
(base, camp, talent), as today.

## Settings

| Field | Default | Meaning |
|---|---|---|
| `settings.luremasterWarning` | `true` | the notice when fishing mode starts with the talent and no lure at hand |

## View choice (memory only)

`talentRank`: `nil` (Off, the default), `1` or `2`: the "With Luremaster" switch. Held by the tab, like the camp bonus
choice; not saved.

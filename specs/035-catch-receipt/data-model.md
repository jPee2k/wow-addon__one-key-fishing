# Data Model: The Catch's Value as a Receipt

**Feature**: [spec.md](spec.md) | **Research**: [research.md](research.md)

## Saved

### Statistics bucket (`OneKeyFishingCharDB.stats.total`, `.zones[key]`, `.session`)

| Field | Type | Rule | New |
|---|---|---|---|
| `casts`, `catches`, `misses`, `cut`, `modeTime`, `castTime`, `items`, `bonusCasts`, `bonusCatches`, `talentProcs`, `talentItems` | as before | unchanged | |
| `worth` | copper, whole | the recorded value of the bucket's catches; absent reads 0 | yes |
| `worthItems[itemID]` | copper, whole | the recorded value per item; the entries add up to `worth` | yes |
| `talentWorth` | copper, whole | the recorded value of the Luremaster extras (also inside `worth`); absent reads 0 | yes |
| `unpriced[itemID]` | pieces | only while the snapshot is pending: the pieces the receipt does not hold; removed by the snapshot | yes, temporary |
| `unpricedTalent[itemID]` | pieces | the same for the Luremaster extras | yes, temporary |

Invariants: `worth = Σ worthItems`; `talentWorth <= worth`; `unpriced[id] <= items[id]`; after the snapshot a bucket
has `unpriced` / `unpricedTalent` only for the items of `receipt.missing`, and none once that list is empty.

### The receipt of a character (`OneKeyFishingCharDB.receipt`)

| Field | Type | Rule |
|---|---|---|
| `snapshot` | nil, `"pending"`, `"none"` or a time | nil: never looked at; `"pending"`: the buckets carry `unpriced`; `"none"`: nothing old to value (a character without catches, and after "Reset all"); a time: the old catches were valued then |
| `missing` | list of item IDs | the item IDs whose old pieces wait for their data (they read at today's prices and are valued when it comes); an item leaves it when its data has come; for the report |
| `open` | list of groups | the open catches, below |

### An open group (an entry of `receipt.open`)

| Field | Type | Rule |
|---|---|---|
| `i` | item ID | key |
| `z` | zone key (`<mapID>:<subzone>`, as in `stats.zones`) | key: the zone bucket the catch was counted in |
| `d` | day (`floor(time() / 86400)`) | key |
| `s` | the session's `started` | key: the session the catch belongs to |
| `n`, `v` | pieces, copper | the group's pieces and their recorded value (inside the buckets' sums) |
| `tn`, `tv` | pieces, copper | the Luremaster extras among them and their value; `tn <= n`, `tv <= v` |
| `t` | time | the group's last catch |
| `a` | days, or nil | Auctionator's age of the item's price at the last catch; nil when the price then was not Auctionator's, or its API has no age |
| `p` | copper, or nil | Auctionator's price of the item at the last catch; 0 when it was in use and had none for the item; nil when its prices were not in use |
| `u` | true, or nil | the client had no data for the item at a catch of the group: the whole group is valued again when the data has come |

One group per key (`i`, `z`, `d`, `s`): a later catch of an item joins its group whether the item is known by then
or not.

No `DB_SCHEMA` bump: every field is new and reads with a default; `ApplyDefaults` creates `receipt = { open = {},
missing = {} }` for the character.

Nothing here is shared: the catch database, the records and the exchange do not change (FR-022).

## States

### A catch's value

```text
FISH_CAUGHT ── item unknown ► open (u), waits for the data also past 7 days ► re-valued ─┬─► closed
            ├─ prices off / unsellable / poor ──────────────────────────────────────┤
            ├─ fresh reliable price ────────────────────────────────────────────────┤
            └─ else ► open ── newer reliable price ► re-priced once ────────────────┤
                         ├── 7 days ────────────────────────────────────────────────┘
                         └── few lots / nothing on sale ► stays open
```

A closed catch has no entry anywhere: it is only in the buckets' sums and never changes (FR-006).

### The snapshot

```text
nil ── PLAYER_LOGIN, no items anywhere ──────────────────────────► "none"
    └─ PLAYER_LOGIN, items ► "pending" (unpriced tables) ── every item known, or 30 s ──► done (time)
"pending" ── logout ──► "pending" (continues at the next login)
any ── Reset all ──► "none"
```

## Read values

| Asked | Answer |
|---|---|
| `Stats.GetValue(bucket)` | `worth` + Σ `unpriced[id] * Prices.Get(id)` |
| `Stats.GetTalentValue(bucket)` | `talentWorth` + Σ `unpricedTalent[id] * Prices.Get(id)` |
| `Stats.GetItemValue(bucket, id)` | `worthItems[id]` + `unpriced[id] * Prices.Get(id)` |
| `Stats.OpenPieces()` | Σ `n` over the groups of `receipt.open` without `u` and not past their 7 days; 0 while auction prices are off |

The unpriced terms are 0 once the snapshot is done and no item waits for its data. While `Receipt.lua` is not loaded yet and `receipt.snapshot` is
nil, every piece of a bucket counts as unpriced: `items` and `talentItems` stand in for the two tables. With
`Receipt.lua` loaded a nil state reads no unpriced piece (it records every catch, so they would count twice).

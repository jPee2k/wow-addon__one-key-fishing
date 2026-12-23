# Contract: the Report in the Record and its Functions

The field and its rules: [data-model.md](../data-model.md). The exchange's record format otherwise stays as
`specs/003-guild-group-sync/contracts/sync-protocol.md` and `specs/002-local-catch-db/data-model.md` describe it;
`r` travels inside the record's CBOR like `k` (spec 040).

## Functions

| Function | File (layer) | Contract |
|---|---|---|
| `ns.ReportText(text, maxBytes)` | `Core/Data.lua` (0) | The text cleaned by research R4: non-printable and non-ASCII bytes to `?`; paths in the addon's own folder to `<path>.lua`, in another folder to `?`, any other `<path>.lua` (outside an addon folder) to `?`; a path of another addon's folder (any file), a drive or network path and a path holding `..` to `?`; a chunk name that is not a file's masked whole; a quoted identifier that touches no word kept, any other pair masked to `'?'` through the last quote of the text, an unclosed quote masking the rest; the cut text cleaned once more; spaces folded; cut to `maxBytes`. A non-string gives nil. Idempotent; linear in the text. |
| `ns.ReportStackLine(line)` | `Core/Data.lua` (0) | `<path>.lua:<n>` (with `/`) of a stack line in the addon's own folder (the folder name equal, not a prefix) whose path stands at the line's start (after spaces and an optional `[string "@`, or in the modern client's `[<path>.lua]:<n>`), else nil; a blocked action's state line (`in combat: ...`) gives nil. |
| `ns.AddonStackLine(stack)` | `Core/Core.lua` (0) | Core's `AddonLine`, read only: the place of the first stack line in an addon's folder (Blizzard's skipped) when that addon is this one, else nil. |
| `Auction.UnansweredItems()` | `Catch/Auction.lua` (1) | The scan guard's item IDs of the running version, sorted, without `GameData.AuctionUnanswered`, at most 16; an earlier version's guard counts as empty. Read only. |
| `CatchDB.private.BuildReport()` | `CatchDB/Report.lua` (2) | The report of [data-model.md](../data-model.md) from the error log, the scan guard and `ns.version`, or nil when it would hold neither `u` nor `e`. |
| `CatchDB.DescribeReport()` | `CatchDB/Report.lua` (2) | One English line for `/okf debug` (research R10). |
| `Share.CleanReport(r)` | `Exchange/Share.lua` (2) | Fresh tables of the rules of [data-model.md](../data-model.md), the texts cleaned again; nil when nothing is left. Never raises on any input. |

## Who writes and who copies

- `CatchDB.lua` `Settle` -> `WriteReport()` (only when `P.BuildReport` exists): writes `own.r`, or removes it, when
  the record or the report's signature changed since the last write.
- `Share.lua` `CleanRecord` (received, imported) and `Store.ForSending` (sent, exported): `r = CleanReport(record.r)`.
- `ShareTransfer.lua` `Share.Export`: with sharing off (`Share.IsEnabled()` false) every own unit (the live record and
  those a roll kept) goes into the string without `r`.
- `ShareNode.lua` `OwnSendable`: over `MAX_RECORD_BYTES` -> without `r`, encoded again; still over -> without `k`, as
  before; still over -> not sent, as before.
- `CatchDB.CheckRecord` and the harvest's `checkRecord`: do not read `r`.

## Compatibility

- A client before 041 drops `r` when it relays a record and still accepts every record that carries one (it copies a
  fixed field list; its check does not read unknown fields).
- A later version may widen the report (a higher `v`, longer fields, more entries): this version keeps what fits its
  rules and drops the rest; a record is never refused for its report.

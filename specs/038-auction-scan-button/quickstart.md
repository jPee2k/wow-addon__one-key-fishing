# Quickstart: The Scan Button on the Auction House

**Feature**: [spec.md](spec.md) | **Contract**: [contracts/scan-button.md](contracts/scan-button.md) | **Data**:
[data-model.md](data-model.md)

## Run

```text
npm run check
npm test
npm run dev      # package the working folder; /reload is enough (no new file)
```

## What the tests prove

| Test | Proves (spec) |
|---|---|
| `tests/ui/auction_scan_button_test.lua` | the button shows by default; the setting off hides it at once with the auction house open and at the next opening; on again shows it with its current text; Auctionator's prices hide it whatever the setting (FR-001, FR-002, FR-009) |
| same | a Shift drag moves it, saves the offset from the window's top right corner, re-anchors it to the window and starts no scan; a drag without Shift does not move it; a plain click scans, also right after a drag the game sent no click for; a Shift click without a drag does nothing; Shift counts at the press (let go before the mouse moves, the press still drags and scans nothing; held only after a plain press, it neither drags nor stops the scan); a hide mid-drag ends the drag and keeps the place (FR-005, FR-006, SC-003) |
| same | a saved offset places it at the next opening; a damaged value reads as the default; `ResetPosition` puts it back at once and with the auction house closed (FR-006, FR-007) |
| same | the tooltip has the Shift hint, and the reason too when a scan cannot start; a pointer resting on the button as a scan ends gets the tooltip, a frame lying over the button (the motion focus) keeps its own (FR-008) |
| `tests/ui/scan_buttons_test.lua` | the statistics window's scan button is unchanged with the setting off, and has no hint (FR-004) |
| `tests/ui/auction_page_test.lua` | the checkbox, the line (only with the checkbox off and no Auctionator), "Reset position"; both controls disabled with Auctionator's prices, the checkbox keeping its value, active again when they are off (FR-001, FR-003, FR-007, FR-009) |

## In game (`docs/checklists/auction-scan-button.md`)

1. Open the auction house: the button above the top right corner as in 1.9.0; hover: the Shift hint.
2. Untick the checkbox with the auction house open: the button hides; tick: it shows; the line comes and goes.
3. Shift-drag the button to the window's left: it moves, no scan starts, it is not left drawn pressed (V116); click it: it scans at the first click.
4. Close and reopen the auction house, `/reload`, another character: the same place.
5. "Reset position": back above the top right corner at once.
6. On a smaller screen or UI scale with a place near the edge: the button stays on the screen (V117).
7. With Auctionator's prices: the button hidden, the checkbox and "Reset position" grey; off again: active.

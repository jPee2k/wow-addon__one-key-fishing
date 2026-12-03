# Checklist: the simple batch

**Feature**: the "Fishing gear" page lists the items you have ("Your items", "Add all"), scrolls, greys an item whose
slot another one takes and names missing items; the fishing bonus is read the same way in every client language;
Alt+Click adds only items you have; a worn Wide-Brimmed Fishing Hat puts its lure on the pole; "Secret" Bait is a
lure; Safe for me hides the other faction's towns; shift-click puts an item's link into the chat or the auction
search ([specs/037-simple-batch](../../specs/037-simple-batch/spec.md)).

**Closes**: V99, V100, V101, V103; SC-001 in the author's client language; SC-002, SC-004, SC-005
([verification](../../specs/037-simple-batch/verification.md)). V102 and SC-003 wait for a hat (step 9, "later").

**Needs**: one character with Fishing, a fishing pole and at least one item with a Fishing bonus (a hat or boots), a
trinket with a "Use:" effect, an auction house, a weak mob; for step 6 a Horde and an Alliance character; about 40
minutes. Steps passed in earlier checklists (the gear swap, the lures of the bags, the best places' zones) are not
repeated.

## Setup

- [ ] `npm run install-addon` (or `npm run link` once), then **restart the game**: two files were added to the TOC
  (`GameData/LureHats.lua`, `GameData/TownFactions.lua`), and a `/reload` does not load them.
- [ ] Log in on the character with Fishing. Keep `/okf debug` at hand.

## Steps

1. **The bonus by item stat** (V99, V100; SC-001 in your client's language)
   - [ ] With a pole in the main hand: `/dump C_Item.GetItemStats(GetInventoryItemLink("player",16))` (60
     characters). The table holds `ITEM_MOD_FISHING_SHORT` with the pole's bonus. Pasted: ____
   - [ ] `/dump C_Item.GetItemStats("item:19972")` (39 characters; any fishing item's ID): the same key with its
     bonus, from an `item:<ID>` string. Pasted: ____
   - [ ] `/dump TOOLTIP_ITEM_STAT_SKILL_FISHING_INCREASE` (46 characters), then
     `/run for _,l in ipairs(C_TooltipInfo.GetInventoryItem("player",16).lines) do print(l.leftText) end` (98
     characters): one printed line is that text with the pole's bonus in place of `%1$d`. Pasted: ____
   - [ ] Options -> AddOns -> OneKeyFishing -> Fishing gear: the automatic pole line names the best pole with the bonus
     the game's tooltip shows.
2. **"Your items"** (SC-002, FR-001 to FR-005)
   - [ ] The list shows the poles and fishing items you carry or wear, each with "+N" and its slot; a plain hat or
     sword is not there.
   - [ ] **Add** on a fishing item moves it into **Extra fishing gear**; **Add** on a pole makes it the chosen pole.
   - [ ] **Add all** adds every other item but the poles; the status line says how many.
   - [ ] Equip or unequip an item, or move one into the bank: the list follows while the page is open.
   - [ ] The page fits the Settings window: both lists and the name box show without overlap.
3. **The gear list** (SC-004, FR-006 to FR-010)
   - [ ] Add more than 14 items (any equippable items with a bonus, or type names): the list scrolls, every item has
     its row, and **Remove** removes that one.
   - [ ] Add two head items (two hats with a bonus): the second row is grey and says "Slot taken by" the first.
     Remove the first: the second is in colour again. Turn fishing mode on with both listed: the first is worn.
   - [ ] Sell or bank a listed item, then turn fishing mode on: the chat line "Not in your bags: [item]" names it.
   - [ ] Open a bag addon (Baganator or similar) while the page is open, and Alt+Click a fishing item in it: it is
     added (the page redraws); Alt+Click it again: removed.
   - [ ] Alt+Click an item link in chat of a fishing item you do not have: "Not in your bags." and nothing added;
     its tooltip has no "Alt+Click to add" line.
4. **The slot path** (V101), out of combat, a trinket with a "Use:" effect worn in slot 13:
   - [ ] `/run local b=CreateFrame("Button","OKFT",UIParent,"SecureActionButtonTemplate") b:SetAttribute("type","item") b:SetAttribute("item","13") b:RegisterForClicks("AnyUp","AnyDown")`
     (176 characters), then `/click OKFT` (11 characters): the trinket's use fires and its cooldown starts.
     Noted: ____
5. **"Secret" Bait** (FR-018), only if you buy some
   - [ ] With no other lure in the bags and a bare pole, the indicator shows **Apply lure** with the bait's icon, and
     the key puts it on the pole.
6. **Hostile towns** (SC-005, FR-021 to FR-026), Best places, Hillsbrad Foothills (or Wetlands, Dustwallow Marsh,
   Ashenvale), on one character of each side
   - [ ] Safe for me on: the other side's town (Tarren Mill for the Alliance, Southshore for the Horde) is not listed
     under the zone; the own side's town is.
   - [ ] Safe for me off: the other side's town is listed in red, and its tooltip says "A town of the Horde" (or the
     Alliance).
   - [ ] The zone's gold per hour and catches are the same both ways.
7. **Shift-click** (V103, FR-027 to FR-030)
   - [ ] With the chat box open, shift-click an item in "What can be caught here", the catalog's list, the statistics'
     top catches and both lists of the Fishing gear page: its link goes into the chat box, and the row does nothing
     else (no catalog page opens).
   - [ ] At the auction house (the Buy tab, chat closed), shift-click an item in the catalog: its name goes into the
     search box.
   - [ ] With neither open: nothing happens.
   - [ ] Then a fight: put a raid marker on the mob from its unit menu and cast a spell. No "Interface action
     failed", and `/okf debug` has no blocked action. Noted: ____
8. **The report**
   - [ ] With the Wide-Brimmed Fishing Hat worn (if you have one), `/okf debug`'s lures section has the line `worn lure
     hat 259846: ready` (or `cooldown N s`).
9. **Later, with a Wide-Brimmed Fishing Hat** (V102, SC-003; stays open in the release, V102 accepted)
   - [ ] Wear it, fishing mode on, a bare pole: the indicator shows **Apply lure** with the hat's icon, and one key
     press puts its lure on the pole (+25 for 10 minutes).
   - [ ] 30 minutes of fishing: one press every 10 minutes renews the lure from the hat; no lure of the bags is used
     while the hat is ready, and one is used while it cools down.

## Results

- Date: ____
- Client language and build: ____
- Problems found: ____

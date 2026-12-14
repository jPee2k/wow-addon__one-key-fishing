# Checklist: Alt+Click for fishing gear can be turned off

**Feature**: a checkbox **Alt+Click items to add or remove fishing gear** on the **Fishing gear** settings page, on by
default, account-wide. Off: an Alt+Click on an item never changes the fishing gear, and the item tooltips, the minimap
tooltip, the page's hint and its message for an unknown name stop mentioning Alt+Click; the page's own **Add**,
**Add all**, **Remove** and typed names still work. On: only an Alt+click with the left mouse button counts. The
addon's two keys move from the shared "AddOns" group of the Keybindings window to their own group "OneKeyFishing"
([specs/039-gear-alt-click](../../specs/039-gear-alt-click/spec.md)).

**Closes**: SC-001 to SC-004, V124, V125 ([verification](../../specs/039-gear-alt-click/verification.md)).

**Needs**: one character with both keys bound before the update, a fishing pole and an item with a Fishing bonus in
the bags, a second character, a bag addon if one is installed, about 15 minutes.

## Setup

- [ ] `npm run install-addon` (or `npm run link` once), then **restart the game**: the key bindings file changed,
  which a `/reload` does not load.
- [ ] Log in on the character whose keys were bound on 1.10.0.

## Steps

1. **The Keybindings group** (FR-008, US4; V125)
   - [x] Open Options -> Keybindings: a group **OneKeyFishing** holds **Fishing action** and **Toggle fishing mode**
     with the keys bound before; the "AddOns" group holds nothing of the addon. 2026-12-14: the group with both
     rows, two keys each as bound on 1.10.0.
   - [x] Both keys work: the toggle key enters fishing mode, the action key casts. 2026-12-14: yes.
   - [ ] If **Character Specific Keybindings** is on for this character, its keys are kept too (or: not used).

2. **The settings hint** (FR-008)
   - [x] On the main **OneKeyFishing** settings page, the keys hint reads "Change them in Options -> Keybindings ->
     OneKeyFishing.". 2026-12-14: yes (English).

3. **Alt+left-click, the checkbox on** (FR-001, FR-003, US3; V124)
   - [x] The **Fishing gear** page shows the checkbox ticked under **Add an item**. 2026-12-14: yes, the hint below it
     and the name box not overlapping.
   - [x] Close the settings. Alt+left-click a fishing item in the bags: it is added (a chat line). Again: it is removed.
     2026-12-14: the pole: "Fishing pole set.", then "Fishing pole: automatic (best in bags)."; the tooltip read
     "OneKeyFishing: fishing gear (Alt+Click to remove)".
   - [x] Alt+right-click a listed item: nothing changes, no chat line. 2026-12-14: yes (V124 for a bag slot).

4. **The other click places** (FR-003; V124)
   - [x] On the character panel: Alt+left-click adds or removes; Alt+right-click does nothing. 2026-12-14: yes (V124
     for a character panel slot).
   - [x] An item link in chat: Alt+left-click on an item you have adds it (or "Not in your bags." for one you do not),
     also right after a right click on a bag item (the chat link is not asked for its button). 2026-12-14: yes.
   - [x] In a bag addon's window, if one is installed: Alt+left-click adds or removes. Alt+right-click does nothing
     when the addon uses the game's slot code, and acts as before when it passes the link alone. Addon and result:
     2026-12-14: Baganator; Alt+left-click works, Alt+right-click does nothing.

5. **The checkbox off** (FR-002, FR-005, FR-006, US1, US2)
   - [x] Untick the checkbox. Alt+left-click items in every place of steps 3 and 4: no change, no chat line.
     2026-12-14: yes.
   - [x] An item's tooltip reads "OneKeyFishing: fishing gear" for a listed item and nothing for a held one; the
     minimap button's tooltip has no Alt+Click line. 2026-12-14: yes.
   - [x] The page's hint reads "Add an item from Your items above, or type its name. Remove it with Remove in the
     list."; type an unknown name and press **Add**: "Item not found. Check the name.". 2026-12-14: yes, at once.
   - [x] At the game's default UI scale the whole page shows, the status line under the name box not cut off.
     2026-12-14: yes (English).

6. **The page without Alt+Click** (FR-007, US1)
   - [x] With the checkbox off, **Add** an item from **Your items** and **Remove** it from the list: both work.
     2026-12-14: Add on the pole chose it, **Use the best pole automatically** went back to automatic, Remove and Add
     of the boots worked (the page's buttons report in its status line, not in chat).
   - [x] `/reload`, then log in on a second character: the checkbox is still off. 2026-12-14: yes.

7. **Back on** (US1)
   - [x] Tick the checkbox: the texts mention Alt+Click again, and Alt+left-click adds an item at once. 2026-12-14:
     yes, the hint, the item tooltip and the minimap tooltip's line back, the click at once without a `/reload`.

## Results

- Date: 2026-12-14
- Client language: English
- Build: the working tree of branch `039-gear-alt-click` (version "dev")
- Problems found: none. V124 and V125 confirmed, both markers removed. Not checked: the keys of Character Specific
  Keybindings (step 1).

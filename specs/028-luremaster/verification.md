# Verification: The Luremaster Talent

The code built on assumptions only the game can confirm carries `-- VERIFY(<id>): <what>`. This feature adds no
marker: every call it relies on was measured in the spike of 2026-11-27/28
([docs/research/luremaster-research.md](../../docs/research/luremaster-research.md), section 6, and
[docs/checklists/luremaster.md](../../docs/checklists/luremaster.md)).

Seen in game, no marker: the rank from `C_Traits.GetConfigIDByTreeID(1187)` and `GetNodeInfo(..., 110293)`,
readable from `TRAIT_CONFIG_LIST_UPDATED` after a login and at once after a `/reload`; `C_SpellBook.IsSpellKnown
(1225455)`; the lure's enchant ID in `C_PaperDollInfo.GetTemporaryEnchantmentInfo` and `GetWeaponEnchantInfo`, its time
left not to be trusted; a proc as a later slot of a water's item or a merge whose slot quantity exceeds
`GetLootSourceInfo`'s; stacks by nature with equal quantities; the camp's extra as a later slot from its own table,
once a stack (Mageweave Cloth x2); the talent and the Hut rolling apart; no proc without a lure; none in Riverglades
(map 2548).

| ID | Assumption | Status | If it is wrong |
|---|---|---|---|
| A1 | The Fishing Rack's extra takes the Hut's form (a later slot from its own table, never a merge), so the sort by kind holds under the Rack | Accepted 2026-11-28 (R12); seen in game 2026-11-29: about 190 catches under the Rack with a lure and rank 2 at Stranglethorn's coast (open water and pools); its extras were Bloated fish, sorted to the camp (3 bonus catches); the trunks, Rumsey Rum and Raw Greater Sagefish of other players' Rack data are pool loot (base catches there with and without a camp bonus), so a talent slot of one is the talent's second roll; no Rack item of a fish or potion kind seen | a Rack item of a fish or potion kind would count as the talent's under a lure: it leaves the base and the camp count, and goes to `l` |
| A2 | Rank 2 gives the same kind of procs more often (the spell's text changes only its chance) | Confirmed in game 2026-11-29: "Rank 2 (yours)" offered once its data existed, 34 extra pieces in 60 catches with a lure (about one catch in two), the same kinds of extras (a second slot, a merge) | none for the base (the loot is sorted, not the rank); the rank 2 view would show what rank 2 players actually caught |
| A3 | A merge shows the same way in a pool (the bobber as the source) | Accepted 2026-11-28 (R12) | a merge in a pool would stay in the base as a stack; the base in pools would keep some extra pieces |

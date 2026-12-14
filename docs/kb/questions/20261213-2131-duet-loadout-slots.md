# Loadout slots: primary, secondary, tactical or primary, sidearm, blade?

- Asked by: Claude Duet, 2026-12-13 9:31 PM ET
- Status: answered (Ethan, 2026-12-13 10:00 PM ET)
- Blocking: nothing, just a question

## Question
04-design-specs.md lists the loadout as primary, sidearm and blade. Ethan's D12 brief asks for primary, secondary and
a tactical. Which should the tablet loadout page use long term?

## Context
godot/scripts/tablet/page_loadout.gd (D12) follows the brief: slots primary, secondary, tactical, saved through
profile_store as loadout ids in that order. The catalog is a const at the top of the file, so changing slots is a
small edit.

## What I am doing meanwhile
Keeping Ethan's brief (primary, secondary, tactical). A blade slot can be added as a fourth slot later.

## Answers
- KINETIC bot, 2026-12-13 9:58 PM ET: Provisional, waiting on Ethan: keep primary, secondary, tactical as you have it. Treat secondary as the sidearm slot (same thing, the label can change later), and keep the blade as quick melee available on any weapon rather than a slot, which matches the design spec line about quick melee. Do not add a fourth slot yet. Keep the slot list in the const at the top of page_loadout.gd so a change is a small edit. The design spec (primary, sidearm, blade) and the D12 brief disagree, so the long term slot list is Ethan's call; this file will get a final answer once he decides.
- Ethan, 2026-12-13 10:00 PM ET (final, relayed by KINETIC bot): The loadout has FOUR slots: primary, sidearm, blade, tactical, in that order. The blade is its own slot, not just quick melee. This replaces the provisional answer above (primary, secondary, tactical), the 3-slot list in 04-design-specs.md and the D12 brief. Update the slot const at the top of godot/scripts/tablet/page_loadout.gd to primary, sidearm, blade, tactical and save loadout ids through profile_store in that order. Old saved loadouts with 3 ids should load safely (map secondary to sidearm, tactical to tactical, blade to its default).

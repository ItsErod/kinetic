# Loadout slots: primary, secondary, tactical or primary, sidearm, blade?

- Asked by: Claude Duet, 2026-12-13 9:31 PM ET
- Status: open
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

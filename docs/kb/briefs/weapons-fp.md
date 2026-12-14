# First person weapon rebuild (w01 to w10)

Written Dec 14 2026, 8:40 AM ET by the KINETIC bot. Why: Ethan asked "What happened to making them like the concepts" after the Dec 14 box renders showed Strata's overnight guns and knife were box primitive greyboxes. These jobs rebuild every first person weapon part to match the locked concepts, each small enough for one worker session, each ending in a render-and-compare gate.

## Ethan's design changes (Dec 14 2026, 8:18 AM ET)

These override the concepts where they differ:

1. Carbine magazine: close to a standard M4 magazine. STANAG style curved 30 round box magazine, ribbed sides, flared base plate, classic M4 proportions and curve. New part: w03_carbine_magazine.
2. Sidearm optic: moved back to where the rear sight sits. Slide mounted optic at the rear of the slide in an RMR style cut, replacing the rear sight, with a low co-witness front sight. In w08_sidearm.

## Jobs

| Job | Part | LOD0 budget | Textures | Compare presets |
| --- | --- | --- | --- | --- |
| [w01_carbine_receiver](weapons/w01_carbine_receiver.md) | lower, upper, skeleton stock, grip | 14k | 4096 | carbine_side, carbine_fp |
| [w02_carbine_barrel_handguard](weapons/w02_carbine_barrel_handguard.md) | handguard with the red status strip, barrel, muzzle device | 9k | 4096 | carbine_side, carbine_fp |
| [w03_carbine_magazine](weapons/w03_carbine_magazine.md) | M4 STANAG magazine (Ethan's change) | 3k | 2048 | part_3q, carbine_side |
| [w04_carbine_holo_sight](weapons/w04_carbine_holo_sight.md) | holographic sight | 4k | 2048 | carbine_side, carbine_fp |
| [w05_carbine_reflex_optic](weapons/w05_carbine_reflex_optic.md) | alternate compact red dot | 2.5k | 2048 | part_3q, carbine_side |
| [w06_carbine_ammo_counter](weapons/w06_carbine_ammo_counter.md) | side ammo counter (diegetic HUD) | 1.5k | 2048 | carbine_fp, carbine_side |
| [w07_carbine_assembly_gate](weapons/w07_carbine_assembly_gate.md) | assembled carbine, totals, final gate, README for Duet | 35k total | | carbine_side, carbine_fp |
| [w08_sidearm](weapons/w08_sidearm.md) | compact polymer pistol, rear RMR style optic (Ethan's change) | 20k | 4096 | sidearm_side, part_3q |
| [w09_sidearm_spare_mag](weapons/w09_sidearm_spare_mag.md) | pistol spare magazine | 2k | 2048 | sidearm_mag, part_3q |
| [w10_combat_knife](weapons/w10_combat_knife.md) | combat knife | 12k | 2048 | knife_side, part_3q |

Carbine total (receiver + barrel + magazine + holo sight + ammo counter) is 31.5k, under the 35k FP carbine budget.

## Render-and-compare gate

[compare_render.py](weapons/compare_render.py) (staged on the Gaming PC at C:\Users\ethan\kinetic-refs\pipeline\blender\weapon-stage\, concepts at C:\Users\ethan\kinetic-refs\concept\) renders the exported GLBs from the concept's camera angle under the box studio light (neutral key and fill, red or blue rim) and saves a side by side PNG, concept crop left and render right. Each job grades a 7 item checklist against the concept plus Ethan's Dec 14 changes; any no, an over budget LOD0, a missing LOD or socket fails the job after 3 builds, and the side by side PNG is saved either way. Outputs live outside the repo in C:\Users\ethan\kinetic-refs\assets\models\weapons\<part>\. Scripts go in godot/tools/blender/weapons/.

## Where they are queued (Dec 14 2026)

- Claude Code: claude\queue.txt right after the player model jobs (pm07b_preview_gallery), so they start after pm01b to pm07b and the rl reload jobs once Claude's 5 hour limit resets at 11:32 AM ET.
- Astra: staged in astra\queue.txt right after rl08, so Astra runs them instead if Ethan tops up its credits first. Whichever worker claims a job first owns it (the .ok claim file), so nothing runs twice.
- Not for Strata or the Macs: the names start with w, never sm, so the watchdog leaves them alone.

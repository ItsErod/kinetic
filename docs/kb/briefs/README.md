# Briefs

Full text of every job the KINETIC bot loaded on Dec 13, 2026 at 9:50 PM ET. The job board (../03-job-board.md) lists status and priority.
The same text is what each worker's real queue contains. If a brief and the board disagree, the board wins.

- [claude.md](claude.md): c21 to c42, Claude Code on the PC
- [strata.md](strata.md): s13 to s29, the Gaming PC local model (briefs are short, each starts with the file it creates)
- [m1.md](m1.md): G032 to G045, M1 Pro (14B model, small files)
- [m5.md](m5.md): M5026 to M5055, M5 Pro
- [duet.md](duet.md): D21 to D36, Claude Duet

Standing rules for every job are in ../01-rules.md. Never use the em dash. No asset files in the repo.
- [tablet.md](tablet.md): the wrist tablet as the game shell (spec, page contract and every tablet job for Claude Code, Gaming PC, M1, M5 and Duet)

## Gaming PC worker (Strata) is models only (Dec 13 2026, 11:15 PM ET)

Briefs sm001 to sm048 are the Strata model queue (one Blender script per asset). Every other kind of brief goes to Astra, M1, M5 or Duet. See 01-rules.md, section Gaming PC worker.

## Lore and card answer briefs (Dec 14 2026, overnight pass)

Applies Ethan's card answers (story, maps, movement, look). Read [../lore/README.md](../lore/README.md) first. Job ids sm101 and up (Gaming PC), c110 to c133 (Astra, Claude), M5401 to M5423 (M5), G401 to G412 (M1), D51 to D56 (Duet). Statuses are in the last section of ../03-job-board.md.

- [lore-maps.md](lore-maps.md): map 01 (large indoor overcast 6v6), Rooftop Yard (held), camps, lighting presets, layout data
- [lore-strata-models.md](lore-strata-models.md): Strata level pieces, camp pieces, texture sets and decals (sm101 to sm136)
- [lore-environment-props.md](lore-environment-props.md): environmental storytelling props, signs, screens, Sato's stall, wiring
- [lore-characters-factions.md](lore-characters-factions.md): faction and character visual spec, gear variants, NPCs (feeds pm01 to pm07)
- [lore-copy-text.md](lore-copy-text.md): ARGUS lines, tablet logs, loading text, codex, tablet pages
- [lore-movement-gunplay.md](lore-movement-gunplay.md): Titanfall pace targets, momentum chain, wall climb, recoil and TTK, playtest

## Look follow-ups after dev.609 (KINETIC Art, Dec 14 2026)

- [a01_tablet_team_wiring.md](a01_tablet_team_wiring.md): call TabletTheme.set_team from the match and the ready room, retint live, probe shots per team
- [a02_team_color_sidebyside.md](a02_team_color_sidebyside.md): team color Set A versus Set B side by side in the ready room for Ethan's pick
- [a03_battle_wear_edge_paint.md](a03_battle_wear_edge_paint.md): medium battle wear and dull amber climb edge paint, CC0 only
- [a04_team_light_fixtures_and_signage.md](a04_team_light_fixtures_and_signage.md): mount the floating team light streaks in fixtures, recolor the green course sign

## Art in the build (KINETIC Art, Dec 14 2026, 12:50 PM ET, after Ethan's 12:24 PM verdict)

Player visible work only (Ethan, 12:22 PM): tool and tuner jobs are cut. Start with [i00_audit_and_queue.md](i00_audit_and_queue.md): what the audit found, status per target, cut or folded briefs, the recommended queue order and the proposed raised budgets.

- [i00_audit_and_queue.md](i00_audit_and_queue.md): audit, prerequisites (merge godot-duet, wire the unwired parts, fixed before and after shot list), queue order
- [i01_pbr_material_pass.md](i01_pbr_material_pass.md): A, PBR material library, surface tags, triplanar, decals, wet patches (code side)
- [i02_lighting_overhaul.md](i02_lighting_overhaul.md): B, SDFGI, volumetric fog, shafts, practicals, SSAO, SSIL, SSR, team bounce
- [i03_set_dressing_density.md](i03_set_dressing_density.md): C, prop catalog, safe scatter, missing prop scripts, prop list, coverage check
- [i04_weapons_in_hand.md](i04_weapons_in_hand.md): w01 to w10 in first person, assembled GLB contract, weapon switching, overlay lighting
- [i05_soldier_on_bots.md](i05_soldier_on_bots.md): real character model on bots, player body and FP arms, team mask shader
- [i06_hub_concept_rooms.md](i06_hub_concept_rooms.md): the concept rooms replace the arcade pieces (room table superseded by i08: four rooms)
- [i07_rooftop_dressing.md](i07_rooftop_dressing.md): Rooftop Yard builder, megastructures, roof dressing (DEFERRED until after the hub demo)
- [i08_hub_demo.md](i08_hub_demo.md): THE HUB DEMO (Ethan, 12:57 PM, wanted this week): demo definition and shot list, hub layout (range, armory, team locker, briefing room, yard), life (idle soldiers, course runners, technicians, drones), ambient sound, and the demo first queue that re-orders i00 to i07

Demo first (Dec 14 2026, 1:20 PM ET): follow i08 section 5 for the queue order. Arsenal: carbine, pistol, SMG and knife only. Soldiers: light tactical runners with small team coloured accents; always first person with the full body visible.

## Asset pipeline, numbers first (KINETIC Art, Dec 14 2026, 2:05 PM ET)

- [../specs/asset-pipeline-numbers-first.md](../specs/asset-pipeline-numbers-first.md): parts.json and ortho views for code-built models (SMG, carbine, pistol, knife, props), numeric clip checks (sprint at 9.4 m/s, k04 zipline), rig weight rules and pose test, Hunyuan3D characters, Hunyuan3D licence verdict (Canada is inside the Territory)
- [../specs/hunyuan3d-local-server.md](../specs/hunyuan3d-local-server.md): the local Hunyuan3D server (start, stop, status), the watchdog (fullscreen, games, RAM floor, GPU lock) and the multiview usage example

## a03_battle_wear_edge_paint: medium battle wear and dull amber edge paint on climbable surfaces

Written Dec 14 2026, 10:45 AM ET by KINETIC Art. Ethan's pick (round 9, Dec 14 2026, in 04-design-specs.md Look): medium battle-worn wear (scorch, chipped paint, debris near breaches) and subtle dull amber edge paint on climbable surfaces.
Branch: godot-port. Lane: Claude Code (heavy lane), split into a03a to a03e below; the PC edit lane may take a03d alone. Texture downloads run on the Gaming PC. Whoever claims first owns each step.
Depends on: the dev.609 look (AgX exposure 1.5, contrast 1.18, saturation 0.72, cool grey fog, median luma 0.324). Rooftop Yard parts depend on godot/scripts/maps/rooftop_yard_builder.gd (c133); until it exists, wire the hub and leave a one-line hook note for c133.

### Scope

- Rooftop Yard (map 02) as soon as its builder exists, and the hub pieces that survive the switch to the concept rooms (floor, perimeter walls, the firing range, the parkour course blocks). The arcade hub pieces (jump pads, updraft fans, crumble platforms, boost rings, data shards) are being replaced: do not dress them.
- Wear stays medium: readable forms first, wear second. Walk lanes and the tops of parkour surfaces stay clean enough to read at speed (render-photoreal-4k.md section 9).

### Steps

- a03a CC0 texture and decal sources (Gaming PC, no repo files except a manifest):
  - Download CC0 sets from ambientCG and Poly Haven only, at 2K (4K only for the five hero sets in render-photoreal-4k.md section 10): painted metal chipped (for example ambientCG PaintedMetal 0xx), concrete damaged and scorched, rust, plus decal sources for scorch and blast marks, chipped paint edges, bullet scars, cracks and small rubble. Pick by eye against docs/kb/concept/ (arena and material_swatches) and the dev.609 shots.
  - Save to C:\Users\ethan\kinetic-refs\assets\textures\cc0\<set>\ and reach them in game through the git-ignored res://assets/local/textures/ junction (assets/local/ is in godot/.gitignore). Never under a tracked path, never committed. Shipping inside exported builds is fine.
  - Record every asset in godot/assets/textures/cc0/MANIFEST.txt (text, committed): set name, source site, exact URL, license (must read CC0), download date, resolution. Add the same rows to godot/CREDITS.md. Anything that is not CC0 is rejected, even if free.
  - Debris props (rubble chunks, broken panels, rebar): CC0 models from Poly Haven only, or simple Blender scripts through run-blender.ps1 into C:\Users\ethan\kinetic-refs\assets\models\debris\ (git-ignored). Budget: standard props 3k to 8k tris, small rubble pieces under 1k, LOD1 50 percent, LOD2 15 percent, merged with MultiMesh (render-photoreal-4k.md section 11).
- a03b NEW godot/scripts/visual/battle_wear.gd (one part, joins group "battle_wear"): places scorch and blast decals, chipped paint decals on door frames, wall bases and pillar corners, bullet scars on cover faces, and debris clusters (MultiMesh) around breaches. A breach is any node in group "breach" or a damaged door frame; if none exist, around door openings and broken wall panels. Density preset "medium" (Ethan's pick) with low and high for later tuning. Every number in tuning.gd under BATTLE_WEAR_*. Keep decals off walk-lane centres and off the top faces of vault and mantle obstacles. Decal caps: at most 96 visible (Competitive 48), distance_fade_begin 25 m, length 10 m. Loads textures behind ResourceLoader.exists with a procedural fallback (darkened albedo and a noise mask) so a fresh clone runs. Extend decal_grime.gd only if it is clearly simpler than a new part; do not duplicate it.
- a03c NEW godot/scripts/visual/climb_edge_paint.gd (joins group "climb_edge_paint"): adds a thin painted strip, 5 to 8 cm, along climbable edges:
  - mantle and vault edges: top front edges of StaticBody3D obstacles whose top sits in the vault range (Tuning.VAULT_MIN_HEIGHT 0.5 to VAULT_MAX_HEIGHT 1.15 m) or the mantle range (MANTLE_LOW 1.15 to MANTLE_HIGH 2.2 m) above the floor;
  - wall-run walls: one thin horizontal band along walls in group "wallrun" at about hand height, only where it helps reading; ledge-hang lips get the edge too.
  - Material: dull amber paint, base albedo around #8A6A3A to #B07A38 (palette dull amber), HSV saturation at most 0.45 and value at most 0.70, roughness 0.75 to 0.85, metallic 0, emission OFF, chipped and dirty using the edge wear (B) channel of the mask map or a CC0 chipped paint mask, so it reads as old paint, never as light. No OmniLight, no glow.
  - Replaces the emissive wall strips: godot/scripts/world/wallrun_strip_marker.gd (emissive edge strips, energy 2.5, currently unreferenced) is retired by this job: delete it or turn it into a thin wrapper that calls climb_edge_paint. Do not add new emissive strips anywhere (04-design-specs.md: no emissive strips on walls).
- a03d godot/scripts/tuning.gd: BATTLE_WEAR_* and CLIMB_EDGE_* constants (density presets, strip width, colors, decal caps).
- a03e Wiring: the integrator adds both parts to main.gd PARTS (hub) and, when c133's rooftop_yard_builder.gd exists, instances them there. If the integrator is not available, a03 leaves a note in docs/kb/inbox for the integrator instead of editing main.gd.

### Files

May touch: new battle_wear.gd, new climb_edge_paint.gd (+ .uid), tuning.gd (new consts only), godot/assets/textures/cc0/MANIFEST.txt, godot/CREDITS.md, wallrun_strip_marker.gd (retire), decal_grime.gd (only if extended instead of a new part), new tests under godot/tests/unit/, main.gd PARTS only through the integrator.
Must not touch: anim_controller.gd, player and movement code, tablet files, team color constants, lighting_pass.gd and the fog or tonemap settings (dev.609 look is locked), hub arcade pieces, any .tscn, project.godot.

### Acceptance

1. Headless --check-only and the PC pre-commit gate (parse plus neon lint) pass. git status shows no image, model or texture file staged; dummies.glb still ignored.
2. MANIFEST.txt and CREDITS.md list every downloaded asset with URL and CC0 license.
3. A test checks that every edge paint material has emission disabled, saturation at most 0.45 and value at most 0.70, and that battle_wear stays under the decal cap.
4. Before and after screenshots from the built dev EXE only (hidden, muted, background priority, GPU lock held), the same probe views: hub route shots (s4 to s7 equivalents) and, if the builder exists, a Rooftop Yard probe set. Before = the build before a03 merges (dev.609 shots in /workspace/kinetic-review/grim-v1/ count for the hub). Copy to the box at /workspace/kinetic-review/look-a03/ as dev<N>-<shot>.png.
5. Brightness gate on the after shots: median luma 0.30 to 0.40 and no shot failing the C22 floor. Neon gate: neon_px_pct 0 on every shot, and the amber edges must not bloom (check a close shot of one mantle edge: no halo).
6. Perf: no regression over 10 percent in the probe frame time; decals within the caps in render-photoreal-4k.md section 8.

## Standing rules for this job (all four a-briefs)

- Follow docs/kb/01-rules.md. Never use the em dash character anywhere (code, comments, strings, docs, commit messages). Plain ASCII.
- Everything on Ethan's PC runs hidden at background (below normal) priority: no visible window, no focus steal, no mouse grab or confine.
- Never open the Godot editor or the engine to look at the game. Headless Godot only for import, --check-only and the export build. Looking at the game means the built dev EXE launched hidden and muted (-- --quiet --probe --probe-out=<dir>), nothing else.
- GPU work (EXE probe runs, Blender, texture bakes) takes the GPU lock first: C:\Users\ethan\kinetic-refs\pipeline\gpu-lock.ps1 (it writes C:\Users\ethan\kinetic-refs\gpu-busy.flag). Release it when done, also on failure.
- Blender only through C:\Users\ethan\kinetic-refs\pipeline\blender\run-blender.ps1 (background). Never blender.exe directly.
- No third-party asset files in the repo (no PNG, JPG, EXR, GLB, GLTF, FBX, BLEND). CC0 only. dummies.glb stays git-ignored and out of every shot used for art review.
- Never touch godot/scripts/game/anim_controller.gd (Claude Duet owns it). Do not edit .tscn files, project.godot, autoloads or main.gd PARTS unless the brief says so (the integrator owns them).
- No secrets in files or logs. No force-push. Commit message starts with the job id.
- Screenshots: copy every acceptance shot to the box review folder named in the brief (the KINETIC Pipeline bot syncs PC probe output to /workspace/kinetic-review/). Name shots dev<N>-<shot>.png so before and after pair up.

## Scope note (Dec 14 2026, 12:50 PM ET)

Dec 14 12:50 PM: now delivered through i01e (decal_scatter.gd, scorch and amber edge strips) and i03 (debris near breaches); keep this brief as the numbers source.

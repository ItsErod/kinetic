## a04_team_light_fixtures_and_signage: mount the team light streaks in real fixtures, recolor the green course sign

Written Dec 14 2026, 10:50 AM ET by KINETIC Art, from the lead's review of dev.609 (shots s5 and s7 in /workspace/kinetic-review/grim-v1/).
Branch: godot-port. Lane: PC edit lane, one file per step (a04a to a04d); a04a's new file may go to Claude Code (heavy lane). Whoever claims first owns each step.
Depends on: nothing. Rule source: render-photoreal-4k.md section 8 light rule 1 ("every light has a physical fixture") and section 0.1 (no neon tubes), 04-design-specs.md Look.

### What is wrong in dev.609

1. The long red and blue streaks in s5 and s7 float in the sky with no fixture and read as neon tubes. Source: godot/scripts/hub/lighting_pass.gd _team_side(): for each side it calls _strip(Vector3(0.25, 0.25, 90), Vector3(x, 6.0, 0), color, Tuning.LIGHT_NEON_EMISSION) (one 90 m emissive box at 6 m, emission 5.0) plus a floor-flush emissive guide line, at x = +/- Tuning.LIGHT_TEAM_X (24 m), with four OmniLight3D per side.
2. The in-world "PARKOUR COURSE / LAST / BEST" Label3D is bright green: godot/scripts/hub/parkour_course.gd FINISH_COLOR Color(0.2, 1.0, 0.4) used as the label modulate (unshaded billboard, so it glows), and also for the finish pad edge strips and arrow (emissive, Tuning.COURSE_ARROW_GLOW). Green is not a team color.
3. Found while reading (fix in a04d): godot/scripts/hub/hub_ziplines.gd ARROW_COLOR Color(0.1, 0.9, 1.0) is emissive cyan, a direct no-neon violation.
4. Gate gap: kinetic_gates.py neon_pixel_share only counts cyan (165 to 200 deg) and magenta or purple (260 to 340 deg) pixels, so saturated green passes the 0 percent neon gate. This brief adds its own green check (acceptance 4); the lead decides whether to widen the gate.

### Scope

Rooftop Yard and the hub pieces that survive the switch to the concept rooms (team lights, the firing range, the parkour course and its sign). The arcade hub pieces are being replaced by the concept rooms: no greybox polish, no new dressing on jump pads, updraft fans, crumble platforms, boost rings or data shards.

### Steps

- a04a NEW godot/scripts/visual/team_light_fixtures.gd (static helpers plus an optional part, joins group "team_light_fixtures"):
  - `static func linear_fixture(color: Color, length: float) -> Node3D`: a steel housing (dark stained steel, roughness 0.6) 1.2 to 2.4 m long with a recessed diffuser face in the team color, end caps and two hanger brackets or wall cleats. Diffuser emission energy at most 2.0 (well below the 5.0 used today), no glow spill beyond the housing. 600 to 4k tris per fixture (render-photoreal-4k.md section 11, practical light fixtures).
  - `static func recessed_channel(color: Color, length: float) -> Node3D`: a channel cut into a wall or parapet face (a dark recess box with a lip) with the diffuser set back 4 cm so it reads as built in.
  - `static func gantry(length: float, height: float) -> Node3D`: a simple steel I-beam on posts every 12 m with base plates, for places with no wall to mount on.
  - Mounting rule: raycast from the light position toward the nearest structure (perimeter wall, pillar, parapet, HVAC block, crane) within 8 m and mount there (wall cleats or recessed channel). Only if nothing is in range, build a gantry. Nothing hangs in the air.
  - Each fixture may own one OmniLight3D or SpotLight3D placed just under its diffuser (team key light per section 8 rule 2: energy 4, range 14, shadows off, distance_fade on, shadow decision in a comment). Team red and blue only, from the existing constants (do not pick a canon pair, that is a02).
- a04b godot/scripts/hub/lighting_pass.gd: in _team_side() replace the 90 m _strip beam with a row of TeamLightFixtures fixtures (one every 12 m along z from -36 to 36, which is where the four omnis already are; move the omnis into the fixtures). Replace the floor emissive guide line with a non-emissive painted floor stripe in the team color (roughness 0.8, emission off) or remove it. Rename Tuning use LIGHT_NEON_EMISSION to a new LIGHT_TEAM_FIXTURE_EMISSION (2.0) and fix the stale header comment ("rainy neon dusk", "team neon", the "Magenta and cyan accents" comment). Keep the team_light_rig early return.
- a04c godot/scripts/hub/parkour_course.gd: the label becomes a painted stencil: modulate warm off-white Color(0.85, 0.83, 0.78) (or dull amber #B07A38 if the off-white is unreadable in fog), shaded = true so it takes scene light (non-emissive), dark outline, no billboard glow; mount it on a backing plate (a steel or concrete sign board) at the course start instead of floating. FINISH_COLOR becomes a neutral painted marking (warm white or dull amber, emission off or at most 0.5 for the arrow). Every new number in tuning.gd.
- a04d godot/scripts/hub/hub_ziplines.gd: ARROW_COLOR becomes warm white or dull amber, emission at most 0.5. Nothing else (the ziplines themselves are out of scope).
- Rooftop Yard: when godot/scripts/maps/rooftop_yard_builder.gd (c133) exists, its team lights must come from team_light_fixtures.gd (mounted on parapets, HVAC blocks and the crane). If it does not exist yet, add one line to the c133 brief through a kb inbox note, do not create the builder here.

### Files

May touch: new team_light_fixtures.gd (+ .uid), lighting_pass.gd, parkour_course.gd, hub_ziplines.gd, tuning.gd (new LIGHT_TEAM_FIXTURE_* and COURSE_SIGN_* consts, LIGHT_NEON_EMISSION may be removed once unused), new godot/tests/unit/test_team_light_fixtures.gd.
Must not touch: anim_controller.gd, team_light_rig.gd and area_lights.gd (other lanes), neon_signs.gd and hub_builder.gd (PC001 to PC004 and D61 retire them), team color constants, fog and tonemap settings (dev.609 look is locked), the arcade hub pieces, any .tscn, project.godot, main.gd.

### Acceptance

1. Headless --check-only and the PC pre-commit gate (parse plus neon lint) pass. No emissive mesh in lighting_pass.gd is longer than 2.4 m; every OmniLight3D and SpotLight3D it builds sits inside a fixture node (test_team_light_fixtures.gd checks both).
2. Before and after screenshots from the built dev EXE only (hidden, muted, background priority, GPU lock held) at the dev.609 probe views s5 and s7: before = /workspace/kinetic-review/grim-v1/dev609-s5.jpg and dev609-s7.jpg, after = the same probe route on the new build. Copy to the box at /workspace/kinetic-review/look-a04/ as dev<N>-s5.png and dev<N>-s7.png, plus a close shot of one fixture and of the course sign if the probe route allows (add a probe point only if cheap).
3. Neon gate: neon_px_pct 0 on s4 to s7. Brightness gate: median luma 0.30 to 0.40.
4. Green check (gate gap above): on the after shots, the share of pixels with hue 90 to 160 deg, saturation 140 or more and value 140 or more (PIL HSV, 0 to 255) is 0, and no Color literal with a green hue above 0.35 saturation is left in parkour_course.gd or hub_ziplines.gd. Put the numbers in the commit message.
5. Visual read (KINETIC Art reviews the shots): the red and blue read as practical lights mounted on structure, not as floating tubes; the course sign reads as paint.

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

Dec 14 12:50 PM: i02d practical_fixtures.gd builds on this brief; keep it as the numbers source and the sign recolor step.

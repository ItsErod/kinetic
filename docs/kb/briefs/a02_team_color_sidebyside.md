## a02_team_color_sidebyside: show both candidate team color sets so Ethan can pick canon

Written Dec 14 2026, 10:45 AM ET by KINETIC Art. Ethan priority: P1 look. Decision pending in 05-decisions.md ("Team colors: still undecided") and 04-design-specs.md.
Branch: godot-port. Lane: Claude Code (heavy lane, one new file plus two one-line hooks) or the PC edit lane as a02a to a02c. Whoever claims first owns it.
Depends on: nothing. a01 is not required, but if a01 has landed the tablet swatch also uses TabletTeamTint.

### The two candidates

| Set | Red | Blue | Where it is today |
| --- | --- | --- | --- |
| A | #E3262E | #2E7DFF | the specs (render-photoreal-4k.md, player-model.md, textures.md tx08), duet_materials.gd TEAM_RED and TEAM_BLUE |
| B | #ff2a3a | #2a7bff | the code: team_manager.gd COLOR_RED and COLOR_BLUE, soldier_team_fx.gd FX_*, viewmodel_arms.gd, bot_agent.gd, team_light_rig.gd |

Neither is canon. This job builds the comparison and the screenshots only. It must not change any existing team color constant.

### Mechanism (removable in one commit)

All comparison code lives in ONE new file, godot/scripts/debug/team_color_compare.gd, so removal after Ethan picks is: delete the file, delete its two hook lines.

- a02a NEW godot/scripts/debug/team_color_compare.gd (extends Node3D, joins group "team_color_compare"):
  - `const SETS := {"A": {"red": Color("#E3262E"), "blue": Color("#2E7DFF")}, "B": {"red": Color("#ff2a3a"), "blue": Color("#2a7bff")}}`.
  - Builds a comparison wall in the ready room, beside the tablet view and inside the camera's default framing: two bays side by side labelled "SET A" and "SET B" (Label3D, painted stencil look, warm off-white Color(0.85, 0.83, 0.78), no emission). Each bay shows, for its red and its blue:
    1. Light: a practical fixture (a small steel housing box with a recessed emissive face, 0.6 by 0.15 m, emission energy at most 2.0) plus a SpotLight3D in the set color aimed at a matte grey concrete patch below it, energy and range from render-photoreal-4k.md section 8 rule 2 (energy 4, range 14 scaled down to 3 for the small bay), shadows off, distance_fade on, shadow decision in a comment. Every light has its fixture.
    2. Tablet: a flat tablet-sized panel (16:10, 0.32 m wide) drawn like a tablet page (dark PANEL fill, thin 2 px accent border, a selected row bar) in that color. Unshaded is fine; no glow.
    3. Player swatch: a capsule mannequin in the soldier's dark armor material with the team strip and visor accent painted in the set color (use DuetMaterials.make("team_band", ...) style materials with the color passed in, or a local StandardMaterial3D copy; do not edit duet_materials.gd).
  - Shown only when `Tuning.DEBUG_TEAM_COLOR_COMPARE` is true OR the command line has `--team-color-compare`. Default for the next dev build: on (so Ethan sees it without flags), one constant to flip off.
  - A key toggle for Ethan's own playtest: F9 shows or hides the wall (InputMap action "debug_team_colors", added in code like tablet_ui.ensure_input_actions does). No mouse capture.
- a02b godot/scripts/tuning.gd: add `const DEBUG_TEAM_COLOR_COMPARE := true` with a comment "a02, remove after Ethan picks the team colors".
- a02c godot/scripts/flow/ready_room.gd: one hook in _ready after _build_lights: if the compare script exists (ResourceLoader.exists) and is enabled, add it as a child. If a01 is mid-edit on ready_room.gd, queue a02c after a01e (same file).
- Probe: in the same new file, a static helper the probe can call; add to godot/scripts/debug/probe_mode.gd an option `--probe-team-colors` that enters the ready room, frames the wall (fixed camera transform written in team_color_compare.gd as SHOT_CAMERA), and saves `teamcolors_wall.png`, then a close shot of each bay `teamcolors_setA.png` and `teamcolors_setB.png` with the identical camera offset so they pair up. If a01f is mid-edit on probe_mode.gd, queue after it.

### Files

May touch: new team_color_compare.gd (+ .uid), tuning.gd (one const), ready_room.gd (one hook), probe_mode.gd (one option), new godot/tests/unit/test_team_color_compare.gd.
Must not touch: anim_controller.gd, team_manager.gd, soldier_team_fx.gd, viewmodel_arms.gd, bot_agent.gd, team_light_rig.gd, duet_materials.gd, tablet_theme.gd, page_*.gd, any .tscn, project.godot, main.gd.

### Acceptance

1. Headless --check-only and the PC pre-commit gate (parse plus neon lint) pass. The only saturated colors added are the four candidate hexes; the stencil labels are neutral.
2. test_team_color_compare.gd: SETS has exactly A and B with the four hexes above; with the flag off the node builds nothing; every SpotLight3D it builds has a fixture mesh as its parent or sibling.
3. Paired screenshots from the built dev EXE only, hidden and muted at background priority, GPU lock held: teamcolors_wall.png, teamcolors_setA.png, teamcolors_setB.png. Same camera offset, same exposure. Copy them to the box at /workspace/kinetic-review/look-a02/ as dev<N>-teamcolors_*.png.
4. Brightness gate on the three shots: median luma 0.30 to 0.40. Neon gate: neon_px_pct 0.
5. The commit message says how to remove it: "remove team_color_compare.gd, its hook in ready_room.gd, its probe option and Tuning.DEBUG_TEAM_COLOR_COMPARE".

### After Ethan picks (not part of this job)

Follow-up a05_team_palette (to be briefed once he picks): one godot/scripts/visual/team_palette.gd with the canon pair, every scattered const above reads from it, and this comparison is deleted. The tablet UI accents in tablet_theme.gd stay slightly lifted versions of the canon pair for readability.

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

KEEP after the Dec 14 12:22 PM refocus: the side by side wall is a player visible pick for Ethan, not a tool. Queue after a01 on shared files.

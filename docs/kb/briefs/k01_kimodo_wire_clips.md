## k01_kimodo_wire_clips: wire the Kimodo retargeted clips into the animation controller

Ethan priority: P1 animations
Main file: `godot/scripts/game/anim_controller.gd`
Lane: PC edit lane (small diff in an existing file). If the PC edit lane is busy, Claude Duet's lane may take it; it needs no new files.
Depends on: nothing (the clip files are local, the loader already skips missing files)

Context. Round 3 of the Kimodo work retargeted 18 clips onto the 19 bone player rig (soldier_body.gd BONES, rest identity, faces -Z). The files are on the gaming PC in
`C:\Users\ethan\kinetic-refs\assets\anims\kimodo\godot\glb\*.glb` (see README.txt next to them). They are generated data and are NEVER committed (godot/.gitignore ignores *.glb).
They were checked headless through this file's own loader (_gltf_scene, _animation_from, retarget): 19 rotation tracks plus the Hips position track on every clip.

Step 0 (not code). From the checkout run `powershell -File C:\Users\ethan\kinetic-refs\assets\anims\kimodo\godot\sync-clips.ps1 -Godot <checkout>\godot`.
That copies the glb files into `res://assets/local/anims/` (the existing external_dir). Do not git add them.

1. State clips need no code. These seven replace the code clips by file name as soon as they are synced:
   walk, sprint, slide, wallrun_left, wallrun_right, mantle, vault. Confirm `external_loaded` lists them.
2. Extra clips. Add to anim_controller.gd:
   - `const EXTRA_CLIPS: Array[String] = ["run", "run_start", "run_stop", "walk_strafe_left", "walk_strafe_right", "walk_backpedal", "wall_climb", "tablet_raise", "slide_low_full", "wallrun_left_full", "wallrun_right_full"]`
   - `const EXTRA_LOOPING: Array[String] = ["run", "walk_strafe_left", "walk_strafe_right", "walk_backpedal"]`
   - In _load_one use `s in AnimClips.LOOPING or s in EXTRA_LOOPING` for the loop mode.
   - In load_external_clips, after the STATES loop, load every EXTRA_CLIPS name with _load_one and add it to the same AnimationLibrary (do not touch the state machine, do not call _build_machine for them), and append the name to external_loaded.
   - Add `func has_clip(n: String) -> bool` and `func get_clip(n: String) -> Animation` (null when absent) so other code can read them. tablet_raise is a full body clip: its consumer (the wrist tablet) should use only the LeftShoulder, LeftUpperArm, LeftLowerArm and LeftHand tracks.
3. Durations. The generated one shots are much longer than the coded ones (mantle 3.13 s, vault 3.80 s against LEN 0.36). For states in external_loaded that are not in AnimClips.LOOPING, set the playback rate in _apply_rates to clip_length(s) / AnimTuning.LEN[s], clamped to 0.5 to 8.0, so the move still takes the designed time. For looping states that came from a file, except walk and sprint (step 4 sets those), multiply the existing cycle rate by clip_length(s) / AnimTuning.LEN[s] so the cadence stays the designed one. Leave code clips (not in external_loaded) exactly as they are.

4. Cadence (locomotion playback rate). Decided by the lead, Dec 14 2026. Applies only when the clip came from a file; with no files synced the code clips keep the current cycle_rate path exactly.
   - Authored clip speeds (root travel of the steady loop): walk 1.5 m/s, run 2.3 m/s, sprint 4.0 m/s (Dec 14 2026: the sprint feet match the ground best at about 3.8 m/s, so 4.0 instead of the 4.34 root speed; sprint_fast dropped, 1.6x cap kept). Add to anim_tuning.gd: `const CLIP_SPEED := {"walk": 1.5, "run": 2.3, "sprint": 4.0}`.
   - Rate rule: each locomotion clip plays at `clampf(speed / CLIP_SPEED[clip], AnimTuning.CYCLE_RATE_MIN, AnimTuning.CYCLE_RATE_MAX)`, where speed is the horizontal ground speed from inputs (0.55 to 1.6, so the max is 1.6x). This replaces the step 3 multiply for walk, run and sprint, so the feet match the ground instead of the designed cycle time.
   - Blend by speed, no hard switch. In the walk state (speed 0.4 to SPRINT_SPEED_MIN 6.4) the clip is a speed driven mix: walk to run weight goes 0 to 1 between 1.5 and 2.3 m/s, run to sprint weight goes 0 to 1 between 2.3 and 4.0 m/s (the authored speeds), linear, clamped. Each clip keeps its own rate from the rule above. Above 4.0 m/s the walk state plays only sprint, so the walk to sprint state change at 6.4 m/s is seamless (same clip, same rate). The sprint state plays the sprint clip at the same rule.
   - How: rebuild only the walk state's blend tree when run and sprint are loaded (this is the one state machine change in this job). Suggested: an AnimationNodeBlendSpace1D with sync on, points walk 1.5, run 2.3, sprint 4.0, each point a small blend tree with its own TimeScale; set blend_position to clampf(speed, 1.5, 4.0) and each TimeScale from the rate rule every update. If run or sprint is missing, fall back to the walk clip alone at the rate rule.
   - Add two static helpers so the test can check the numbers without a scene: `static func loco_weights(speed: float) -> Dictionary` (clip name to weight, weights sum to 1) and `static func loco_rate(clip: String, speed: float) -> float`.
   - Known limit, report only: at 9.4 m/s the sprint clip is clamped at 1.6x, so it covers 7.36 m/s and the feet slip about 22 percent. Do not raise the clamp.

   Cadence acceptance (put these as asserts in tests/duet/test_anim_controller.gd, tolerance 0.01):
   - 1.0 m/s: walk weight 1.0, walk rate 0.667.
   - 1.9 m/s: walk 0.5 and run 0.5; walk rate 1.267, run rate 0.826.
   - 2.3 m/s: run weight 1.0, run rate 1.0.
   - 3.45 m/s: run 0.5 and sprint 0.5; run rate 1.5, sprint rate 0.75.
   - 4.6 m/s (tuning.gd WALK_SPEED): walk state, sprint weight 1.0, sprint rate 1.15.
   - 6.4 m/s: sprint state, sprint rate 1.391, and the walk state at 6.39 m/s gives the same clip and rate (no pop at the switch).
   - 9.4 m/s (tuning.gd SPRINT_SPEED): sprint state, sprint rate 1.6 (clamped; unclamped would be 2.043).
   - Clamp holds: loco_rate never returns above 1.6 or below 0.55 for any clip at speeds 0 to 20 m/s; run at 4.6 m/s returns 1.6, walk at 0.5 m/s returns 0.55.
   - With no clips synced, cycle_rate("walk", 4.6) and cycle_rate("sprint", 9.4) return what they return today.

Report only, do not fix: the clips were generated at natural speed (walk about 1.5 m/s, run 2.3, sprint 4.6) while tuning.gd has WALK_SPEED 4.6 and SPRINT_SPEED 9.4, so cycle_rate will clamp at CYCLE_RATE_MAX and feet will skate at full speed. Put the numbers in the commit message. The cadence is decided (Dec 14 2026) and is part of this job: see step 4.

Acceptance:
- The merge gate passes with and without the clips synced (the loader must keep working when the folder is empty).
- tests/duet/test_anim_controller.gd still passes; add two small asserts if cheap: has_clip("tablet_raise") is false with no files, and EXTRA_CLIPS has 11 names.
- Headless only, never the Godot editor: `Godot --headless --path <checkout>\godot --script <kimodo folder>\kimodo_validate.gd -- <kimodo folder>` prints SUMMARY fails=0.

RULES FOR THIS JOB: follow docs/kb/01-rules.md. Edit only anim_controller.gd, anim_tuning.gd (the CLIP_SPEED constant only) and the test. Smallest possible change. No asset files in the repo. Never use the em dash character. Plain ASCII. Commit message starts with k01.

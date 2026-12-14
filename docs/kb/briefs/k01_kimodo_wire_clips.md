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
3. Durations. The generated one shots are much longer than the coded ones (mantle 3.13 s, vault 3.80 s against LEN 0.36). For states in external_loaded that are not in AnimClips.LOOPING, set the playback rate in _apply_rates to clip_length(s) / AnimTuning.LEN[s], clamped to 0.5 to 8.0, so the move still takes the designed time. For looping states that came from a file multiply the existing cycle rate by clip_length(s) / AnimTuning.LEN[s] so the cadence stays the designed one. Leave code clips (not in external_loaded) exactly as they are.

Report only, do not fix: the clips were generated at natural speed (walk about 1.5 m/s, run 2.3, sprint 4.6) while tuning.gd has WALK_SPEED 4.6 and SPRINT_SPEED 9.4, so cycle_rate will clamp at CYCLE_RATE_MAX and feet will skate at full speed. Put the numbers in the commit message. The cadence is decided (Dec 14 2026): step cadence scales with ground speed, capped at 1.6x; a follow-up job applies it.

Acceptance:
- The merge gate passes with and without the clips synced (the loader must keep working when the folder is empty).
- tests/duet/test_anim_controller.gd still passes; add two small asserts if cheap: has_clip("tablet_raise") is false with no files, and EXTRA_CLIPS has 11 names.
- Headless only, never the Godot editor: `Godot --headless --path <checkout>\godot --script <kimodo folder>\kimodo_validate.gd -- <kimodo folder>` prints SUMMARY fails=0.

RULES FOR THIS JOB: follow docs/kb/01-rules.md. Edit only anim_controller.gd (and its test). Smallest possible change. No asset files in the repo. Never use the em dash character. Plain ASCII. Commit message starts with k01.

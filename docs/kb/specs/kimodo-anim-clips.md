# Kimodo animation clips (round 1 and round 2)

Status: generated Dec 14, 2026 with NVIDIA Kimodo (Kimodo-SOMA-RP-v1.2, text encoder Llama 3 8B Instruct, commercial licence OK). Generated motion data is NOT in the repo. It lives in `C:\Users\ethan\kinetic-refs\assets\anims\kimodo\` on the gaming PC.

## Output paths (gaming PC)
- Round 1, all 16 clips (npz, bvh, raw glb): `kinetic-refs\assets\anims\kimodo\`
- Round 2 best clips and variants: `kinetic-refs\assets\anims\kimodo\round2\` (`variants\` holds the runners up)
- Contact sheets: `round2\contact_sheet_round1_q.jpg`, `contact_sheet_round2_q.jpg`, `contact_sheet_round2_side.jpg`
- Tools: `kinetic-tools\kimodo\ps1\` (k2.py generation with cached text embeddings and constraints, bvh_preview.py fixed preview renderer)

## Grades
Honest grades from stick figure previews, joint metrics and Blender box figure renders. No wall, ledge or gun exists in the scenes.

| Clip | Grade | Notes |
|---|---|---|
| walk_forward, walk_strafe_left, walk_strafe_right, walk_backpedal | Usable | Foot skate while planted is 0.02 to 0.04 m/s (Kimodo post processing already foot locks) |
| run_forward | Usable | Foot skate 0.03 m/s |
| sprint, run_start, run_stop | Usable | Clean contacts |
| vault | Needs cleanup | Needs timing against a real obstacle |
| mantle | Needs cleanup | Align the hands to the ledge |
| wall_climb | Needs cleanup | Floaty near the top |
| slide (round 1) | Replaced | Hips only dropped about 0.2 m |
| slide_low_best (sl1_s33_c) | Usable | Sprint, drop to a low crouched slide, stand up. Hips bottom at 0.43 m, 0.83 s under 0.6 m |
| wallrun_left_best (left wall) | Needs cleanup | Run cycle and 24 to 26 degree lean good. Wall arm is raised and near the head, not a flat palm. Hand stays within 8 cm of one plane for 67 percent of frames 15 to 105 |
| wallrun_right_best (right wall) | Needs cleanup | Same: 22 degree lean, 64 percent held, arm bracing is approximate |
| tablet_raise_best (tb2_s33_e) | Needs cleanup | Left forearm now peaks 0.10 m below the head joint (was 0.32 m), about 0.22 m higher. Held about 1.9 s (trim in engine). Wrist sits close to the face, so offset it for first person. Palm faces the eyes by the calibrated metric, confirm on the real hand rig |
| rifle_reload | Unusable | No gun, vague hands. Use reload job rl01 to rl08 |

## Method notes
- Constraints: Kimodo end-effector constraints (`LeftHand`, `RightHand`, `LeftFoot`, `RightFoot`) built from a baseline pass of the same seed, then regenerated. Wall hand targets, tablet hand near head, and slide hips at 0.42 m with feet pinned.
- Lean is applied after generation: whole clip rotated about the forward axis at floor level (BVH Root channels), 24 degrees on the kept clips. Kimodo does not tilt bodies from text prompts or hand constraints.
- Variants: 3 prompts x 3 seeds per move, scored by script (hand held fraction, lean, hand height, hip drop), best kept.
- The old bvh_preview.py rendered near black because run-blender.ps1 splits array args and the camera followed a stale hip position. The fix passes comma joined script args, refreshes the view layer, and adds side and three quarter cameras plus an optional wall plane.
- Kimodo Llama 3 gating: access is granted for user eroddev. Text embeddings are cached in `kinetic-tools\kimodo\text_cache.pt` so later runs need no 16 GB text encoder and no Strata stop.

## Next
- Hand key the wall hand to a flat palm (Blender or Godot IK) on top of wallrun_*_best.
- Retarget the best clips to the player rig, then trim the tablet hold.


## Round 3 (Dec 14, 2026): IK wall hand, tablet trim, retarget to the player rig

Retargeted clips are in `C:\Users\ethan\kinetic-refs\assets\anims\kimodo\godot\glb\` (18 glb files, README.txt and sync-clips.ps1 beside them). Not in the repo. Wiring brief: briefs/k01_kimodo_wire_clips.md.

- Format: the loader in game/anim_controller.gd (glb with a skin, one animation, 19 rotation tracks on the Godot humanoid names plus Hips position), 30 fps, in place, heading -Z. Checked headless through the real loader: every clip has 19 rotation tracks and 1 position track and the bone positions match the source forward kinematics to under 0.01 mm.
- Retarget method: direction based from the SOMA joint positions (swing plus palm normal twist for the arms, foot axis for the legs, pelvis frame for the hips), scaled to the rig leg length (0.935). Bone direction error against the source is 0 degrees on non loop clips; the loop clips carry 0.6 to 3.6 degrees mean from the loop closing blend (3.3 run, 5.2 sprint, 5 to 8 wall run).
- Loops: closed by picking the best matching pose window inside the steady part of each clip and blending the residual across the window. The first sprint window was the standing start (root travelled 0.02 m/s); fixed to the steady window, 4.6 m/s.
- Wall run IK arm layer (Blender script ik_wall.py): the wall side wrist target is a virtual wall plane at shoulder height (about 1.2 m), arm reach 0.9 of its length, ramp in and out over 10 frames, two bone IK with the old elbow as pole, baked. Hand to wall plane mean 1.1 cm (left) and 0.9 cm (right), worst 9.6 and 7.0 cm at the body sway extremes, before the layer it was 39 and 33 cm. Elbow angle mean 130 and 137 degrees (180 is straight, so about 45 to 50 degrees of bend). Hips and the 24 degree lean are untouched. Palm roll is set in the retarget (palm on the wall, fingers forward and up). The looping clip holds the arm at its mean over the window, so the palm drifts a few cm; the full clip keeps exact contact. The feet stay on the floor track, so the wall plane is about 0.76 m from the hips: it is a hand plane, not a foot plane.
- tablet_raise: hold trimmed from 2.2 s to 1.0 s, wrist moved from 0.15 m to 0.33 m from the eyes (rig scale), palm turned to the eyes. Total 2.7 s.
- Natural speeds: walk 1.5 m/s, run 2.3, sprint 4.6, against tuning.gd WALK_SPEED 4.6 and SPRINT_SPEED 9.4, so cycle rates clamp and feet skate at full speed. Cadence decision (Dec 14 2026): each locomotion clip plays at ground speed / authored speed (walk 1.5, run 2.3, sprint 4.6 m/s), clamped 0.55 to 1.6x; walk blends to run between 1.5 and 2.3 m/s and run to sprint between 2.3 and 4.6 m/s, so 4.6 m/s plays sprint at 1.0x and 9.4 m/s plays sprint clamped at 1.6x (about 22 percent slip). Wired by k01 step 4.
- v0.2.0 animation scope (Ethan, Dec 14 2026, round 10): first person arms and body plus third person locomotion for bots.
- Still needs cleanup: vault, mantle, wall_climb (no obstacle in the source), slide (loop is a ping pong around the lowest hips frame).

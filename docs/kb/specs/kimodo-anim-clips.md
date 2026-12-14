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

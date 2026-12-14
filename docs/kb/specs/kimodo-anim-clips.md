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
- Natural speeds: walk 1.5 m/s, run 2.3, sprint 4.6, against tuning.gd WALK_SPEED 4.6 and SPRINT_SPEED 9.4, so cycle rates clamp and feet skate at full speed. Cadence decision (Dec 14 2026): each locomotion clip plays at ground speed / authored speed (walk 1.5, run 2.3, sprint 4.0 m/s; sprint set to 4.0 on Dec 14 2026 because its feet match the ground best at about 3.8 m/s), clamped 0.55 to 1.6x; walk blends to run between 1.5 and 2.3 m/s and run to sprint between 2.3 and 4.0 m/s, so 4.0 m/s plays sprint at 1.0x and 9.4 m/s plays sprint clamped at 1.6x (about 32 percent slip). A faster sprint_fast clip was tried and dropped (Kimodo glides above about 5.6 m/s); the 1.6x cap stays. Wired by k01 step 4.
- v0.2.0 animation scope (Ethan, Dec 14 2026, round 10): first person arms and body plus third person locomotion for bots.
- Cleanup of vault, mantle and wall_climb is done, see Round 3 fix below; the slide loop is still a ping pong around the lowest hips frame.


## Round 3 fix (Dec 14, 2026): obstacle clips, twist flip bug, per frame delta check

Files (not in the repo): PC C:\Users\ethan\kinetic-refs\assets\anims\kimodo\godot\glb\ (18 glb; the round 3 original of every changed clip beside it as <name>_r3bak.glb; probes.json, godot_validate.txt and README.txt one folder up). Box copy with scripts, previews and the three chosen Kimodo npz files: /workspace/kinetic-review/kimodo/kinetic-clips/round3-fix/ (glb/, previews/, scripts/, k3_npz/, godot_validate.txt, README.txt). File names are unchanged, so sync-clips.ps1 and the k01 brief still apply.

### Obstacle sizes (rig metres, proxy geometry used for the fit)
- vault: box with its top at 1.00 m, 0.5 m deep (hands at x +-0.21 from the hips, on the top near its middle). Two hand plant for 0.20 to 0.23 s.
- mantle: ledge top at 1.60 m (hands on the edge at 1.63 m for 0.6 s, then onto the top). The game's MANTLE_LOW is 1.15 and MANTLE_HIGH is 2.2, so this sits in the middle of the range.
- wall_climb: wall with its top edge at 2.20 m (equal to MANTLE_HIGH), wall face about 0.1 m in front of the toes. Hands on the top edge for about 1.0 s while the feet walk up the face, then onto the top and stand.
- Clip lengths: vault 3.97 s (was 3.80), mantle 3.70 s (was 3.13), wall_climb 3.97 s. Hips y modes unchanged (vault absolute, mantle and wall_climb hips above the lowest foot).

### Cause of the original problem
The Kimodo scenes had no obstacle, so hands and feet touched nothing. The round 1 motions also implied obstacles of other sizes (about 1.2 m for the mantle; for wall_climb a slope, the hips travelled 2.6 m forward while climbing), so pinning hands onto the old motion could not work: the pin targets were 25 to 45 cm out of reach.

### Method (same for all three)
1. Design the root path and hand and foot targets on the proxy obstacle (scripts/make_pins.py) and convert them to the Kimodo world.
2. Kimodo end effector constraints (one EndEffectorConstraintSet per joint: LeftHand, RightHand, LeftFoot, RightFoot, with the hips moved at the same key frames), 4 seeds per clip, 100 steps, same prompts as round 1 (scripts/k3.py and k3.ps1). Kimodo followed the constraints only loosely (hands 13 to 48 cm off), so they steer the motion; the contact itself comes from step 3.
3. Rig space cleanup after the retarget (scripts/fix2.py, fixlib.py): designed hips path keys, hands pinned to the obstacle top by two bone IK and released automatically where the arm reaches full length, feet pushed out of the obstacle and planted on the surface they touch, knees and elbows turned out of the wall. Chosen seeds: vault 99, mantle 123, wall_climb 7 (least penetration, best contact).
4. Result: no joint inside the vault box; mantle one frame with a foot 3.7 cm inside; wall_climb 9 frames with an elbow up to 4.4 cm inside the wall. Hand pin error 0.0 cm while held.
- Same pass: tablet_raise (wrist brought up in front of the face, 0.33 m from the eyes and 0.09 m below eye level, palm to the eyes, hold unchanged at 1.0 s) and walk, walk_strafe_left, walk_strafe_right, run (the forearms were held up by the face; the arms now hang and swing against the legs: elbow 25 degrees for walk and strafes, 85 degrees for run).

### The twist flip bug and the new check
- Bug: in the round 3 retarget the thigh, shin and foot bones (and in the wall run _full clips the upper and lower arm) flipped their twist about their own axis by 100 to 180 degrees between two consecutive frames (walk 152, run 176, sprint 178, slide_low_full 60 flipped frames). Joint positions were right, so the forward kinematics check passed, but on the skinned soldier it shows as the limb mesh twisting and popping. Cause: the leg frame came from the foot axis and the arm frame from the palm normal, and both flip when the knee or elbow passes near straight.
- Fix (scripts/final.py and fix_rest.py): shin and thigh x axis rebuilt from the knee hinge (cross product of the thigh and shin directions) with sign continuity over time, the previous axis held when the leg is nearly straight, foot x taken from the shin. Arms of the wall run _full clips the same way from the elbow hinge, with the hand orientation kept and its local rotation smoothed over a few frames where the lower arm twist changes. Bone positions change by less than 1e-14 m. In vault, mantle and wall_climb the fast arm turns before contact (up to 67 degrees in one frame) were smoothed over 4 frames.
- All 18 clips now have a maximum bone rotation step of 56 degrees or less per frame (before: up to 180). Loop seams are unchanged.
- New automated check: kimodo_validate.gd compares the rotation of every bone between each pair of consecutive keys, lists every step over 60 degrees as a DELTA_FLAG line (clip, bone, frame, degrees), prints maxStepDeg and deltaFlags per clip, adds deltaFlags to the SUMMARY line, and counts a clip with any flag as a FAIL. Run on the round 3 files (godot_validate_round3_files_flagged.txt) it reports 265 flags and 14 failing clips; on the fixed files: SUMMARY clips=18 fails=0 worstErr_m=0.00000 deltaFlags=0. Run it after every regeneration or retarget.
- Previews: previews/twist_flip_check_all_clips.jpg (worst bone step per frame, before and after, all 18 clips) and previews/twist_axis_*.jpg (twist axis ticks before and after).

### Remaining known issues
- Kimodo constraints are followed only loosely; contact is made by the rig space IK. In place, mantle and wall_climb (hips above the lowest foot mode) look crouched near the floor while hanging; the game capsule has to carry the climb. Hips y of those two is a modelled value.
- Wall run: the wall arm is already bent 45 to 61 degrees in the shipped loop clips (elbow low and behind the hand); it only looks straight from the front. The _full clips bend 28 to 145 degrees. Not changed.
- Slide loop: feet stay at least 0.15 m apart and knees 0.30 m apart (no crossing); the extended leg passes in front of the other in side views. Not changed.
- Loop seams: wallrun_right closes with a 38 degree hand step, sprint 29 degrees, run and slide about 20 degrees (round 3 loop closing blend, below the 60 degree limit).
- tablet_raise has not been checked in first person in the built EXE yet.
- Only walk, strafes and run got the arm rework; sprint, run_start, run_stop and walk_backpedal keep the round 3 arm poses (only their leg twist was fixed).


## Animation feel and move list (Ethan, Dec 14 2026, 12:59 PM ET)

Direction: animation feels grounded and physical like Mirror's Edge, at high speed. Pace stays Titanfall (05-decisions.md round 5); what changes is the weight and contact of the animation and the camera. Key moves: wall run, slide, vault, mantle, ziplines, wall climb. There is NO double jump (not even as a gadget); do not make a clip for it and remove it from any state table.

### Feel rules for every clip and for the camera (checked in the shot review)

- Weight: every foot plant is visible, the hips drop 6 to 12 cm on a landing and rise on the push off, no floating or gliding feet (foot skate at most 5 cm in the probe frame stats), torso leans 8 to 12 degrees forward in a sprint and 20 to 26 degrees in a wall run (the Kimodo clips already carry 24).
- Contact: hands and feet touch what they touch: a flat palm on the wall in a wall run, two hand plant on a vault, hands on the ledge edge in a mantle and a wall climb, both hands on the zipline handle.
- Arms: swing against the legs (elbows 85 degrees in a run), no raised forearms by the face except the tablet raise.
- Camera: velocity FOV kick, a small head bob scaled by speed (about 2.5 cm at a run), wall run roll of 8 to 12 degrees, slide camera drop, vault dip, landing dip proportional to fall speed, footstep sync; first person only (the player never sees a third person self).
- High speed: sprint clip playback is capped at 1.6x (feet slip about 22 percent at 9.4 m/s). With 'high speed' as the goal this is the weakest point: decision for the lead or Ethan, reopen the faster sprint clip (the k02 draft is at /workspace/kinetic-review/kimodo/kinetic-clips/k02_sprint_fast_draft.md; Kimodo glides above about 5.6 m/s, so it needs a different method such as root speed scaling plus a stride length pass) or accept the slip.

### Move by move status

| Move | Clip status | Gap and action |
| --- | --- | --- |
| walk, run, sprint, strafes, backpedal | have (Round 3 and 3 fix) | the high speed gap above |
| wall run left and right | have (loop and _full) | arm bracing approximate; wall kick off (jump away from the wall) has no clip: the code jump clip plays; propose wallrun_exit_kick |
| slide | have (slide_low_full, loop pings pong around the lowest frame) | slide entry and exit blends only; fine for the demo |
| vault | have, fit to a 1.0 m obstacle | fine; the game vault heights vary, scale the hand targets in the controller |
| mantle | have, fit to a 1.6 m ledge | the game range is MANTLE_LOW 1.15 to MANTLE_HIGH 2.2: propose mantle_low and mantle_high variants |
| wall climb | have (wall_climb, top edge 2.2 m) | not a state in AnimTuning.STATES yet (it is an EXTRA_CLIP); the controller must pick it on the wallclimb input; Duet |
| landing | code clips (land, roll) | optional Kimodo land_hard roll for a high fall |
| ziplines | NONE. zipline_ride.gd exists in gameplay (player/abilities/zipline_ride.gd and props/zipline.gd), but there is no anim state key, no AnimController state and no clip | NEW clips (below), a state, and a first person arm pose |
| double jump | none, and never | removed |

### Zipline clips (new, "k04_zipline", Kimodo constraints needed)

Rig metres, handle hand point 2.15 m above the feet (about 0.25 m over the head), hands 0.2 m apart on a bar or a trolley grip:

- zipline_grab (about 1.2 s, one shot): "A person jumps up and grabs a handle above their head with both hands, legs swinging forward as the body takes the weight". Constraints: both hands pinned at the handle point from the moment of contact (frame 14 of 36) to the end; hips root path: jump up 0.4 m, then hang with the hips 1.45 m below the hands; feet free.
- zipline_ride (loop, 3 s): "A person hangs from a handle above their head with both hands, body leaning back slightly, legs together and slightly bent trailing forward, gentle sway from the wind". Constraints: both hands pinned the whole clip, hips under the hands, a 5 degree lean back and a 3 cm side sway; loop closed with the round 3 method.
- zipline_release (about 1.0 s, one shot): "A person lets go of a handle, drops, lands on both feet and starts to run". Constraints: hands pinned until frame 6, then free; feet planted at the landing; blends into run_start.
- First person: the viewmodel arms need a two hand handle pose (a small procedural arm pose in viewmodel_arms.gd, hands on the handle model zipline_handle, a Strata or code prop), and an anim_state key "zipline" (0 off, 1 grab, 2 ride, 3 release) in the player contract. Both are Duet jobs after k01e. The hub has four ziplines (hub_ziplines.gd), so this is player visible in the demo.

### Optional clips for the hub demo (round 4, k03, see briefs/i08_hub_demo.md section 3.2)

idle_low_ready, idle_lean_wall, idle_arms_crossed, idle_talk (a and b), idle_listen_nod, bench_work, crouch_work, sit_bench_rest, point_brief, range_stance, drink_mug. All need constraints (hands on the rifle, hands on a bench) because Kimodo alone floats.

## sprint_hand: hand authored fast sprint loop (Dec 14, 2026)

Status: built, validated, deployed as an extra clip at kinetic-refs\assets\anims\kimodo\godot\glb\sprint_hand.glb (in probes.json and the README). sprint.glb is not replaced; the lead decides the swap.

- Authored speed: 5.875 m/s of root travel (0.667 s loop, 20 frames at 30 fps, two steps of 1.96 m). Use CLIP_SPEED["sprint"] = 5.875 if it replaces sprint, so 9.4 m/s plays at exactly the 1.6x cap and the feet match the ground at top speed. The blend points then become walk 1.5, run 2.3, sprint 5.875.
- Method: keyframed curves on the 19 bone soldier_body rig, not Kimodo (Kimodo glides above about 5.6 m/s). Planted stance of 4 frames per foot with a toe pivot at the front edge of the boot sole (two bone IK), flight phase (12 of 20 frames both feet off the ground), heel recovery to the hips and knee drive to hip height, 18 degree trunk lean, pelvis yaw 7 degrees with the chest counter rotating so the rifle stays steady, rifle at low ready in both hands (rigid 0.31 m hand gap, arm IK in chest space), hips 0.742 to 0.812 m. Round 3 fix twist continuity applied (knee hinge reference, sign continuity).
- Floor: the boot sole (soldier_body.gd rubber box, 0.057 m under the ankle) sits on y = 0. The older clips sink the sole about 4 cm into the floor (sprint.glb -4.7 cm, walk.glb -4.3 cm); worth a hips offset pass on them.

| Check (clip_check.py at 9.4 m/s, 1.6x) | sprint.glb (current) | sprint_hand.glb |
| --- | --- | --- |
| Planted foot slide per contact, left / right | 35.9 / 4.8 cm | 0.36 / 0.36 cm |
| Planted sole speed in game time, median | 2.88 / 2.32 m/s | 0.04 / 0.04 m/s |
| sf_eval style ankle slide at the authored speed (old metric, target at or below 0.45 / 0.19) | 0.77 / 1.18 m/s at 3.8 m/s on the rig clip | 0.09 / 0.09 m/s |
| Lowest boot sole point (negative = through the floor) | -4.7 cm | -0.05 cm |
| Hips height range | 0.789 to 0.826 m | 0.742 to 0.812 m (7 cm bounce) |
| Loop: closing key residual / seam step vs largest step | 0.04 / 29.3 vs 29.6 degrees | 0.03 / 32.7 vs 32.7 degrees (seam is an ordinary step) |
| kimodo_validate.gd | ok | ok, 19 clips fails=0 deltaFlags=0, max step 32.7 degrees |

Blender 5.3.1 import of the glb matches the probe positions to 2.5e-7 m; the .blend for hand edits is kinetic-refs\sprint_hand\sprint_hand.blend. Previews (side, quarter, foot contact trace against sprint.glb) and the authoring scripts (sh_author.py, sh_build.py, sh_previews.py) are on the box at /workspace/kinetic-review/anims/sprint_hand/.

### clip_check.py (every clip, including the k04 zipline clips)

docs/kb/tools/clip_check.py, also beside the glb README on the PC. `python3 clip_check.py <clip.glb> [--speed 9.4] [--rate 1.6] [--json out.json]` reports per foot contacts, planted slide in cm per contact and in game m/s, lowest boot sole point, mean planted sole height (float), hips height range, and the loop seam (closing key residual, seam step against the largest interior step). Use --speed 0 for standing or hanging clips (zipline_ride), where the contact fields are empty and the floor and seam fields still apply.


## k03 ambient clips (Dec 14, 2026): hub demo idles, technicians, range shooter

14 new looping clips for the hub demo (i08 section 3), same 19 bone format as the rest, 30 fps. They go to `kinetic-refs\assets\anims\kimodo\godot\glb\` beside the existing ones (not in the repo, nothing existing is overwritten; probes.json and README.txt get a merged k03 entry, backups `*_pre_k03`). Box copy of the scripts, the 142 Kimodo seeds, candidate sheets and contact sheets: `/workspace/kinetic-review/kimodo/k03/` (previews in `previews/`, report in `k03_report.json`).

| Clip | Length | Seed source | i08 name |
| --- | --- | --- | --- |
| idle_stand_rifle_low | 7.90 s | s7 | idle_low_ready |
| idle_shift_weight | 8.20 s | s7 | new |
| lean_wall_arms_crossed | 8.47 s | v4 s23 | idle_lean_wall |
| talk_gesture_pair_a | 7.57 s | v3 s11 | idle_talk (a) |
| talk_gesture_pair_b | 5.93 s | v3 s23 | idle_talk (b) |
| technician_workbench | 7.27 s | s99 | bench_work |
| technician_crouch_inspect | 5.77 s | v4 s58 | crouch_work |
| range_shoot_stand | 6.40 s | v3 s58 | range_stance |
| check_watch_or_tablet | 5.57 s | s42 | new |
| point_brief | 7.60 s | v2 s11 | point_brief |
| sit_bench_rest | 5.00 s | v2 s314 | sit_bench_rest |
| idle_arms_crossed | 5.97 s | s42 | idle_arms_crossed |
| idle_listen_nod | 6.23 s | s99 | idle_listen_nod |
| drink_mug | 4.87 s | s42 | drink_mug |

- Method: Kimodo text to motion, no constraints, 4 seeds per prompt (56 runs), then 2 to 3 prompt variants with 5 to 6 seeds for the weak clips (86 runs, GPU lock 1:15 to 1:27 PM and 1:38 to 1:49 PM ET). Picked per clip by metrics (hand height and reach, hip height, arms crossed, loop residual, drift) and by the stick figure sheets. Loop window by pose match with the residual blended out, then the round 3 fix (hinge based twist axes for legs and arms, hands despiked). Largest bone step between two keys: 27 degrees (limit 60), loop seams at most 9.5 degrees.
- Hips x and z hold the small idle sway (range 0.02 to 0.31 m, centred, loop closed) so planted feet do not slide; play with the NPC root fixed. All other clips in the folder keep Hips x and z at zero.
- Rifle clips have no rifle in Kimodo and the hands are not pinned to a grip. idle_stand_rifle_low holds the rifle close to the chest (a ready hold, not hands at the waist), range_shoot_stand is a shouldered aim with small movement; check both against the real carbine and add the hand IK layer in game if needed.
- lean_wall_arms_crossed has no wall in Kimodo (it leans back about 8 degrees with arms crossed): place the NPC about 0.15 m off the wall. sit_bench_rest hips are 0.47 m up (bench seat about 0.45 m), technician_crouch_inspect bottoms at 0.36 m.
- Validation (headless Godot, kimodo_validate.gd, real anim_controller loader, staged copy of all 33 clips): `SUMMARY clips=33 fails=0 worstErr_m=0.00000 deltaFlags=0 (limit 60 deg per frame)`. The final run on the live folder happens in the deploy step (brief: C:\Users\ethan\kinetic-refs\pipeline\briefs\k03_deploy.md).
- Previews: `<name>_preview.mp4` next to each glb (1920x1080, 30 fps, H.264, 6 s, side then 3/4 view, soldier_body style proxy figure, not soldier.glb), rendered through run-blender.ps1 (Blender 5.3.1, EEVEE) by `scripts/k03_preview.py`.
- Known gaps: drink_mug is 4.87 s (under the 5 s target, it is a short loop), the talk pair is not mirrored but two different prompts so a pair does not move in sync.


# Asset pipeline, numbers first (models, clips, rigs, organic characters)

Owner: KINETIC Art. Written Dec 14 2026, about 1:45 PM ET. Adopted by the KINETIC lead (rules 1 to 5 below). Applies to the SMG reference render, the carbine, pistol and knife upgrades (KIN-45), hub props, the soldier body, technicians, and every animation clip we ship.

Source of the method: Kensei (@0xKense1), "Create 3D Game Models for Free: Opus 5.5 + Blender + Tripo" (https://x.com/0xKense1/status/2132495464809271786, Nov 6 2026). The X page itself refused a fetch (403), so the steps were read from a faithful 15-step write-up of it (subclip.app/blogs/blender-mcp-claude-3d-game-models). This document is our adaptation, not a summary: where Kensei uses Roblox, Unity, Tripo or Mixamo, we use Godot 4.8, our own rig and local or free tools only.

Related: [modeling-reference.md](modeling-reference.md) (look, budgets, checklist), [specs/kimodo-anim-clips.md](specs/kimodo-anim-clips.md) (clip pipeline), [specs/hunyuan3d-local-server.md](specs/hunyuan3d-local-server.md) (the local generator server, watchdog, multiview usage), [briefs/player-model.md](briefs/player-model.md) (soldier rig and bone names).

## 0. The one idea

Write the numbers first, check them by measurement, then look. A wrong number costs one line in a JSON file. The same mistake found after modelling costs a rebuild. Every gate below prints numbers (cm, degrees, ratios) and a PASS or FAIL line, so a worker or a reviewer can judge a model or clip without opening Blender.

## 0.1 Standing rules for every job in this document

- Everything Blender runs headless through C:\Users\ethan\kinetic-refs\pipeline\blender\run-blender.ps1, in the background at below-normal priority. Never open a Blender window, never use another launcher.
- Take the GPU lock (kinetic-refs\pipeline\gpu-lock.ps1, kinetic-refs\gpu-busy.flag) only for GPU work (Cycles GPU renders, Hunyuan3D, Kimodo). Plain bpy modelling, bakes on CPU and the numeric checks need no lock. Wait politely; never break another holder's lock.
- RAM floor: 3.5 GB free while Ethan is away, 10 GB while he is present (presence-lib.ps1, Get-RamFloorGB).
- One step per Python file, rerunnable, all under the job's own folder. Units are metres inside Blender (1 Godot unit = 1 m); every number in parts.json and reports is centimetres, converted in exactly one place (a helper named cm()).
- Never use the em dash anywhere (files, commit messages, logs).
- No third-party asset files in the repo. Reference images pulled from the web stay in git-ignored local folders. Our own generated output (our own Blender builds, our own Hunyuan3D outputs) may be committed after Ethan approves it. dummies.glb stays git-ignored. No SM-237 or DissonantVoid assets anywhere near AI tools.
- Concept art and look rules: concept/locked_weapons.jpg and concept/sidearm.jpg, with the overrides (carbine: standard M4 STANAG curved 30-round magazine; pistol: RMR-style red dot at the rear of the slide, low co-witness front sight). No neon. Small armor accents in team colour are allowed on soldiers (Ethan, Dec 14, 12:59 PM).

## 1. Route by object (decision table)

| Object | Route | Why |
| --- | --- | --- |
| Guns (w01 to w10, SMG, carbine, pistol, knife), props, crates, lockers, racks, drones' hard parts, buildings, rooms, modular level pieces | Code-built in Blender (bpy), numbers first (section 2) | Anything you could measure with a ruler. Exact sizes, controlled triangles, parts editable by number. |
| Soldier body, technicians, any organic shape you would have to sculpt | Hunyuan3D 2.0 local (section 5), then Blender cleanup and rigging (sections 4 and 5) | Code builds a toy robot for organic shapes. |
| Thin wires, text, logos, signage, small hardware on a generated character | Built in code and attached afterwards | Generators lose thin and tiny detail. |
| Buildings and street or yard dressing | Generator script with parameters per type, never image-to-3D | Image-to-3D returns square footprints and noisy textures. |
| Tripo or any paid generator | Never without Ethan's explicit OK (about 0.60 USD per model). No Tripo calls, accounts or keys. | Spending money needs Ethan's OK. |

## 2. Code-built models: reference views, parts.json, one part per prompt

### 2.1 Reference views (before any number)

1. Make flat orthographic views on a plain background, one view per image: side (left, muzzle or front to the right), top, front (and back for anything not symmetric). No perspective, no shadows, no foreshortening. A perspective concept sheet cannot be measured, and parts end up floating.
2. Store them at refs\<asset>\side.png, top.png, front.png (git-ignored folder, kinetic-refs). Each image is 2048 px on the long side with the object filling 90 percent of the frame.
3. Calibrate the scale: record one known real-world length per asset (overall length, barrel length, grip height, door height) in parts.json as scale_ref, and compute px_per_cm from it. If a size is missing from the concept art, a human or the lead supplies it by hand; never guess silently. The locked concepts (locked_weapons.jpg, sidearm.jpg) are the style bar; the ortho views are redrawn from them with the overrides applied.
4. Check that views agree: the length in the side and top views must match within 2 percent, the height in the side and front views within 2 percent. If they disagree, redraw the views before writing numbers.

### 2.2 parts.json (written before any geometry)

One file per asset at models\<asset>\parts.json, committed with the asset's build script (it is our own data, so it may be committed). A reviewer checks it by eye before any bpy runs.

Coordinate frame (fixed for all assets, applied in Blender then exported with the Godot forward axis by the cleanup script):
- x is along the length, increasing toward the muzzle or front. x = 0 is the datum defined in datum (for guns: the rear face of the receiver).
- z is up. z = 0 is the datum height (for guns: the bore centreline; for props: the floor).
- y is width, 0 on the centreline, positive to the left of the shooter.
- All values in cm. Negative numbers are legal (stock behind the datum, magazine below the bore).

Schema (JSON, every field is required unless marked optional):

```json
{
  "asset": "string, snake_case id, matches the file and the job id (for example w03_carbine)",
  "schema": 1,
  "units": "cm",
  "datum": "string, one sentence naming x=0 and z=0",
  "scale_ref": { "what": "overall_length", "cm": 85.0, "view": "side" },
  "tri_budget": 35000,
  "tolerance_cm": 0.3,
  "refs": { "side": "refs/w03_carbine/side.png", "top": "refs/w03_carbine/top.png", "front": "refs/w03_carbine/front.png" },
  "parts": [
    {
      "id": "string, unique, snake_case",
      "shape": "box | cylinder | wedge | curved_prism | loft | ring | custom",
      "x0": 0.0,
      "x1": 0.0,
      "z_min": 0.0,
      "height": 0.0,
      "width": 0.0,
      "y_center": 0.0,
      "attach": { "to": "part id, or 'datum' for the root part", "face": "front | back | top | bottom | left | right | inside", "gap_cm": 0.0 },
      "tris": 0,
      "material": "slot name from the material library",
      "mirror_y": false,
      "params": { },
      "notes": "optional, one line"
    }
  ]
}
```

Field rules:
- x0 is the start and x1 the end along the length (x1 greater than x0). length = x1 - x0. z_min is the lowest point, height is top minus bottom, width is the full width across y centred on y_center (default 0). For a cylinder, height and width are both the diameter unless params.axis says otherwise (axis is x by default).
- attach says what the part touches and on which face. The assembly check requires the gap between the two touching faces to equal gap_cm (almost always 0.0) within tolerance_cm. Exactly one part has attach.to = "datum". There are no unattached parts. The attach graph must be a tree (no cycles).
- params holds only what the shape needs: curved_prism takes bend_cm (forward drift from top to bottom of the part), top_x0, top_x1 for the top profile, and rake_deg for grips; cylinder takes axis and segments; ring takes inner_d_cm, outer_d_cm; loft takes a list of sections [{x, w, h, z_min}].
- tris is the per-part triangle allowance; the sum must not exceed tri_budget (the numbers in modeling-reference.md, Budgets).
- Parts that are one physical piece but modelled as several (a handguard with rail slots) are listed as separate parts with attach.gap_cm 0, so each one is checked.

### 2.3 Example (carbine, first pass numbers; illustrative sizes, the real values come from the redrawn ortho views)

```json
{
  "asset": "w03_carbine",
  "schema": 1,
  "units": "cm",
  "datum": "x=0 rear face of the upper receiver, z=0 bore centreline, y=0 centreline",
  "scale_ref": { "what": "overall_length", "cm": 85.0, "view": "side" },
  "tri_budget": 35000,
  "tolerance_cm": 0.3,
  "refs": { "side": "refs/w03_carbine/side.png", "top": "refs/w03_carbine/top.png", "front": "refs/w03_carbine/front.png" },
  "parts": [
    { "id": "upper_receiver", "shape": "box", "x0": 0.0, "x1": 25.0, "z_min": -1.0, "height": 5.0, "width": 4.2,
      "attach": { "to": "datum", "face": "inside", "gap_cm": 0.0 }, "tris": 2200, "material": "metal_dark_anodized", "mirror_y": false, "params": {}, "notes": "ejection port and forward assist added as sub features later" },
    { "id": "lower_receiver", "shape": "box", "x0": 1.0, "x1": 24.0, "z_min": -6.5, "height": 5.5, "width": 4.0,
      "attach": { "to": "upper_receiver", "face": "bottom", "gap_cm": 0.0 }, "tris": 2000, "material": "metal_dark_anodized", "mirror_y": false, "params": {} },
    { "id": "handguard", "shape": "box", "x0": 25.0, "x1": 52.0, "z_min": -3.5, "height": 7.0, "width": 6.0,
      "attach": { "to": "upper_receiver", "face": "front", "gap_cm": 0.0 }, "tris": 5000, "material": "polymer_grey_worn", "mirror_y": false, "params": {} },
    { "id": "barrel", "shape": "cylinder", "x0": 52.0, "x1": 56.5, "z_min": -1.0, "height": 2.0, "width": 2.0,
      "attach": { "to": "handguard", "face": "front", "gap_cm": 0.0 }, "tris": 600, "material": "metal_black_parkerized", "mirror_y": false, "params": { "axis": "x", "segments": 32 } },
    { "id": "muzzle_device", "shape": "cylinder", "x0": 56.5, "x1": 63.0, "z_min": -1.3, "height": 2.6, "width": 2.6,
      "attach": { "to": "barrel", "face": "front", "gap_cm": 0.0 }, "tris": 1200, "material": "metal_black_parkerized", "mirror_y": false, "params": { "axis": "x", "segments": 32 } },
    { "id": "magazine_stanag_30", "shape": "curved_prism", "x0": 10.0, "x1": 14.5, "z_min": -23.0, "height": 16.5, "width": 2.6,
      "attach": { "to": "lower_receiver", "face": "bottom", "gap_cm": 0.0 }, "tris": 3000, "material": "metal_dark_anodized", "mirror_y": false,
      "params": { "bend_cm": 4.0, "top_x0": 10.0, "top_x1": 14.5, "ribs": 6 }, "notes": "standard M4 STANAG curved 30 round magazine (Ethan override)" },
    { "id": "pistol_grip", "shape": "curved_prism", "x0": 2.0, "x1": 7.0, "z_min": -17.5, "height": 11.0, "width": 3.4,
      "attach": { "to": "lower_receiver", "face": "bottom", "gap_cm": 0.0 }, "tris": 1800, "material": "polymer_grey_worn", "mirror_y": false, "params": { "rake_deg": 17 } },
    { "id": "stock", "shape": "box", "x0": -22.0, "x1": 1.0, "z_min": -9.0, "height": 9.0, "width": 4.0,
      "attach": { "to": "lower_receiver", "face": "back", "gap_cm": 0.0 }, "tris": 3500, "material": "polymer_grey_worn", "mirror_y": false, "params": {} },
    { "id": "optic", "shape": "box", "x0": 8.0, "x1": 18.0, "z_min": 4.0, "height": 5.0, "width": 4.0,
      "attach": { "to": "upper_receiver", "face": "top", "gap_cm": 0.0 }, "tris": 2500, "material": "metal_dark_anodized", "mirror_y": false, "params": {}, "notes": "one of iron, holo, reflex (sights approved Dec 14)" }
  ]
}
```

Pistol example notes (so the same schema covers w08): slide x 0 to 17, red dot (RMR style) as its own part with x0 at the rear of the slide and attach.to = slide face top, low co-witness front sight as its own part with a z_min that puts the sight tip within 0.3 cm of the dot window centreline height, magazine inside the grip with attach face inside.

### 2.4 Workflow, one part per prompt, at most 3 fix rounds

1. parts.json is written, then reviewed by a human (the lead or KINETIC Art) before any geometry. Only a reviewed file is marked "approved": true at the top level.
2. One part per prompt (and per fresh worker session, so old renders do not pile up in context). Each prompt gets: the rules block (units, datum, forward axis, budget, naming, material slot names), the one part record, its attach parent's record, and the ref views cropped to that part. A cheaper worker builds simple boxes and cylinders; the strongest worker takes outlines, curved prisms and joints.
3. After each part, a script (parts_check.py, run through run-blender.ps1) measures the built geometry and prints, per part:
   - measured x0, x1, z_min, height, width in cm, and the delta against parts.json (dx0, dx1, dz, dh, dw, all in cm, signed),
   - the gap to its attach parent in cm (positive gap, negative overlap),
   - triangle count against the allowance.
   PASS for a part means every delta and the gap are inside tolerance_cm (default 0.3 cm).
4. Side by side render: the script renders the part (or the whole assembly so far) orthographic, same camera framing and scale as the reference view, as one image with the reference on the left and the build on the right, plus a 50 percent overlay. The worker lists the visible differences in cm (for example: "magazine bottom 1.2 cm too far back at the tip") and fixes them.
5. At most 3 fix rounds per part. After round 3, a part that still fails is not retried forever: write the remaining deltas in the job report and either accept it (lead decides) or edit parts.json (the numbers were wrong) and restart that part's count at 1 once.
6. Assembly check: after the last part, load all parts and print the gap table for every attach pair. Every gap equals its gap_cm and there are no overlaps beyond the allowed ones. Print overall length, height and width against the scale_ref and the ortho views.
7. Export through the cleanup script (applied transforms, Godot forward axis, merged vertices, normals, LOD1 and LOD2 at the modeling-reference.md ratios), to the git-ignored local asset folder. Hand in the checklist at the end of modeling-reference.md plus parts_check output.

### 2.5 Where it applies now

- SMG reference render: parts.json first; Ethan approves the reference render before the full model is built. The SMG has no concept art, so the ortho views are drawn fresh in the same family as the carbine and pistol, with an approved sight (iron, holo or reflex).
- Carbine, pistol and knife upgrades (KIN-45): redo from parts.json with the overrides in section 0.1. The existing builds are the starting point only if parts_check shows them inside tolerance; otherwise rebuild.
- Hub props (drone hard parts, weapon rack, locker, briefing table, crates): same flow, lighter (one parts.json, tolerance 0.5 cm, fix rounds still capped at 3).

## 3. Every clip is checked by numbers

Run on every clip before it is committed or handed to Godot, and again after every re-author. Applies to the hand-authored sprint (target near zero slide at 9.4 m/s at 1.6x) and the k04 zipline clips, and to the existing Kimodo clips (reporting first, gating later). The script (clip_check.py, through run-blender.ps1) loads the clip on the rest pose of the player rig, bakes the skinned mesh per frame and prints one table plus a PASS or FAIL line per metric.

Where it sits: kimodo_validate.gd (Godot side) checks per-bone rotation deltas between frames after import. clip_check.py is the position side, run earlier in Blender on the baked mesh. Both must pass: a clip can have smooth rotations and still slide its feet, and it can plant its feet perfectly with a bone snapping 40 degrees in one frame. Run clip_check.py first (pre-export), kimodo_validate.gd second (post-import); a clip is accepted only when both are green.

Metrics (centimetres unless noted; the clip's playback speed and the root motion are applied, so numbers are in world space):

1. Foot slide while planted. A foot (heel or toe bone, whichever is lower) is planted when its height is under 4 cm above the ground contact height and its vertical speed is under 5 cm per frame at 30 fps. For every contiguous planted run, report the horizontal travel of the foot in world space in cm. Report max and mean per foot.
   - Locomotion gate: max slide per planted run at most 3.0 cm, mean at most 1.5 cm.
   - Hand-authored sprint gate at 9.4 m/s and 1.6x: max at most 1.5 cm, mean at most 0.8 cm ("near zero"). If the clip is a stylised sprint where feet are in the air most of the time, report plant duration too and require at least one planted run per foot per cycle.
   - Zipline k04: the planted points are the two hands on the handle or bar. Gate: hand travel relative to the handle at most 1.0 cm; feet are free but must stay at least 15 cm above the lowest zip path clearance given in the job.
2. Lowest vertex above the floor. Over all frames, the minimum height of any skinned vertex above floor level, and per planted frame the height of the lowest vertex. Gate: never lower than minus 1.0 cm (no sinking), and at planted frames within plus 2.0 cm of the floor (no hovering). Airborne clips (vault, wall jump) are exempt from the upper bound but not from the sinking bound.
3. Hip height range. Pelvis bone height above the floor, min, max and peak to peak, per clip. Defaults for a 1.80 m soldier (rest hip height about 95 to 100 cm; tune per clip in clip_checks.json, but write the reason): idle 90 to 100, run and sprint 85 to 100 (peak to peak at most 8 cm), slide 35 to 55, vault and mantle min 60, zipline hang by the hands: pelvis 50 to 110 cm below the handle line. A hip outside its range is a FAIL, not a warning, because it is what makes legs look short or the body float.
4. Loop closure. For loops, compare first and last frame (the last frame must not duplicate the first; the loop is first to last plus one frame step). Gates: every bone position in character space within 1.0 cm, root heading within 1.0 degree, every bone rotation within 2.0 degrees, and the velocity of the pelvis and both feet across the seam within 10 percent of the neighbouring frame to frame velocity. Non-loop clips print "loop: no" and skip this metric.

Output: clip_report.json beside the clip (committed with the clip's job report, it is small) and a single line per clip like clip_check sprint_hand: slide max 1.1 mean 0.5 | lowest -0.4 | hip 88.1..97.9 | loop 0.6 cm 0.7 deg | PASS. The numbers go into the job report next to the preview frames. A pose that passes the numbers can still look wrong, so a human look at the preview contact sheet remains required.

clip_checks.json example (per clip overrides, optional):

```json
{
  "sprint_hand": { "loop": true, "speed_mps": 9.4, "playback": 1.6, "slide_max_cm": 1.5, "slide_mean_cm": 0.8, "hip_cm": [85, 100], "hip_p2p_max_cm": 8 },
  "zipline_hang": { "loop": true, "planted": ["hand_l", "hand_r"], "slide_max_cm": 1.0, "hip_below_handle_cm": [50, 110] }
}
```

## 4. Rig weight rules (generated or built characters)

Applies to the soldier body, technicians and any generated organic mesh. Kensei: a generator hands over one fused shell (coat welded to legs, sleeves to hands), and automatic weights cannot tell clothes from body, so a raised arm drags the chest.

### 4.1 Split the shell into tagged parts first

Tag every face with exactly one part, by position as well as colour (a dark patch of coat is not a scarf). Parts: head, helmet_or_cap, neck, torso, plate_carrier, armor_accents, upper_arms, forearms, hands, gloves, belt, pouches, thighs, shins, boots, kneepads, backpack_or_radio. Store tags as face attributes (an integer attribute named part_id plus a table part_tags.json) and a vertex group per part, so the split is inspectable. Print the face count per part and fail if any face is untagged.

### 4.2 Weight rules per part (the player rig's bone names from briefs/player-model.md; the names below are the Godot humanoid family)

| Part | May be weighted to | Rule |
| --- | --- | --- |
| torso, plate_carrier, armor_accents | Spine, Chest, UpperChest, Hips, Neck (small blend at the neck) | 0 weight on every arm bone (shoulder, upper arm, forearm, hand) |
| hands, gloves | LeftHand, RightHand and the finger bones of the same side | 100 percent on the hand bones of their own side, nothing else |
| forearms | the elbow and wrist bones of their own side | blend only between elbow and wrist |
| upper_arms | the shoulder and elbow of their own side | blend only inside the part |
| belt, pouches | Hips | 100 percent on Hips (thigh pouches may take up to 30 percent on the upper leg bone only if tagged thigh_pouch) |
| head, helmet_or_cap | Head, Neck | helmet 100 percent Head |
| thighs, shins, boots, kneepads | their own side's leg bones | boots 100 percent on foot and toe bones |

Global rules:
- Maximum 4 bones per vertex, normalised to 1.0 after limiting, with the weakest influences dropped (not just clamped).
- Never smooth weights across parts. Smoothing runs per part only, inside the part (shoulders, elbows, knees), and a vertex on a part border keeps only its part's allowed bones.
- Long cloth (a cape, a loose strap) gets its own bones.
- If automatic weights fail on a mesh with holes, bind a remeshed copy and transfer the weights back, then re-apply the per part rules above (the rules always have the last word).
- Joint placement is read off a measured grid: render the model front and side on a centimetre grid, write joint positions into joints.json, and review them before the armature is built. A shoulder a few centimetres too high stretches the whole sleeve. Bone names stay standard so the Godot retarget maps automatically.

### 4.3 Pose test, then fix the worst edges

pose_test.py (through run-blender.ps1) poses the rig with these test poses, one at a time from the rest pose: arms up 90 degrees, arms forward 60 degrees, a step with each leg (hip flexion 35, knee flexion 60), head turn 60 degrees. For each pose it prints:
- the 20 worst stretched edges: part, edge length at rest, edge length posed, ratio (posed over rest), and the world position,
- the worst compressed edges (ratio under 0.6),
- the count of edges over the gate.

Gates: ratio at most 1.30 and at least 0.60 inside every part; at most 1.50 across a part boundary seam; fingers excluded from the gate. Fix by hand (rule edits, extra edge loops in the armpit and knee, local weight painting inside the part), rerun, and stop after 3 rounds like section 2.4. Keep shoulder turns near the rest pose: generated meshes have little spare geometry in the armpit, so arms live in an A-pose at rest.

Export a pose_test_report.txt and 4 turntable stills per test pose with the job report. Rest pose is stored once and every clip starts from it (Kensei step 13); a clip authored for a different rest pose breaks knees.

## 5. Organic characters (soldier body, technicians): Hunyuan3D 2.0 local

Style: light tactical parkour runners, not heavy armor: slim plate carrier, soft gear, light helmet or cap, gloves, small armor accents in team colour (Ethan, Dec 14). Technicians: workwear, tool belt, no plates. Always empty hands (anything held melts into the hand).

1. Turnaround sheet. Draw front, side and back views in orthographic framing: same height in all three, neutral A-pose, empty hands, flat light, plain background. Send only true views (some image tools draw the left view as a mirror of the right). Cut the sheet into one image per view. Check each view yourself before sending: a wrong view in a slot gives a second face on the back of the head.
2. Generate locally on the RTX 5080 with Hunyuan3D 2.0 (multiview model Hunyuan3D-2mv for shape, Hunyuan3D-2.0 paint for texture), through the local server in [specs/hunyuan3d-local-server.md](specs/hunyuan3d-local-server.md). 16 GB VRAM is the official shape plus texture figure, so the GPU lock is mandatory and nothing else heavy may hold the GPU.
3. Clean up in Blender (cleanup_generated.py): rotate to the Godot forward axis (model faces -Z), scale to 1.80 m with boots on the floor, merge duplicate vertices (split seams tear in motion), remove floaters and degenerate faces, recalculate normals, then decimate to the budget (soldier 30k to 40k triangles total at LOD0, per modeling-reference.md). Bake normals (and base colour) from the high mesh onto the decimated mesh, 2048 maps for the body.
4. Crowd copy: a 3k-triangle copy of every soldier and technician for the idle crowd in the hub, one 1024 atlas, same rig, same bone names (LOD3-class copy, own file).
5. Then sections 4.1 to 4.3 (split, weights, pose test), then the team mask (COLOR_0 or <name>_team.png) so the accents tint per team.
6. Output location: kinetic-refs\assets\models\hunyuan\<name>\ (raw generations in raw\, cleaned in clean\). Reference sheets stay in git-ignored refs. Generated assets are our own output and may go in the repo only after Ethan approves them on the dashboard "Approve models" view. Rejected models are redone using his note.
7. Money: Tripo costs about 0.60 USD per model. Never use it, and never create an account or key, without Ethan's OK.

## 6. Hunyuan3D 2.0 licence verdict for Ethan in Canada (read Dec 14 2026)

Read from the LICENSE file in github.com/Tencent-Hunyuan/Hunyuan3D-2 and the identical (byte for byte apart from one trailing character) copies in the Hugging Face repos tencent/Hunyuan3D-2 and tencent/Hunyuan3D-2mv. Title: "TENCENT HUNYUAN 3D 2.0 COMMUNITY LICENSE AGREEMENT", release date January 21, 2025. Not legal advice.

Territory, exact text:
- Banner: "THIS LICENSE AGREEMENT DOES NOT APPLY IN THE EUROPEAN UNION, UNITED KINGDOM AND SOUTH KOREA AND IS EXPRESSLY LIMITED TO THE TERRITORY, AS DEFINED BELOW."
- Section 1.l: "'Territory' shall mean the worldwide territory, excluding the territory of the European Union, United Kingdom and South Korea."
- So Canada IS inside the Territory. Ethan's belief about the exclusions (EU, UK, South Korea) is confirmed.

Terms that matter for KINETIC:
- Commercial use is allowed: royalty-free, worldwide except the three exclusions (section 2), and Tencent claims no rights in Outputs (6.d: "Tencent claims no rights in Outputs You generate. You and Your users are solely responsible for Outputs and their subsequent uses."). Models we generate may therefore be used in a commercial game.
- User limit (section 4): if on the release date (January 21, 2025) the monthly active users of all products or services made available by or for the licensee were over 1 million in the preceding calendar month, a separate Tencent licence is needed. Ethan has no product near that on that date, so this does not bind us.
- Notice and credit (sections 3.d and 3.e): any distribution of the Hunyuan Works themselves (the model or code) needs a copy of the agreement and a Notice file. For a product that uses them (a game) the licence asks the provider to be named and to state that Tencent is not affiliated or endorsing, and the Tencent name or marks must not be used to imply endorsement. Keep a small credits line: "Some models were generated with Tencent Hunyuan3D 2.0 and edited by KINETIC. Tencent is not affiliated with or endorsing KINETIC." (Treat this as a recommendation for a lawyer to confirm before release.)
- 5.b: "You must not use the Tencent Hunyuan 3D 2.0 Works or any Output or results of the Tencent Hunyuan 3D 2.0 Works to improve any other AI model". So never feed Hunyuan outputs into training or fine-tuning of any model (including Kimodo or any texture model).
- AUP item 12 (machine generated content placed in any public context must be conspicuously identified as machine generated): the Approve models page, the store page and the credits should say the character models are AI generated.

Two risks that Ethan should decide on (flagged; do not block development in Canada):
1. Section 5.c: "You must not use, reproduce, modify, distribute, or display the Tencent Hunyuan 3D 2.0 Works, Output or results of the Tencent Hunyuan 3D 2.0 Works outside the Territory." Read literally, a game that contains Hunyuan Output cannot be distributed to or displayed in the EU, UK or South Korea. Generating in Canada is fine; shipping those models to players in those regions is not covered. Mitigation that costs little now: tag every generated asset in models\manifest.json with source = hunyuan3d, so they can be replaced by hand-built or CC0 models before an EU or UK release, or region-lock, or ask Tencent (hunyuan3d@tencent.com is the licensing contact in section 4). The soldier and technicians are the exposed assets.
2. Acceptable Use Policy item 19: "For military purposes". KINETIC is a military-themed entertainment game, not a military use of the model, and the natural reading of the clause is use by or for armed forces. The wording is not defined, though, and the licence is governed by Hong Kong law (section 9). Low risk, but Ethan should know. Keeping the prompts and sheets about a fictional game (not real weapons systems or a real force) is the safe posture.

Other facts: the shipped api_server.py in the repo still carries an older header naming a "NON-COMMERCIAL" licence; the LICENSE file above is the governing text on both the GitHub and Hugging Face pages. Check the LICENSE file again whenever the weights are updated (2.1 and 2.5 use different terms and are not part of this decision).

Verdict: OK to install and use in Canada for KINETIC's development and for commercial use of outputs inside the Territory, with the two flagged risks above recorded for the release plan. Free, no paid service.

## 7. Optional: Blender Lab official Blender MCP

Repository: projects.blender.org/lab/blender_mcp (GPL 3 or later, official Blender Lab project, an add-on plus a small MCP server). Use only if it can run headless on Ethan's PC with no window (a Blender launched through run-blender.ps1 with the add-on enabled by script, socket bound to 127.0.0.1) and does not take focus. Test once in a throwaway session; if it needs a visible Blender window, skip it and say so in the job report. Nothing in sections 2 to 5 depends on it, because every step is already a headless script. If adopted: loopback only, no remote access, no outside network, and it never touches the repo or any secret.

## 8. Job order (suggestion)

1. Numbers-first redo of the SMG reference (parts.json, view set, one part per prompt) so Ethan can approve the render.
2. clip_check.py written once (Blender side) and wired next to kimodo_validate.gd; run on the sprint and the first k04 clips.
3. Hunyuan3D local server and watchdog (specs/hunyuan3d-local-server.md), then the soldier turnaround, then technicians, then props.
4. cleanup_generated.py, split and weights scripts, pose_test.py.

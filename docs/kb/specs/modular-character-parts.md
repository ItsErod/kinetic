# Modular character parts (soldier kit), spec

Added Dec 14, 2026, about 4:40 PM ET by KINETIC Art. Ethan's order (Dec 14, 4:06 PM, via the lead): modular character parts made with Hunyuan3D, 2 options per slot (helmet, vest and chest rig, arms and gloves, legs and boots, face or mask), all fitting ONE shared base soldier body with the same scale, origin and attach points so swaps line up. Cleanup on local workers: fit to the base, smoothing, LODs, weights onto the shared rig. Each part carries a small stat tradeoff; art leaves a stats placeholder and the code side fills it.

Related: [hunyuan-asset-manifest.md](hunyuan-asset-manifest.md) (tags, credits, no training), [hunyuan3d-local-server.md](hunyuan3d-local-server.md) (job flow), [../briefs/player-model.md](../briefs/player-model.md) (light tactical runner look, team accents, first person body), [../modeling-reference.md](../modeling-reference.md) (team trim mask convention). Worker brief: kinetic-refs\pipeline\briefs\hunyuan_char_parts.md on the PC.

## 1. Shared base body

- File: kinetic-refs\assets\models\player\player_rigged.glb (pm02 output; box copy /workspace/kinetic-viewer/glb/models/player_rigged.glb, md5 2904638168b0a005c5bc314531adc693). Mesh base_body_mesh, CC0 Human Base Meshes v1.4.1 body, 7,800 tris, one skin PlayerRig with 64 joints: the 56 bones of Godot's SkeletonProfileHumanoid, 4 sockets (camera_socket, weapon_r, weapon_l, tablet_mount) and 4 IK helpers.
- Why this one: it is the only real, skinned, full-size body we have, its bone names are the humanoid names the Kimodo clips use, and soldier.glb (pm03) is built on the same body. The 19-bone soldier_body.gd rig is a code-built proxy; its 19 bone names are a subset of PlayerRig, so the 19-track clips drive PlayerRig by name (UpperChest, Toes, fingers, Jaw and Eyes stay at rest).
- Base for the kit: base_body_modular.glb, made once from player_rigged.glb in the cleanup lane (no new sculpting): same mesh, same skin, two materials (skin on the head and neck above y 1.53, charcoal undersuit #3B3C39 everywhere below, mock neck to y 1.53), and three hideable regions split into their own skinned mesh objects so the game can turn them off when a part covers them: base_scalp (165 verts), base_hands (1,139 verts), base_feet (1,196 verts); the rest is base_main. Any gap between parts therefore shows undersuit, never bare skin.
- Space: metres, glTF and Godot axes (+Y up, the character faces -Z, anatomical left is -X). Origin (Root) on the floor between the feet. Rest pose is the exported A pose. Base bounds x -0.705..0.705, y 0..1.80, z -0.175..0.136.

Key rest positions (world, metres):

| bone | x | y | z |
| --- | --- | --- | --- |
| Hips | 0.000 | 0.950 | 0.006 |
| Spine / Chest / UpperChest | 0.000 | 1.060 / 1.190 / 1.330 | -0.019 / -0.015 / -0.004 |
| Neck / Head | 0.000 | 1.490 / 1.610 | 0.007 / -0.005 |
| LeftEye (= camera_socket) | -0.032 | 1.675 | -0.112 |
| LeftUpperArm / LeftLowerArm / LeftHand | -0.180 / -0.400 / -0.570 | 1.470 / 1.248 / 1.072 | 0.013 / 0.023 / -0.041 |
| LeftUpperLeg / LeftLowerLeg / LeftFoot / LeftToes | -0.110 / -0.142 / -0.188 / -0.242 | 0.915 / 0.500 / 0.090 / 0.030 | 0.009 / 0.030 / 0.059 / -0.054 |
| tablet_mount | -0.554 | 1.137 | -0.029 |
| weapon_r | 0.593 | 1.005 | -0.062 |

Right side mirrors the left on x (within 3 mm). Full list: char_parts_fit.json beside the worker brief.

## 2. Slot table

Every part is modelled in place on the base in the rest pose, so its origin is the base origin (0, 0, 0), not the bone. "Attach bone" is the primary bone recorded in meta.json; the mesh itself is skinned to PlayerRig.

| slot | options (A / B) | attach bone | slot box min (x, y, z) m | slot box max (x, y, z) m | box size m | hide on base | standoff | tri budget |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| helmet | A high-cut, low flat NVG plate, ear pro cups / B full-cut over the ears, short half-height smoked eye visor | Head (rigid, 1.0) | -0.135, 1.54, -0.22 | 0.135, 1.85, 0.12 | 0.27 x 0.31 x 0.34 | base_scalp | 1.0 to 1.5 cm | 8k |
| vest | A slick slim plate carrier / B open-sided chest rig, four flat mag pouches, radio and admin pouch | Chest (skinned: Spine, Chest, UpperChest, shoulders) | -0.235, 1.00, -0.22 | 0.235, 1.53, 0.19 | 0.47 x 0.53 x 0.41 | none | 1.0 to 1.5 cm | 18k |
| arms | A fitted combat sleeves, slim elbow pads, full-finger gloves / B sleeves with hard forearm guards, upper-arm plate, knuckle gloves | LeftUpperArm + RightUpperArm (skinned: shoulder to fingers) | left -0.74, 0.89, -0.20 (right mirrored, x 0.14..0.74) | left -0.14, 1.52, 0.16 | 0.60 x 0.63 x 0.36 per side | base_hands | 0.5 to 1.0 cm | 12k (both arms) |
| legs | A slim trousers, thin knee pads, low trail boots / B cargo field trousers, hard knee guards, battle belt, tall boots | Hips (skinned: Hips, legs, feet, toes) | -0.32, 0.00, -0.17 | 0.32, 1.11, 0.17 | 0.64 x 1.11 x 0.34 | base_feet | 0.5 to 1.0 cm (boots up to 2.5 cm, soles on y 0) | 18k |
| face | A knit face and neck cover up to under the eyes / B hard lower half-face respirator with one cheek filter | Head (rigid above y 1.56, blends to Neck below) | -0.12, 1.46, -0.23 | 0.12, 1.67, 0.10 | 0.24 x 0.21 x 0.33 | none | 0.5 to 1.0 cm | 6k |

Base regions the boxes were measured from (dominant-weight vertices of player_rigged.glb, Dec 14): head above y 1.66: x +-0.097, y 1.66..1.80, z -0.14..0.075. Lower face: x +-0.092, y 1.49..1.665, z -0.159..0.075. Torso: x -0.189..0.184, y 1.042..1.538, z -0.140..0.136. Arm and hand per side: |x| 0.15..0.705, y 0.916..1.50, z -0.175..0.133. Hips, legs, feet: x +-0.293, y 0..1.071, z -0.127..0.133.

## 3. Seams and layering (so any combination closes)

Layer order, inside out: base (undersuit) < legs, arms sleeves, face < gloves (over the sleeve cuff) < vest (over the belt and the sleeve tops) < helmet.

- Waist: vest hem at or below y 1.05; trousers waistband top at y 1.08 to 1.10. At least 3 cm overlap, vest outside.
- Wrist: glove cuff covers the sleeve end for at least 3 cm along the forearm.
- Shoulder: the sleeve top runs at least 2 cm under the vest shoulder strap line.
- Neck: undersuit mock neck to y 1.53, skin above. Face A covers the neck to y 1.47; face B leaves it.
- Helmet and face: helmet B rim sits at least 1 cm clear of the face B shell and the face A top edge.
- Left forearm: keep a 2 cm clearance band on the back of the left forearm around tablet_mount (x -0.60..-0.50, y 1.09..1.19) for the wrist tablet. Arms B's left forearm guard stops short of it or becomes the tablet cradle.
- First person: helmet and face parts ride the Head bone only, so the first person Head scale (0.001, layer 19) hides them with the head. No helmet or face geometry may be weighted to Neck or Chest above y 1.56.

## 4. Look

Team neutral, grounded near-future military, light tactical runner (player-model.md, Dec 14 12:59 PM): charcoal #2C2C31, slate #454A56, olive #4A4F3A, dull sand #8C8470, gunmetal; matte, worn, scuffed. No neon, no glow, no logos, no markings, no third-party art. No full face cover, no NVG tower, no pauldrons. Team colour only through the mask: at most one thin accent per part (helmet band, carrier edge strip, upper-arm band; legs and face none), COLOR_0 red = 1 on the accent and a separate material slot team_emissive on that accent only, at most about 3 percent of the part surface. Parts ship neutral.

## 5. Generation (Hunyuan3D 2.0, local server on the PC)

- One job per part, single-image mode, input models-review\part_<slot>_<option>\input\views\front_rgba.png (1024 px, about 86 percent fill, background removed). Input views were made by KINETIC Art with an image generator from written prompts; no third-party art, no SM-237 or DissonantVoid material.
- Settings: octree_resolution 380, steps 50, face_count 40000, seed 1234, texture (Hunyuan3D-Paint) on when VRAM allows, else shape only and note it. Builds and tests keep the GPU first (gpu-busy.flag, pipeline\gpu-lock.ps1; the watchdog pauses Hunyuan).

## 6. Cleanup (Blender, local workers, through run-blender.ps1 or the Xeon CPU)

For each part, in one background session:
1. Import the Hunyuan glb (1 unit across, Y up). Rotate so the part faces -Z (glTF), apply transforms. Keep an untouched copy as SRC.
2. Isolate: delete loose bits under 0.5 percent of the tris unless they touch the main shell. Remove the caps that close garment openings (neck, arm holes, waist, sleeve tops) so the part is an open shell.
3. Align to the slot box: uniform scale on the dominant axis (height for vest, arms, legs; width for helmet and face), then translate into the box. Arms: split at x = 0 and align each side to its own box; if one side is cleaner, mirror it.
4. Joint fit: lattice per limb so knee, ankle, elbow and wrist line up with LowerLeg, Foot, LowerArm and Hand of the base (tolerance 1.5 cm). Boot soles on y = 0.
5. Fit to the body: Shrinkwrap (target base_body_modular, Nearest Surface Point, Outside Surface, offset = slot standoff 0.5 to 1.5 cm) on the inner layer only (vertices within 3 cm of the base), then a Corrective Smooth to carry the outer detail (pouches, plates, rails) along. Nothing may sit more than 0.5 cm inside the base.
6. Smooth: voxel remesh at 4 to 6 mm if the shell is grainy, Corrective Smooth (factor 0.5, 4 to 6 iterations, sharp edges over 50 degrees pinned), Weighted Normal, smooth by angle 35 degrees.
7. Decimate to budget (collapse, triangulate). LOD0 100 percent, LOD1 50 percent, LOD2 25 percent of the budget.
8. UV (Smart UV Project, angle 66, margin 0.003), one 2048 atlas per part; bake colour (if painted) and normal from SRC.
9. Weights: parent to a copy of PlayerRig (identical 64 joints, rest and inverse bind matrices from player_rigged.glb), Data Transfer from base_body_modular (vertex groups by name, Nearest Face Interpolated), Normalize All, Limit Total 4, Clean 0.01. Helmet: Head 1.0. Face: Head 1.0 above y 1.56, data transfer below.
10. Team mask: COLOR_0 red on the one accent, team_emissive slot on it.
11. Export part_<slot>_<option>.glb: three skinned meshes part_<slot>_<option>_LOD0, _LOD1, _LOD2, the PlayerRig armature, no animations, +Y up, no collision (the character capsule handles it). Then write meta.json LAST (meta.json.tmp, then rename).

## 7. meta.json (models-review\part_<slot>_<option>\)

```json
{
  "id": "part_helmet_a", "name": "Helmet A (high-cut, low NVG plate)", "category": "character_part",
  "slot": "helmet", "option": "a", "attach_bone": "Head", "base": "base_body_modular.glb (from player_rigged.glb)",
  "rig": "PlayerRig 64 joints", "origin": "base origin, feet on floor, faces -Z",
  "slot_box_m": {"min": [-0.135, 1.54, -0.22], "max": [0.135, 1.85, 0.12]},
  "hides": ["base_scalp"], "budget": 8000, "tris": {"lod0": 0, "lod1": 0, "lod2": 0},
  "team_mask": "COLOR_0 red, team_emissive slot", "source": "hunyuan", "hunyuan_run": "<run folder>",
  "settings": {"octree": 380, "steps": 50, "paint": true},
  "stats": {"armor": null, "mobility": null, "notes": "placeholder, code side fills"},
  "version": 1, "status": "pending", "created": "<local ISO with offset>", "notes": ""
}
```

## 8. Acceptance (per part, and for the kit)

- Part sits inside its slot box (bounds checked by script, 1 cm tolerance).
- No intersection with the base body deeper than 0.5 cm in the rest pose (signed distance sample over the part vertices).
- Tris at or under budget for LOD0; LOD1 and LOD2 within 10 percent of 50 and 25 percent.
- Swap test: all 32 combinations (2 options x 5 slots) render on the base, front and back, without gaps at the seams in section 3 (undersuit may show only where the design leaves it open, such as the sides of vest B).
- Deform test: weights deform cleanly in a test pose (arms raised 90 degrees, deep knee bend and a slide frame from the Kimodo clips): no candy wrapping at elbows and knees, no part separating from the body by more than 2 cm, no poke-through deeper than 0.5 cm.
- Look: muted palette only, no glow outside team_emissive, no logos or text.
- meta.json has source=hunyuan and the stats placeholder; a manifest row per published part in hunyuan-asset-manifest.md.

## 9. Status

- Dec 14, 2026: input views for all 10 parts done (box /workspace/kinetic-review/models/turnarounds/part_<slot>_<option>/views/, PC models-review\part_<slot>_<option>\input\views\). Contact sheet: /workspace/kinetic-review/models/turnarounds/char_parts_inputs_sheet.png. No Hunyuan job submitted yet; the brief queues them after the helmet, technician and couch batch.

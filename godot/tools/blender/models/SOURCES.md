# Player base body, pm01

Prepared: 2026-12-13. Built, reviewed and imported: 2026-12-14 (see Build record).

| Source | URL | License | Acquisition date |
| --- | --- | --- | --- |
| Blender Human Base Meshes asset bundle, realistic male | https://www.blender.org/download/demo-files/ (Asset Bundles) | CC0 1.0 | 2026-12-14 (v1.4.1, receipt bundle_source.json) |
| MakeHuman local human export, fallback only | https://static.makehumancommunity.org/about/license.html | CC0 1.0 for exported human meshes | Pending |

License: https://creativecommons.org/publicdomain/zero/1.0/

Use the CC0 base human only. A MakeHuman fallback must exclude third party
clothing, hair and other assets with separate licenses. Do not copy the
MakeHuman program into the project. Check the downloaded bundle's license
before distributing its contents.

The downloader discovers the ZIP link from Blender's official demo page.
It stores the archive, extracted Blender files and a receipt with the resolved
source URL, UTC acquisition time and SHA-256 under:

`C:\Users\ethan\kinetic-refs\assets\source\human_base_meshes\`

An existing `--source-blend` must match a file in that recorded archive.
If downloading fails, `--makehuman-blend` accepts an existing CC0 MakeHuman
export under `C:\Users\ethan\kinetic-refs\assets\source\`. It does not
generate a substitute figure or silently change source after a modeling error.

## Background build

Requires `kinetic_lib.py` and `kinetic_mats.py` from `blender-pipeline` beside
`make_player_body.py`, or on the wrapper's `-LibDir` path. Run Blender only
through `C:\Users\ethan\kinetic-refs\pipeline\blender\run-blender.ps1`.
The script must run in an environment allowed to write the external asset
folders and access Blender's download server.

1. Acquire the official bundle without starting Blender:

   ```powershell
   python godot/tools/blender/make_player_body.py --download-only
   ```

2. Choose the realistic human library from the printed paths, then inspect
   its object names in background mode:

   ```powershell
   & C:/Users/ethan/kinetic-refs/pipeline/blender/run-blender.ps1 `
     -Script "$PWD/godot/tools/blender/make_player_body.py" `
     -ScriptArgs @('--source-blend', '<absolute bundle blend path>', '--list-source')
   ```

3. Select the complete realistic male mesh. Confirm its original forward
   axis and straight-arm angle below horizontal. Build with those measured
   values; object names and the original pose are deliberately not guessed:

   ```powershell
   & C:/Users/ethan/kinetic-refs/pipeline/blender/run-blender.ps1 `
     -Script "$PWD/godot/tools/blender/make_player_body.py" `
     -Out C:/Users/ethan/kinetic-refs/assets/models/player -Res 1024 `
     -ScriptArgs @('--source-blend', '<absolute bundle blend path>',
       '--body-object', '<realistic male object name>',
       '--source-forward=<measured axis>',
       '--source-arm-down', '<0 for T pose or measured angle up to 80>')
   ```

Forward choices are `+Y`, `-Y`, `+X` and `-X`, with Blender Z up. Use the
equals form, for example `--source-forward=-Y`, for a negative axis.

Shoulder defaults are 0.18 m from the centre and 1.47 m above the soles after
normalizing the source to 1.80 m. Use `--shoulder-x` and `--shoulder-height`
to match the source. These are modeling inputs, not measured acceptance
results. Inspect shoulder deformation, hands, proportions and both arms in
the preview. A source with bent elbows or a non-neutral pose needs preparation
before this rest-mesh build. Rigging and gear are separate jobs.

The script makes a restrained torso adjustment, fits each arm axis in the
frontal plane, rotates each whole arm rigidly about its fitted shoulder
joint to 45 degrees below horizontal (legs and feet are guarded and must not
move), checks that both arms match and that the toes point to Blender +Y, preserves the head and hands, and enforces
6,000 to 9,000 triangles on the final base surface. It creates one UV tile
with padded islands and one packed 2048 texture set: neutral matte albedo,
baked tangent-space normals and AO/roughness/metallic. Blender +Y forward
exports to Godot -Z forward. Final height is 1.80 m and the lowest sole is
at ground level, with the origin centred between the feet.

## Outputs and acceptance

All assets stay under `C:\Users\ethan\kinetic-refs\assets\models\player\`:

- `base_body.blend`, editable rest surface with packed maps.
- `base_body.glb`, embedded textures, one LOD0 mesh.
- `base_body_preview.png`, 1024 square neutral grey preview through
  `kinetic_lib.render_preview`. The library also writes a thumbnail and
  preview metadata.
- `base_body.json`, actual exported triangle count, material, map sizes,
  source hashes, license, date, bounds and validation status.

The generator checks the GLB header, embedded textures, UV presence and
exported triangle count. These checks do not replace the headless Godot
import or visual review. The manifest records Godot import as `not_run`
and visual pose review as `required`; update both after review and import. Soldier LODs are produced
after gear is added, not by this body-only job.

Required preview path for the eventual commit message body:

`C:\Users\ethan\kinetic-refs\assets\models\player\base_body_preview.png`

## Build record (pm01b, 2026-12-14)

Source: Human Base Meshes bundle v1.4.1,
`C:\Users\ethan\kinetic-refs\assets\source\human_base_meshes\human-base-meshes-bundle-v1.4.1\human_base_meshes_bundle.blend`,
from https://download.blender.org/demo/asset-bundles/human-base-meshes/human-base-meshes-bundle-v1.4.1.zip
(archive SHA-256 811f43accbb31a88266d932f8f5563b2d13586fca0ba2693aad1f5fe582b3515).

Measured source object `GEO-body_male_realistic`: MULTIRES modifier (removed,
base level used), 10582 verts, 21160 tris, 1.69 m tall, faces Blender -Y
(toes and nose point to -Y; an earlier build with `+Y` came out backwards in
Godot), straight arm about 67 to 70 degrees below horizontal (line fit 66.95
on both sides, natural elbow bend about 17 degrees).

Working command (Blender 5.3.1, background, one session):

```powershell
& C:\Users\ethan\kinetic-refs\pipeline\blender\run-blender.ps1 `
  -Script C:\Users\ethan\kinetic-refs\pipeline\blender\player-stage\make_player_body.py `
  -Tool pm01 -TimeoutMinutes 25 `
  -ScriptArgs @('--source-blend', 'C:\Users\ethan\kinetic-refs\assets\source\human_base_meshes\human-base-meshes-bundle-v1.4.1\human_base_meshes_bundle.blend',
    '--body-object', 'GEO-body_male_realistic', '--source-forward=-Y', '--source-arm-down', '70')
```

The staging folder holds copies of `kinetic_lib.py` and `kinetic_mats.py`
beside the script (PYTHONPATH is not honoured). The glTF exporter in Blender
5.3 accepts `export_image_format` AUTO, JPEG, WEBP or NONE; PNG fails.

Result: 7800 tris, 2048 albedo, normal and ORM maps, 1.80 m, soles at 0,
width 1.41 m, arms 43.2 degrees below horizontal on both sides, faces Godot -Z.
Headless Godot 4.8 import: no errors, no warnings
(`C:\Users\ethan\kinetic-refs\hub-logs\player-model\pm01b-godot-import.log`).

Preview: `C:\Users\ethan\kinetic-refs\assets\models\player\base_body_preview.png`

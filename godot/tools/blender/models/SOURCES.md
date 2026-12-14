# Player base body, pm01

Prepared: 2026-12-13. Asset acquisition and visual validation are pending.

| Source | URL | License | Acquisition date |
| --- | --- | --- | --- |
| Blender Human Base Meshes asset bundle, realistic male | https://www.blender.org/download/demo-files/ (Asset Bundles) | CC0 1.0 | Pending |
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
       '--source-arm-down', '<0 for T pose or measured angle up to 45>')
   ```

Forward choices are `+Y`, `-Y`, `+X` and `-X`, with Blender Z up. Use the
equals form, for example `--source-forward=-Y`, for a negative axis.

Shoulder defaults are 0.18 m from the centre and 1.47 m above the soles after
normalizing the source to 1.80 m. Use `--shoulder-x` and `--shoulder-height`
to match the source. These are modeling inputs, not measured acceptance
results. Inspect shoulder deformation, hands, proportions and both arms in
the preview. A source with bent elbows or a non-neutral pose needs preparation
before this rest-mesh build. Rigging and gear are separate jobs.

The script makes a restrained torso adjustment, rotates the arms toward
45 degrees below horizontal, preserves the head and hands, and enforces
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
import or visual review. The manifest explicitly records Godot import as
`not_run` and visual pose review as `required`. Soldier LODs are produced
after gear is added, not by this body-only job.

Required preview path for the eventual commit message body:

`C:\Users\ethan\kinetic-refs\assets\models\player\base_body_preview.png`

Current session: the external asset folder and Git metadata are outside the
writable sandbox, and the Blender website connection failed. No download,
Blender build, model import, merge or inbox handoff has been completed.
No source mesh or generated binary was added to the repository. Only after
the actual build, review, headless Godot import and merge to
`blender-pipeline` should the kb inbox announce that pm01 is ready for pm03.

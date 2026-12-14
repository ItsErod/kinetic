# KINETIC CC0 material library (KA-8)

Status: staged on Ethan's PC, synced on demand, never committed. Written for godot-port at 96b84c2 and later (material_lib.gd, decal_scatter.gd). Textures are CC0 1.0 from ambientCG and Poly Haven only, plus original generated decals. No em dashes, no neon, grim overcast grading is done in the engine, not baked into the textures.

## Where things live

- Staging on the PC: `C:\Users\ethan\kinetic-refs\assets\materials\`
  - `cc0\<key>\` full 4K source sets (35 materials, 32 decals, 3 grime overlays, 1 amber paint tile, files: albedo, normal_gl, roughness, ao, metallic, height, opacity where the source has them)
  - `game\textures\` game-ready layout that the code loads (see below), 15 folders plus decals
  - `godot\<key>.tres` one StandardMaterial3D per surface key (72 files)
  - `MANIFEST.txt`, `CREDITS.md`, `surface_keys.txt`, `sync-materials.ps1`, `tools\` (the scripts that built it)
- Never in the repo. Normal maps are OpenGL (+Y up), the Godot convention.

## Sync script

```
powershell -NoProfile -ExecutionPolicy Bypass -File C:\Users\ethan\kinetic-refs\assets\materials\sync-materials.ps1 -Godot <checkout>\godot [-IncludeLibrary]
```

- Default copies only the game-ready textures to `<checkout>\godot\assets\local\textures\`, which is exactly `res://assets/local/textures/`, the path `material_lib.gd` (TEXTURE_PATH) and `decal_scatter.gd` (DECAL_DIR) load from.
- `-IncludeLibrary` also copies the 4K source sets to `assets\local\materials\cc0\` and the 72 .tres files to `assets\local\materials\` (res://assets/local/materials/<key>.tres). Slower to import, not needed by material_lib.gd.
- It runs at BelowNormal priority, only replaces older files, deletes nothing, and writes `.import` stubs (see Import) so a headless import produces VRAM compressed textures with mipmaps and the normal-map flag.
- It prints a WARNING when the checkout does not git-ignore assets/local (see Known gap).

## File naming that material_lib.gd expects

`res://assets/local/textures/<folder>/<folder>_albedo.png`, `<folder>_normal.png` (OpenGL), `<folder>_orm.png` (R = AO, G = roughness, B = metallic). The code sets roughness and metallic to 1.0 when an ORM map is present, and uses 4K tiles. All 15 folders below ship with all three maps.

| material_lib.gd surface | folder (texture set) | library set it comes from |
|---|---|---|
| `concrete_floor` | `concrete_floor` | `concrete_floor` |
| `concrete_wall (alias concrete)` | `concrete_board` | `concrete_board` |
| `concrete_dark` | `concrete_scorch` | `concrete_dark` |
| `asphalt` | `asphalt` | `asphalt_cracked` |
| `metal_painted (alias metal)` | `metal_painted` | `metal_painted_olive` |
| `metal_stained (alias steel)` | `steel_stained` | `metal_steel_dark` |
| `metal_rusty` | `steel_rust` | `metal_rust` |
| `gunmetal` | `gunmetal` | `metal_brushed` |
| `grate` | `grate` | `grate_walkway` |
| `rubber` | `rubber` | `rubber_mat` |
| `plastic_dark` | `plastic_dark` | `plastic_dark` |
| `wood_pallet` | `wood_pallet` | `wood_pallet` |
| `fabric_tech` | `fabric` | `fabric_tech` |
| `leather_worn` | `leather` | `leather_worn` |
| `dirt` | `dirt` | `dirt_dark` |
| `glass_dirty, red, blue` | `(none, flat colour)` | `(not in the library)` |

Decals: `res://assets/local/textures/decals/*.png` (RGBA, max 1024 px). decal_scatter.gd picks a file by substring of its name (`grime`, `streak`, `scorch`, `oil`) and keeps only the alpha, so the shipped names are grime_01..03, streak_a..e, scorch_01..04, oil_01..03 (puddle shapes). The last file in sorted order wins for each kind. Other decals ship for hand placement: bullethole_01..04, hazard_amber_wide, hazard_amber_narrow, hazard_amber_block, hazard_faded, marking_worn, marking_vehicle, marking_grid, concrete_damage, stencil_sector, stencil_exit, stencil_noentry, stencil_bay, stencil_id, stencil_ammo, stencil_caution, stencil_lvl. No file is named *atlas*, because decal_scatter.gd treats any alpha file with that word as a 2x2 mask sheet.

## Surface-type keys (library keys, for the code-side assignment brief)

Use these in the `.tres` set (res://assets/local/materials/<key>.tres, uv1 triplanar world-space, uv1_scale = 1 / tile). material_lib.gd keys above stay the canonical in-game names. Where they differ, follow the code (table above); the extra library keys are available by adding rows to SURFACES.

| key | source | res | tile | size | use |
|---|---|---|---|---|---|
| `concrete_worn` | ambientCG Concrete042A | 4K-JPG | 2.0 m | 78 MB | default wall and floor concrete, worn and stained |
| `concrete_dark` | ambientCG Concrete032 | 4K-JPG | 2.0 m | 94 MB | dark stained concrete for lower walls, bunker interiors |
| `concrete_board` | ambientCG Concrete041A | 4K-JPG | 2.0 m | 77 MB | brutalist board-formed concrete (megastructure and tower walls, big blocks) |
| `concrete_panel` | ambientCG Concrete007 | 4K-JPG | 2.0 m | 57 MB | poured panels with tie holes (hub and arena walls, parapets) |
| `concrete_breach` | ambientCG Concrete042C | 4K-JPG | 2.0 m | 81 MB | blasted concrete with exposed rebar (use near breaches and cover that took hits) |
| `concrete_floor` | Poly Haven concrete_floor_worn_001 | 4K-JPG | 2.0 m | 16 MB | worn floor slab for interior floors |
| `concrete_hangar` | Poly Haven hangar_concrete_floor | 4K-JPG | 2.0 m | 46 MB | dark hangar floor, large bay floors |
| `metal_painted_olive` | Poly Haven green_metal_rust | 4K-JPG | 1.5 m | 20 MB | olive drab military paint, crates, doors, pipes |
| `metal_painted_grey` | ambientCG PaintedMetal012 | 4K-JPG | 1.5 m | 78 MB | chipped grey-green painted steel (albedo is tinted down from near white), panels, lockers |
| `metal_hazard_stripe` | ambientCG PaintedMetal016 | 4K-JPG | 1.5 m | 102 MB | weathered hazard stripe painted plate (dulled yellow), edges of platforms |
| `metal_sign_danger` | ambientCG PaintedMetal017 | 4K-JPG | 1.5 m | 91 MB | DANGER DO NOT ENTER painted plate, use on single quads as a sign, not tiled |
| `metal_steel` | ambientCG MetalPlates002 | 4K-JPG | 2.0 m | 34 MB | bare riveted steel plates, structural panels |
| `metal_steel_dark` | ambientCG Metal038 | 4K-JPG | 1.5 m | 46 MB | dark scuffed gunmetal steel |
| `metal_brushed` | ambientCG Metal010 | 4K-JPG | 1.5 m | 56 MB | dark brushed steel, equipment cases, doors |
| `metal_brushed_light` | ambientCG Metal009 | 4K-JPG | 1.5 m | 51 MB | light brushed steel (tinted down), counters, trim |
| `metal_rust` | ambientCG Metal025 | 4K-JPG | 1.5 m | 96 MB | dark rusted steel |
| `metal_rust_streaked` | ambientCG Metal023 | 4K-JPG | 1.5 m | 97 MB | rust with remnants of grey paint |
| `metal_rust_plate` | ambientCG MetalPlates010 | 4K-JPG | 2.0 m | 67 MB | heavily corroded plating with soot streaks |
| `metal_rust_flaking` | Poly Haven rusty_metal_04 | 4K-JPG | 1.5 m | 53 MB | flaking painted rust |
| `floor_diamond` | ambientCG DiamondPlate008A | 4K-JPG | 1.0 m | 67 MB | dark diamond tread plate floor (catwalks, gantries, vehicle bays) |
| `floor_diamond_light` | ambientCG DiamondPlate001 | 4K-JPG | 1.0 m | 74 MB | light grey diamond plate (albedo tinted down), service decks |
| `rubber_mat` | ambientCG Rubber004 | 4K-JPG | 1.0 m | 78 MB | black anti-slip rubber mat (ready room, hub floors) |
| `rubber_speckle` | ambientCG Rubber001 | 4K-JPG | 1.0 m | 78 MB | speckled rubber flooring |
| `rubber_tiles` | Poly Haven rubber_tiles | 4K-JPG | 2.0 m | 39 MB | black rubber tile grid |
| `roof_membrane` | ambientCG Asphalt010 | 4K-JPG | 2.0 m | 86 MB | dark roof membrane (Rooftop Yard floors) |
| `asphalt_cracked` | ambientCG Asphalt026C | 4K-JPG | 2.0 m | 90 MB | cracked asphalt |
| `asphalt_patched` | ambientCG Asphalt019 | 4K-JPG | 2.0 m | 77 MB | asphalt with a repaired patch |
| `asphalt_wet` | ambientCG Asphalt025C | 4K-JPG | 2.0 m | 88 MB | wet-looking dark asphalt (low roughness), wet patches and drainage areas |
| `dirt_debris` | ambientCG Ground110 | 4K-JPG | 2.0 m | 89 MB | dirt and loose debris, ground near breaches |
| `dirt_dark` | ambientCG Ground048 | 4K-JPG | 2.0 m | 104 MB | dark soil and dirt |
| `plastic_dark` | ambientCG Plastic011 | 4K-JPG | 1.0 m | 42 MB | dark plastic (equipment cases, crates, housings) |
| `wood_pallet` | ambientCG Planks020 | 4K-JPG | 1.0 m | 65 MB | weathered wooden planks and pallets |
| `leather_worn` | ambientCG Leather030 | 4K-JPG | 1.0 m | 81 MB | worn dark leather (seats, straps, locker benches) |
| `fabric_tech` | ambientCG Fabric066 | 4K-JPG | 1.0 m | 98 MB | olive-grey technical fabric (cots, tarps, bags) |
| `grate_walkway` | ambientCG MetalWalkway007 | 4K-JPG | 1.0 m | 28 MB | dark metal grate walkway (catwalks, drains); an opacity map exists in the set for alpha-scissor use |

Other keys: `paint_amber_chipped` (chipped dull amber over steel tile, non-emissive, triplanar 1 m), `paint_amber_edge` (flat dull amber 0.40/0.265/0.06, rough 0.82, no emission, for climbable edge strips), `overlay_grime_01..03` (tileable alpha grime for a second pass or next_pass), and the decals below.

### Suggested assignment (matches the art direction)

- Hub walls: concrete_panel and concrete_worn; megastructures and big blocks: concrete_board; lower walls and bunker: concrete_dark.
- Floors: concrete_floor and concrete_hangar indoors; rubber_mat in ready room and locker; roof_membrane in Rooftop Yard; floor_diamond on catwalks and gantries.
- Metal: metal_painted_olive for crates, doors, pipes; metal_painted_grey for lockers and panels; metal_steel and metal_brushed for equipment; rust sets near breaches and old drainage.
- Battle wear (medium): concrete_breach on blasted faces, dirt_debris and scorch decals around breaches, bullet holes on cover, streak and grime decals under pipes and vents. Wet: asphalt_wet plus puddle decals on yard floors.
- Climbable surfaces: a thin paint_amber_edge strip on the top edge (non-emissive), optional hazard_amber decals. Never emissive.

### Decals (original generated decals have no third-party content)

| key | source | size |
|---|---|---|
| `decal_bullethole_01` | original | 0 MB |
| `decal_bullethole_02` | original | 0 MB |
| `decal_bullethole_03` | original | 0 MB |
| `decal_bullethole_04` | original | 0 MB |
| `decal_concrete_damage` | ambientCG AsphaltDamage001 | 133 MB |
| `decal_hazard_amber_block` | original | 0 MB |
| `decal_hazard_amber_narrow` | original | 0 MB |
| `decal_hazard_amber_wide` | original | 0 MB |
| `decal_hazard_faded` | ambientCG RoadLines020C | 55 MB |
| `decal_marking_grid` | ambientCG RoadLines021C | 38 MB |
| `decal_marking_vehicle` | ambientCG RoadLines034C | 35 MB |
| `decal_marking_worn` | ambientCG RoadLines033C | 56 MB |
| `decal_puddle_01` | original | 0 MB |
| `decal_puddle_02` | original | 0 MB |
| `decal_puddle_03` | original | 0 MB |
| `decal_scorch_01` | original | 2 MB |
| `decal_scorch_02` | original | 2 MB |
| `decal_scorch_03` | original | 2 MB |
| `decal_scorch_04` | original | 2 MB |
| `decal_stains_d` | ambientCG Leaking013C | 37 MB |
| `decal_stencil_ammo` | original | 1 MB |
| `decal_stencil_bay` | original | 1 MB |
| `decal_stencil_caution` | original | 1 MB |
| `decal_stencil_exit` | original | 1 MB |
| `decal_stencil_id` | original | 1 MB |
| `decal_stencil_lvl` | original | 1 MB |
| `decal_stencil_noentry` | original | 1 MB |
| `decal_stencil_sector` | original | 1 MB |
| `decal_streaks_a` | ambientCG Leaking012B | 33 MB |
| `decal_streaks_b` | ambientCG Leaking012C | 43 MB |
| `decal_streaks_c` | ambientCG Leaking019B | 69 MB |
| `decal_streaks_e` | ambientCG Leaking016A | 10 MB |

## Per-material tuning in the .tres files

World-space triplanar (uv1_world_triplanar) so adjacent boxes of any size line up; sharpness 2.0; anisotropic filtering; roughness multiplier 1.0 (asphalt_wet 0.85); metallic_specular 0.3 to 0.5 so rough dielectrics do not glow under overcast; normal scale 1.0 to 1.6 (board concrete 1.6); AO affect 0.4 to 0.6; albedo tints pull near-white sets (grey paint 0.46, light brushed steel 0.70, light diamond plate 0.62) into the grim range. Height maps are not wired (parallax is off); they are in the sets if wanted. Sets without AO got an AO map derived from height (flagged in MANIFEST.txt).

## Import

Headless import with no editor gives lossless textures with no mipmaps (the full library measured 2.36 GB imported and shimmers). sync-materials.ps1 writes stub .import files (compress/mode=2 VRAM, high quality BPTC, mipmaps on, normal flag for *_normal and normal_gl, decals lossless). *.import is already git-ignored. Cost: BPTC high quality is slow, the full library (273 maps) took about 28 minutes to import at background priority, the game-ready set (45 big maps plus 35 decals) took 415 s. Verified on godot-port 96b84c2 in a scratch project: after sync plus headless import, MaterialLib.has_set() is true for every texture-backed surface (only glass_dirty, red and blue have none by design), self_test() returns true, and concrete_wall loads 4096 x 4096 albedo and normal.

## Known gaps and notes for the code side

1. godot/.gitignore on godot-port does NOT ignore assets/local (only the root .gitignore does, and its anchored pattern does not reach godot/assets/local; the existing clips only survive because of *.glb). Verified with git check-ignore on the box clone. Add the line `assets/local/` to godot/.gitignore before anyone runs git add -A. The sync script prints a warning until that is done.
2. SURFACES tints in material_lib.gd (0.18 to 0.37 grey) were tuned for the noise fallback and multiply the real albedo. With real textures the hub will read too dark. When has_set(name) is true, lerp the tint toward white (for example tint.lerp(Color.WHITE, 0.6)) and judge the median luma (target 0.30 to 0.40).
3. The library has surfaces the code does not know yet: concrete_panel, concrete_breach, concrete_hangar, metal_hazard_stripe, floor_diamond, roof_membrane, asphalt_wet, rust variants, amber paint. Add rows to SURFACES (folder = key, ship the three PNGs by extending gamepack.py) or load the .tres via -IncludeLibrary.
4. stencil_atlas.png and its JSON for stencil_decal.gd are not generated (stencil_decal.gd only needs a dict JSON and the whole texture). The individual stencil decals are provided instead.
5. plastic_dark, leather and fabric are generic ambientCG sets, not tuned to the soldier art.
6. Third-party credit lives in CREDITS.md and MANIFEST.txt (copied to assets/local/textures on sync). Barlow Condensed (OFL) was used to render stencil lettering.

## Contact sheets

/workspace/kinetic-review/materials/materials_contact_sheet.jpg and decals_contact_sheet.jpg (Blender Cycles, overcast sky plus a soft sun, 4K sets rendered at 1K, sphere = 2 m, tints and normal scales as in the .tres). The five Props sets (plastic_dark, wood_pallet, leather_worn, fabric_tech, grate_walkway) were added after the render and are not on the sheet.

## Rebuild

tools/ in the staging folder: fetch.py (downloads and standardizes names), gen_decals.py, finalize.py, gen_tres.py, gen_docs.py, gamepack.py (game-ready layout), preview_blender.py (run through run-blender.ps1 only).

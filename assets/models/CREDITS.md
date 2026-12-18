# KINETIC third-party asset credits

Every asset below is free. Originals are kept under source/, converted GLBs under glb/.

## Poly Haven (CC0 1.0, public domain, no attribution required; credit given anyway)

Downloaded through the public API (api.polyhaven.com), glTF at 2K textures. Common changes for all: glTF + .bin + textures packed into one GLB with glTF-Transform, duplicate data deduplicated and unused data pruned. Textures already 2K, kept as is.

| Asset | Author | Source | License | Changes |
|---|---|---|---|---|
| Ammo Box | DanKit | https://polyhaven.com/a/ammo_box | CC0 1.0 | packed to GLB |
| Barrel 02 | Jorge Camacho | https://polyhaven.com/a/Barrel_02 | CC0 1.0 | packed to GLB |
| Worn Metal Rack | Luca B | https://polyhaven.com/a/worn_metal_rack | CC0 1.0 | packed to GLB |
| Steel Frame Shelves 01 | James Ray Cock | https://polyhaven.com/a/steel_frame_shelves_01 | CC0 1.0 | packed to GLB; baked x0.1 scale fix (source mesh was 10x real size) |
| Security Camera 01 | Alexander Otterbeck (Modeling & Texturing), Yann Kervran (Rigging) | https://polyhaven.com/a/security_camera_01 | CC0 1.0 | packed to GLB |
| Mounted Fluorescent Lights | Ulan Cabanilla | https://polyhaven.com/a/mounted_fluorescent_lights | CC0 1.0 | packed to GLB |
| Old Military Crate | Jack Mava | https://polyhaven.com/a/old_military_crate | CC0 1.0 | packed to GLB |
| Wet Floor Sign 01 | Fran Calvente | https://polyhaven.com/a/WetFloorSign_01 | CC0 1.0 | packed to GLB |
| Fire Alarm | Slinc | https://polyhaven.com/a/fire_alarm | CC0 1.0 | packed to GLB |
| Utility Box 01 | James Ray Cock | https://polyhaven.com/a/utility_box_01 | CC0 1.0 | packed to GLB |
| Concrete Road Barrier 02 | Amal Kumar | https://polyhaven.com/a/concrete_road_barrier_02 | CC0 1.0 | packed to GLB; decimated with meshoptimizer (ratio 0.5) |
| Rollershutter Door | MP | https://polyhaven.com/a/rollershutter_door | CC0 1.0 | packed to GLB |
| Modular Industrial Pipes 01 | Jorge Camacho | https://polyhaven.com/a/modular_industrial_pipes_01 | CC0 1.0 | packed to GLB |
| Modular Airduct Rectangular 01 | James Ray Cock | https://polyhaven.com/a/modular_airduct_rectangular_01 | CC0 1.0 | packed to GLB |

## Poly Haven HDRIs

| Asset | Author | Source | License | Changes |
|---|---|---|---|---|
| Industrial Sunset 02 (Pure Sky), 2K HDR | Sergej Majboroda (original), Jarod Guest (sky edits) | https://polyhaven.com/a/industrial_sunset_02_puresky | CC0 1.0, https://creativecommons.org/publicdomain/zero/1.0/ | CPU conversion from equirectangular HDR to half-float cubemaps at startup; dusk exposure, cool tint, dark ground bounce, GGX reflection mips and diffuse convolution |

## OpenGameArt

| Asset | Author | Source | License | Changes |
|---|---|---|---|---|
| Mk2 Grenade | LonesomeDucky | https://opengameart.org/content/mk2-grenade | CC0 | Main mk2_grenade.glb repacked with glTF-Transform (dedup, prune). 1K textures kept. The original zip also has a PSX low-poly GLB and a .blend, kept in source/oga/mk2/. |

## itch.io: Modular Warehouse Kit, Free Sample v0.2

| Asset | Author | Source | License | Changes |
|---|---|---|---|---|
| Modular Warehouse Kit Free Sample v0.2 (8 pieces: floor, wall, corner wall, column, rack bay, EUR pallet, carton box, loaded pallet) | AsetDigital | https://asetdigital.itch.io/modular-warehouse-kit-free-sample | AsetDigital custom license (source/itch/kit/WarehouseKit_FreeSample_v0.2/LICENSE-SAMPLE.txt). Textures derived from CC0 ambientCG sources (THIRD_PARTY_NOTICES.txt). | Renamed to wh_*.glb, repacked with glTF-Transform (dedup, prune of a few unused accessors). Only LOD0 is in the vendor GLBs; LOD1 and UCX collision exist only in the FBX and .blend files. |

License warning for the warehouse kit: free for commercial use and no credit required, but it forbids redistributing the files on their own or uploading them to file-sharing sites, and only allows shipping them inside a game build where they are not easy to extract. Committing these GLBs to the public GitHub repo (ItsErod/kinetic) or putting them loose in a release zip would likely break that. Keep them out of the public repo (for example a git-ignored local folder, or pack them into a Bevy asset bundle) unless AsetDigital agrees otherwise. All Poly Haven and OpenGameArt files are CC0 and safe to commit.

## Sketchfab

| Asset | Author | Source | License | Changes |
|---|---|---|---|---|
| FREE [FPS Arms] GameReady - RIGGED (arms/fps_arms_bamen.glb) | BAMEN (https://sketchfab.com/bamenwo05) | https://sketchfab.com/3d-models/free-fps-arms-gameready-rigged-296d30fc705b4dff85c2c8a2d2724e7f | CC BY 4.0 | converted to GLB, textures kept at 2K max; rig and skin unchanged. Posed in game by procedural two bone IK. |

Attribution line for the credits screen and release notes:

- "FREE [FPS Arms] GameReady - RIGGED" by BAMEN (https://sketchfab.com/3d-models/free-fps-arms-gameready-rigged-296d30fc705b4dff85c2c8a2d2724e7f), licensed under CC BY 4.0 (http://creativecommons.org/licenses/by/4.0/). Converted to GLB.

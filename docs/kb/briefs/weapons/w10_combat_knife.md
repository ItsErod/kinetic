Task w10_combat_knife: Combat knife: part id combat_knife, kit fp_knife.

FIRST PERSON WEAPON REBUILD (KINETIC, Dec 14 2026). Strata's overnight weapon models are box primitives that do not look like the locked concepts. This job rebuilds one weapon part from scratch so it reads like the concept at a glance. Read docs/kb/modeling-reference.md and docs/kb/briefs/weapons-fp.md on branch kb first (git show origin/kb:docs/kb/modeling-reference.md). The concept images are staged outside the repo in C:\Users\ethan\kinetic-refs\concept\ (locked_weapons.jpg, sidearm.jpg, hud_final.jpg); open and study the ones named below before you model anything.

ETHAN'S DESIGN CHANGES (Dec 14 2026, 8:18 AM ET). These override the concept where they differ:
1. Carbine magazine: close to a standard M4 magazine. STANAG style curved 30 round box magazine with ribbed sides, a flared base plate and the classic M4 proportions and curve (the concept's straighter polymer mag is replaced).
2. Sidearm optic: the red dot moves back to where the rear sight sits. Slide mounted optic at the rear of the slide in an RMR style cut, replacing the rear sight, with a low co-witness front sight.

HOW TO RUN BLENDER (rules, no exceptions):
- Blender only through C:\Users\ethan\kinetic-refs\pipeline\blender\run-blender.ps1, in the background, never a window, never blender.exe directly, never the Godot editor. Headless Godot only for import checks.
- Use ONE long background session per job that builds, bakes, exports and runs the compare render together. Do not make many short runs.
- The staging folder C:\Users\ethan\kinetic-refs\pipeline\blender\weapon-stage\ holds kinetic_lib.py, kinetic_mats.py and compare_render.py. Blender ignores PYTHONPATH, so copy your script there and run that copy:
  powershell -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File C:\Users\ethan\kinetic-refs\pipeline\blender\run-blender.ps1 -Script C:\Users\ethan\kinetic-refs\pipeline\blender\weapon-stage\<part>.py -Out C:\Users\ethan\kinetic-refs\assets\models\weapons\<part> -Res 2048
- Respect heavy-pause.flag and C:\Users\ethan\kinetic-tools\pipeline\presence-lib.ps1. Leave about 3 to 4 GB of RAM free while Ethan is away and about 10 GB while he is using the PC. Background priority, no focus steal, no mouse grab.

WHERE THINGS GO:
- The script goes in the repo at godot/tools/blender/weapons/<part>.py (a new folder; do not touch godot/tools/blender/models/, Strata's fix jobs sm000fix1 to sm000fix6 are editing those). If godot/tools/blender/weapons/compare_render.py is missing, copy it in from the staging folder unchanged.
- Outputs go only to C:\Users\ethan\kinetic-refs\assets\models\weapons\<part>\ (outside the repo): <part>.glb (LOD0), <part>_lod1.glb, <part>_lod2.glb (and <part>_lod3.glb when LOD0 is over 5k tris), <part>_albedo.png (sRGB), <part>_normal.png (OpenGL), <part>_orm.png (R AO, G roughness, B metallic), <part>_team.png when a mask is needed, <part>_emissive.png only for the one accent, <part>.json, <part>_preview.png, and the compare files below.
- Never commit a GLB, PNG, JPG, .blend, __pycache__ or any third party or downloaded asset. Build everything procedurally from scratch with kinetic_lib and kinetic_mats. No SM-237 or DissonantVoid material anywhere near this work.
- This job adds no game part script: do not edit godot/scripts/main.gd, .tscn files or Duet-owned files. The pre-commit lint scans the diff, so do not write the words neon, cyan or magenta in code or comments.

MODELING STANDARD (every part):
- Real world scale in meters. Weapon space: Blender Z up, +Y forward (muzzle), +X right; origin and sockets follow kinetic_lib.STANDARD_SOCKETS (bore axis z 0.040, socket_optic (0, 0.020, 0.078), socket_mag (0, 0.035, 0.000), socket_muzzle (0, 0.503, 0.040)) unless the part brief says otherwise. Apply transforms.
- Real silhouette first: block the side profile against the concept at the compare angle before adding detail. Proportions in the part brief are measured from the concept image and real reference dimensions; stay within 5 percent.
- Bevels and chamfers on every hard edge (0.4 to 1.2 mm machined edges, 1 to 2 mm on polymer, rounded polymer corners), weighted normals, no razor sharp box edges, no floating or intersecting junk geometry. Use kl.box/kl.cyl/kl.prism with bevel, booleans for cutouts, then kl.finish.
- Panel lines and cut lines only where the real object has them (receiver halves, takedown pins, slide serrations, rail slots). Clean Mirror's Edge style forms, no greeble for its own sake.
- Materials (kinetic_mats presets, tuned): worn black polymer about #1B1C1B, roughness 0.6 to 0.72, dust in crevices; cerakote or anodized aluminium dark graphite about #2B2C2D, roughness 0.45 to 0.6; parkerized or nitrided steel about #1F201F, roughness 0.45, metallic 0.85. Edge wear from the baked curvature or edge mask: scuffed lighter edges on polymer, bare silver aluminium or steel on cerakote corners and high points, honest and restrained. Matte, never glossy CGI plastic. No saturated colour except the one team accent named in the part brief, which ships neutral: vertex colour COLOR_0 red channel = 1 only on that accent, material named team_emissive, colour applied by the engine.
- UVs: kl.uv_unwrap with 6 px margins, texel density for FP hero weapons about 2048 to 4096 px per 0.3 m. Bake AO, curvature and normal (high to low via kl.lowhigh and kl.bake_maps where it helps).
- LODs: LOD1 about 50 percent, LOD2 about 15 percent, LOD3 about 5 percent for parts over 5k tris (kl.decimate, keep the silhouette and the sockets). Same textures.
- Sockets are empties named socket_* exported in the GLB and listed in <part>.json in Godot coordinates. Moving parts named in the part brief are separate objects with their pivot at the real hinge or slide point, so animations can drive them.
- <part>.json: part id, kit, tris per LOD, texture files and sizes, materials, sockets, moving parts, bounding box in meters, the compare result, the command used.

RENDER AND COMPARE GATE (end of the same Blender session, mandatory):
1. After export, call compare_render from your script: import compare_render as cr; cr.run(glbs=[...], preset='<preset>', out=r'C:\Users\ethan\kinetic-refs\assets\models\weapons\<part>\<part>_compare.png', rim='red'). It renders the exported LOD0 GLB from the concept's angle under the box studio light (neutral key and fill, team rim) and saves the side by side PNG: concept crop left, your render right, plus <part>_compare_render.png and <part>_compare_view.json. You may nudge dir and lens to line the view up with the concept (record them). Then run the second preset named in the part brief with rim='blue'.
2. Open both side by side PNGs and grade every item of the part's COMPARE CHECKLIST honestly as yes or no, judging it at a glance the way Ethan would: does it read like the concept (with Ethan's Dec 14 changes), or like boxes?
3. Pass needs: every checklist item yes, LOD0 within the tri budget, every LOD file present, every socket present, textures at the stated size. Write <part>_compare.json with verdict PASS or FAIL, each check with yes or no and one line of why, tris per LOD, dir and lens used, and the side by side file paths. The side by side PNG must be saved in both cases.
4. If it fails, fix the model and rerun the whole session, up to 3 builds in this job. If it still fails after 3 builds: keep the PNGs and the json with verdict FAIL and exactly what is wrong, then delete your new files under godot/ so the repo is unchanged (the harness records the try as failed), and reply FAIL: <one line>. Never mark a part done that does not read like the concept.
5. On pass: commit only the script (and compare_render.py if you added it). Reply DONE with the tris, the verdict and the compare PNG path.

General: no em dashes anywhere (code, comments, json, replies). No secrets in output. No force push. Never touch C:\Users\ethan\.claude.

PART SPEC: combat_knife (replaces Strata's stick knife). Concept: locked_weapons.jpg, the knife lying in front of the carbine.
Silhouette and proportions (measured on the concept: handle about 47 percent, blade about 53 percent of the length):
- Overall length 0.300: blade 0.160, bolster and guard 0.012, handle 0.128.
- Blade: wide drop point, 0.032 tall at the base, spine 0.0055 thick tapering to the tip, flat grind to a plain edge with a visible secondary edge bevel, the tip slightly above the centre line, a long swedge (false edge) on the spine toward the tip, and a fuller line running parallel to the spine. Sawback teeth on the spine from the bolster for about 40 percent of the spine length (about 10 teeth, alternating like the concept).
- Bolster and guard: steel bolster with the round screw or bolt head the concept shows at the blade to handle junction, a small lower finger guard.
- Handle: contoured polymer or G10 frame with a finger swell, two recessed textured insert panels on each side (diagonal grip texture via the normal bake), two screws, and a pommel with an oval lanyard hole about 0.010 across and a screw, exactly as the concept's rounded pommel.
Materials: blade stonewashed blackened steel (dark grey, roughness about 0.5, metallic) with the edge bevel and the teeth worn bright, scratches along the blade; handle worn black polymer or G10 with lighter edge wear; steel screws. No team colour, no glow.
Budget: LOD0 up to 12,000 tris. Textures 2048. LOD1, LOD2, LOD3.
Knife space: blade along +Y, edge down (-Z), spine up, origin at the centre of the grip. Sockets: socket_hand_r (grip centre, forward grip), socket_tip, socket_edge_mid (middle of the edge, for hit traces), socket_pommel.
Compare presets: knife_side (rim red; concept knife on the left) and part_3q (rim blue).
COMPARE CHECKLIST: (1) blade and handle silhouettes match the concept at a glance, proportions within 5 percent; (2) drop point blade with sawback teeth, swedge, fuller line and a visible edge bevel; (3) bolster with the screw head and the small guard; (4) contoured handle with recessed textured inserts and the pommel lanyard hole; (5) bevelled, smooth edges, not boxes or sticks; (6) stonewashed dark blade with bright worn edge, matte worn handle, no saturated colour; (7) within budget with every socket.

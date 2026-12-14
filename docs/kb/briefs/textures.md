# Texture sets (tx01 to tx10), added Dec 13, 2026 10:55 PM ET by the KINETIC bot

Read first: [docs/kb/modeling-reference.md](../modeling-reference.md) for the locked modeling references, tri and texture budgets, realism rules and the team trim mask convention.

Ethan's order (Dec 13, 10:5x PM ET): Blender is working, get textures made now. These jobs make tileable PBR texture sets that match the LOCKED concepts in docs/kb/concept/ (arena, soldiers, weapons, material_swatches.jpg, lighting_moodboard.jpg). Realistic Mirror's Edge 2008 look: clean, crisp, believable wear, no cartoon noise.

## Pipeline facts

- Blender 5.3.1 portable is installed on the Gaming PC. ALWAYS go through the wrapper (it pauses Ollama and the Gaming PC model on the RTX 5080 and restarts them after the last Blender run):
  powershell -NoProfile -ExecutionPolicy Bypass -File C:\Users\ethan\kinetic-refs\pipeline\blender\run-blender.ps1 -Script <script.py> -Out <outdir> -Res 2048 -ScriptArgs '--set','concrete'
  Never launch blender.exe directly. Never open a Blender window (the wrapper forces --background). Never open the Godot editor.
- Library: branch blender-pipeline, folder godot/tools/blender/ (kinetic_lib.py, kinetic_mats.py). kinetic_mats.py has the procedural material presets (anodized aluminum, parkerized steel, polymer, painted metal, rubber, fabric, concrete, lens, team strip, decal stripes). Reuse them. Do not edit kinetic_lib.py beyond adding new functions at the end.
- Output goes ONLY to the git-ignored local folder C:\Users\ethan\kinetic-refs\assets\textures\<set>\ (outside the repo, so it can never be committed). In a game worktree, tx02 creates the junction assets\local\textures pointing at it (assets/local/ is already in .gitignore). Never commit a PNG, JPG or GLB.
- Each set is tileable, 2048 x 2048, files named <set>_albedo.png (sRGB), <set>_normal.png (OpenGL, Godot reads it directly), <set>_orm.png (R=AO, G=roughness, B=metallic), <set>_emissive.png (only for emissive sets), plus <set>_height.png and a preview <set>_preview.png (1024 square, a rounded slab or sphere under 3 point studio light on neutral mid grey, NOT white). Also write <set>.json with name, resolution, tile_meters (real world size one tile covers), team (red, blue or neutral), source "procedural", date.
- Tile check: every set must pass a 2x2 tile seam test (render or numpy compare of edge pixels). Note the result in the json.
- After each set, copy the preview to the site if the upload helper exists (tx09), otherwise leave it in place; the KINETIC bot syncs previews to bots.erod.dev/models.
- Statuses and commits go on the worker's own branch as usual. Only the script and the json manifest files may be committed (json manifests under godot/tools/blender/texture_sets/), no images.

## Jobs

| Job | Machine | Title |
| --- | --- | --- |
| tx01 | Claude Code | Write godot/tools/blender/make_texture_set.py: takes --set <name>, builds a tileable procedural PBR set using kinetic_mats presets, bakes the 4 maps and height, renders the preview, writes the json, runs the seam test. Smoke test with set "concrete_smoke" at 1024 and report the preview path. |
| tx02 | Claude Code | Create the junction assets\local\textures in the game worktree, and a Godot loader godot/scripts/game/texture_sets.gd that builds a StandardMaterial3D (albedo, normal, ORM channels, emissive) from a set name and applies team color. Headless import only. |
| tx03 | Claude Code | Set: gunmetal (dark parkerized steel, subtle edge wear, fine micro scratches, roughness 0.45 to 0.6, metallic 1). For weapon receivers and barrels, see concept/locked_weapons.jpg. |
| tx04 | Claude Code | Set: worn_dark_polymer (matte black polymer, fine stipple grain, worn edges lighter grey, roughness 0.55 to 0.8). For grips, stocks, armor plates, see concept/locked_soldiers.jpg. |
| tx05 | Claude Duet | Set: concrete (board formed and panelled architectural concrete, chipped edges, stains, hairline cracks, dark cool palette from concept/locked_arena.jpg, tile 2 m). |
| tx06 | Claude Duet | Set: white_painted_panels (clean off white painted steel wall panels with seams, rivet rows, light scuffs, tile 1 m, the Mirror's Edge clean look from concept/alt_B_white_clean.jpg as a reference for the calm look, but keep the locked arena palette for everything else). |
| tx07 | Claude Duet | Set: emissive_trim (dark panel with a recessed light strip, emissive map with an HDR friendly white strip that tints per team, tile 0.5 m). |
| tx08 | Gaming PC | Set: team_red_trim (matte painted trim, #E3262E base, emissive strip variant, scuffs). Reuse the tx01 script with --team red. |
| tx08b | Gaming PC | Set: team_blue_trim (same as team_red_trim with #2E7DFF). Reuse the tx01 script with --team blue. |
| tx09 | KINETIC bot | Site: /models upload endpoint and Models gallery on bots.erod.dev (the bot does this itself). |
| tx10 | Claude Code | Contact sheet: render one 3 by 2 contact sheet of every finished set on a sphere row (contact_sheet.png in the textures folder) for Ethan's review, then wire concrete, white_painted_panels and gunmetal into the hub materials only if c93 has landed. |

Order: tx01 first (everything else needs it). tx03, tx04, tx05, tx06, tx07, tx08, tx08b can run as soon as tx01 is merged to blender-pipeline. Blender runs are serialized by the wrapper's lock, so queue them but do not run two at once.

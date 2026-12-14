# Rerouted job mv_s001_tx08b_team_blue_trim

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

FILE: godot/tools/blender/texture_sets/team_blue_trim.json
Job tx08b (texture sets, P0 visuals). Full spec: docs/kb/briefs/textures.md on branch kb (git show origin/kb:docs/kb/briefs/textures.md).
Make the tileable PBR texture set team_blue_trim: matte painted steel trim, base color #2E7DFF, light scuffs and chipped edges showing dark primer, plus an emissive strip variant in the emissive map, tile 0.5 m, 2048 px.
1. git fetch origin. If origin/blender-pipeline has godot/tools/blender/make_texture_set.py (job tx01), check out that file and godot/tools/blender/kinetic_lib.py and kinetic_mats.py from origin/blender-pipeline and run it with --set team_blue_trim --team blue. If it does not exist yet, write a small self contained godot/tools/blender/sets/team_trim.py that uses kinetic_mats.py presets ("painted" and "team strip") to bake albedo, normal, orm (R AO, G roughness, B metallic), height and emissive for a flat 1 m plane, and run that with --team blue.
2. Run Blender ONLY like this (it pauses the local models and restarts them after, it waits for its lock, never call blender.exe directly):
   powershell -NoProfile -ExecutionPolicy Bypass -File C:\Users\ethan\kinetic-refs\pipeline\blender\run-blender.ps1 -Script <script.py> -Out C:\Users\ethan\kinetic-refs\assets\textures\team_blue_trim -Res 2048 -Tool strata -ScriptArgs '--set','team_blue_trim','--team','blue'
3. Images go ONLY to C:\Users\ethan\kinetic-refs\assets\textures\team_blue_trim\ as team_blue_trim_albedo.png, _normal.png, _orm.png, _height.png, _emissive.png and preview.png. Never commit any image.
4. Commit only the script (if you wrote one) and godot/tools/blender/texture_sets/team_blue_trim.json with: name, resolution 2048, tile_meters 0.5, team "blue", base_color "#2E7DFF", source "procedural", agent "strata", date (ISO with -05:00), files list.
Never open the Godot editor or any window. No em dashes.

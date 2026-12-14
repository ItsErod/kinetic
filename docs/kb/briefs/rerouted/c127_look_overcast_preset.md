# Rerouted job c127_look_overcast_preset

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

c127_look_overcast_preset (MERGED Dec 14 2026 7:50 AM ET with the photoreal 4K spec and the old c92_v03_world_look, now one job)

Ethan: "I meant moreso the 4k realistic graphics", "Drop the whole neon stuff", "Just make it a grim place like blade runner". Art direction: a grim hazy brutalist military facility in the daytime under an overcast sky (Blade Runner 2049 mood without neon). Read docs/kb/specs/render-photoreal-4k.md on the kb branch first (git show origin/kb:docs/kb/specs/render-photoreal-4k.md), sections 0 to 7.
Queue priority 2. Main file: godot/scripts/visual/world_look.gd.
Create godot/scripts/visual/world_look.gd (extends Node3D, a part appended to PARTS in main.gd, builds in code, no class_name). It becomes the single owner of the WorldEnvironment, the overcast sun DirectionalLight3D and CameraAttributes, and it supersedes the interim part godot/scripts/visual/grim_day_look.gd (job M5801): when world_look.gd exists, remove grim_day_look.gd from PARTS and delete the file. Remove the environment code left in hub_builder.gd (_build_environment, _build_moonlight) and the _tune_environment function in hub/lighting_pass.gd so there is exactly one WorldEnvironment in the tree (add a check to tests/smoke.gd). All numbers as consts at the top.
- Sky, ambient, sun, tonemap AgX with exposure, adjustments, SDFGI, SSAO, SSIL, SSR, depth fog, volumetric fog, wide bloom, CameraAttributesPractical: use the exact values from the spec (sections 2 to 6), reading the active preset from the node in group "render_preset" (render_preset_data.gd, jobs M5810 and M5811) when present, else the Max Quality 4K values.
- Apply the grading LUT from godot/scripts/visual/grade_lut.gd (job M5812) with apply_to(env) when that file exists.
- Provide static func get_preset() -> Dictionary and func set_look(name: String) with the single look "grim_overcast_day". The rainy_neon_dusk variant, the dusk sky, purple fog and storm look are DELETED, not kept as a variant.
- Hook for ADS depth of field: func set_ads(active: bool) forwards to lens_fx.gd when present.
- Keep the red and blue team lighting exactly as it is. No magenta, cyan or purple light anywhere.
Acceptance: gate passes, exactly one WorldEnvironment, probe hub screenshot (hidden EXE, quiet mode) shows readable floors, walls and weapon with mean luminance 0.30 to 0.45 and no purple cast, path in the commit message. Commit message starts with c127.
Rules: GDScript for Godot 4.8 under godot/ only, one commit starting with c127, never open the Godot editor, automated runs use QuietMode. Never use the em dash character. Plain ASCII. No neon, no magenta, cyan or purple light, no rain, no skyline: grim hazy overcast daytime, red and blue team light is the only saturated color (docs/kb/specs/render-photoreal-4k.md on kb, section 0).

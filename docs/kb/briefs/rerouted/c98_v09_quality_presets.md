# Job c98_v09_quality_presets

Fed to Duet by the KINETIC Duet feeder (Duet must never run dry). Work on branch godot-duet, same gate and rules as your other jobs. Godot only, no Blender.

---

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.
Create godot/scripts/visual/quality_presets.gd (autoload free: a part appended to PARTS, group "quality_presets") with func apply(preset: String) for Low, Medium, High and Ultra: Low turns off SDFGI, ssil, volumetric fog, MSAA off and FXAA on, shadow size 1024 (this is the GTX 1660 90 fps target in 00-vision.md). Medium: ssao on, MSAA 2x, shadow 2048, volumetric fog low. High: the c91 and c92 settings. Ultra: sdfgi 6 cascades, volumetric fog high, shadow 8192, ssr 128 steps. Save the choice with ConfigFile user://graphics.cfg and apply on launch (default High). Expose func get_preset() -> String and signal preset_changed(name). Another worker adds the tablet settings page that calls it; add a row to the tablet page contract notes only if that doc exists.
Acceptance: gate passes, switching presets at runtime in a probe run changes the frame time in the expected direction and never errors.

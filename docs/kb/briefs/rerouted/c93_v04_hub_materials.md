> **CANCELLED Dec 14 2026 7:50 AM ET (superseded).** Do not work on this job. c92 became c127 (world_look.gd, grim hazy overcast, no neon) and c93 is replaced by the PBR upgrade jobs M5814 and the Strata texture sets. See docs/kb/specs/render-photoreal-4k.md. Duet inbox message M33 says the same.

# Job c93_v04_hub_materials

Fed to Duet by the KINETIC Duet feeder (Duet must never run dry). Work on branch godot-duet, same gate and rules as your other jobs. Godot only, no Blender.

---

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.
The hub is a 120 x 120 room made of flat colored BoxMesh. Give every surface a real PBR material through res://scripts/visual/material_lib.gd (Gaming PC job V-s02: static func get_material(kind: String, uv_scale: float = 1.0, tint: Color = Color.WHITE) -> StandardMaterial3D; kinds: concrete_floor, concrete_wall, metal_panel, metal_painted, metal_rusty, asphalt, rubber, plastic_dark, emissive_red, emissive_blue, emissive_white). If material_lib.gd does not exist yet, write nothing and finish (a later pass repeats this).
- hub_builder._box(): add a param kind: String and use MaterialLib with triplanar (uv1_triplanar true, world triplanar true) and uv scale 1 per 2 meters so box faces never stretch.
- Floor: concrete_floor, roughness 0.55 baseline, with wet patches coming from the wet surface material when res://scripts/visual/wet_surface_material.gd exists (M5 job). Remove the metallic mirror floor (roughness 0.12 metallic 0.4): it is the main reason the floor looks like black glass.
- Perimeter walls concrete_wall, parkour walls (group wallrun) metal_painted with a clear light grey base so they read as the Mirror's Edge runnable surfaces, mantle boxes concrete_wall with a metal_painted edge trim, ramp rubber, range cover concrete_wall.
- Neon strips use emissive_red and emissive_blue materials (energy 4 to 6) and each strip gets a matching low OmniLight3D or SpotLight3D so it actually lights the wall next to it.
- Keep every collision shape and group name exactly as is (smoke test and movement depend on them). No tuning of gameplay numbers.
Acceptance: gate passes, smoke test passes. Probe hub screenshots show textured concrete and metal, no uniform grey slabs, no mirror floor. Before and after pair saved in docs/kb/visual-review-1.md.

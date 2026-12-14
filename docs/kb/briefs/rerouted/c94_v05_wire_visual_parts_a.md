> **NO NEON (Ethan, Dec 14 2026, 7:31 AM ET).** Grim hazy overcast daytime, red and blue team light is the only saturated color. See docs/kb/specs/render-photoreal-4k.md.

# Job c94_v05_wire_visual_parts_a

Fed to Duet by the KINETIC Duet feeder (Duet must never run dry). Work on branch godot-duet, same gate and rules as your other jobs. Godot only, no Blender.

---

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.
#REVIEW
Review and merge what the workers produced under godot/scripts/visual/ and godot/scripts/hub/ and godot/scripts/fx/ (cherry pick whatever passes the gate, as in c27). Then wire only what exists, append only in main.gd PARTS, in this order: visual/world_look.gd (already), visual/area_lights.gd, visual/reflection_rig.gd, visual/decal_grime.gd, visual/floor_markings.gd, visual/puddle_decals.gd, visual/ao_blob_decals.gd, visual/ambient_dust.gd, visual/volumetric_fog_zones.gd, hub/hub_columns.gd, hub/hub_catwalks.gd, hub/hub_pipes_trays.gd, hub/hub_doorways.gd, hub/hub_cover_props.gd, visual/hazard_stripes.gd, visual/facility_stencils.gd, visual/lens_fx.gd, visual/light_shafts.gd.
Each part must be null safe. If a part breaks the headless boot or smoke test, leave it out and write the error into docs/kb/questions/ with the file name, and queue a fix job as a new chunk. Remove the old lighting_pass team light code if area_lights.gd now provides the team lights (keep rain and splashes). Check the p95 frame time after each batch of parts; if it goes over 16.7 ms turn the most expensive part down, not off.
Acceptance: gate and full pipeline checks pass, probe hub screenshots show the new details, p95 frame time within budget.

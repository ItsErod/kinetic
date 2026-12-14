> **CANCELLED Dec 14 2026 7:50 AM ET (superseded).** Do not work on this job. c92 became c127 (world_look.gd, grim hazy overcast, no neon) and c93 is replaced by the PBR upgrade jobs M5814 and the Strata texture sets. See docs/kb/specs/render-photoreal-4k.md. Duet inbox message M33 says the same.

# Job c92_v03_world_look

Fed to Duet by the KINETIC Duet feeder (Duet must never run dry). Work on branch godot-duet, same gate and rules as your other jobs. Godot only, no Blender.

---

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.
Create godot/scripts/visual/world_look.gd (extends Node3D, a part appended to PARTS in main.gd, builds in code). It becomes the single owner of the WorldEnvironment, the sun or moon DirectionalLight3D and CameraAttributes. Remove the environment code from hub_builder.gd (_build_environment, _build_moonlight) and the _tune_environment function from hub/lighting_pass.gd, so there is exactly one WorldEnvironment in the tree. Keep the rain and splashes working.
Target look (docs/kb/00-vision.md section on art and lighting, Mirror's Edge 2008 clarity with Blade Runner 2049 atmosphere, NOT the old purple synthwave): a clean overcast golden hour to dusk. Warm amber smog near the horizon, cool grey blue sky above, soft light, real contrast. Concrete reads as concrete, neon reads as neon.
- Sky: if res://assets/thirdparty/hdri/dusk.exr or .hdr exists (CC0 from Poly Haven, fetched by job V-s01) use a PanoramaSkyMaterial; otherwise use the sky builder res://scripts/visual/sky_dusk.gd if it exists (M5 job), else a ProceduralSkyMaterial tuned to warm horizon (0.80, 0.52, 0.32), top (0.16, 0.22, 0.34), ground (0.05, 0.045, 0.04). The sky also lights the scene (ambient source SKY, reflected light source SKY).
- Tonemap: AgX (Environment.TONE_MAPPER_AGX, white about 6.0) or Filmic if AgX is missing in 4.8. CameraAttributesPractical with auto exposure on (scale 0.4, speed 0.6, min and max sensitivity 50 to 1600), dof off.
- GI: sdfgi_enabled true, cascades 4, min cell size 0.2, use_occlusion true, energy 1.0. If the GPU headless check says SDFGI is unsupported, fall back to ssil and a high ambient.
- Screen space: ssao on (radius 1.2, intensity 2.0), ssil on, ssr on (max steps 96, fade in 0.15, depth tolerance 0.2), glow on but restrained (blend mode screen, intensity 0.6, bloom 0.05, hdr threshold 1.2, no strong bloom smear).
- Fog: depth fog on with a warm amber light color, density 0.004. Volumetric fog on, density 0.012, albedo near grey white, emission black, anisotropy 0.4, so light shafts show but the image stays crisp.
- Adjustments on: contrast 1.08, saturation 1.05.
- Sun: DirectionalLight3D low angle (about -18 degrees), warm (1.0, 0.72, 0.48), energy 1.4, shadows on with 4 cascades, blend splits, max distance 120, soft shadow size, fade start 0.8.
- All numbers as consts in one block at the top of the file (visual parts keep their consts at the top of their own file, see 05-decisions.md). Expose func set_time_of_day(t: float) (0 to 1, dusk to night) that lerps sun energy and sky, default dusk.
Acceptance: gate passes, exactly one WorldEnvironment in the tree (add a check to the smoke test), no purple cast, probe hub screenshots show warm horizon, soft shadows and visible bounce light on walls near the neon. p95 frame time within budget.

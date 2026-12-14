# Hub look v2: wet overcast yard, team-lit interiors

Written Dec 14 2026, 2:20 PM ET by KINETIC Art. Source: Ethan at 1:59 PM ET today, relayed by the KINETIC lead: the hub should look "kinda like both of these" (two sets of reference stills, described in words in section 1). Code read at godot-port afc932a. Branch: code on godot-port, docs on kb. This spec replaces the yard and interior parts of the earlier hub look (i02 design, i08 section 2.2 "Light" column for the armory, locker and briefing). Steps and lanes: i02 (lighting, section "Look v2 steps"), i08 (hub demo, section 5 "Look v2"), i00 (queue). Judge changes: specs/hub-judge-angles.md.

Standing rules from i00 apply to every step here (never open the editor, hidden muted EXE runs, GPU lock, no em dashes, no third party files in the repo, and so on).

## 0. The direction in one paragraph

Two zones and a bridge. The yard is a wet, foggy, flat grey overcast: no hard sun, cool grey volumetric fog that swallows everything past 100 to 150 m, a desaturated cool grade, soaking wet concrete and asphalt with mirror puddles against matte concrete walls, a few hot warm practical lights (floodlamps, a burning barrel, optionally a flare) with strong bloom, and dense clutter (barriers, vehicles, crates). The interiors (armory, team locker, briefing) are low key: dark cool shadows, hard saturated emissives doing most of the lighting, and those emissives are red or blue TEAM colour only (big team screens, LED trim, signage), bouncing off polished floors and metal, with strong bloom in tight dense rooms. It stays a military facility, never a cyberpunk city: no lanterns, no food stalls, no magenta, green, cyan or purple light, no ad signs or billboards. The bridge: red or blue emissive signage by every door out to the yard, reflecting in the wet ground. Camera: DOF on ADS, little or no motion blur.

## 1. Reference stills (words only; the images never enter the repo)

Location: /workspace/kinetic-look-refs/ on the box (Pipeline is adding them to the judge refs, see hub-judge-angles.md section 0). Reference only: never in the repo, a build, a kb page or a post, and never used as input to any AI image, video or 3D generator.

Yard set (rager_2, rager_8, rager_15, rager_27; a first person wet street shooter):
- rager_2: first person down a wet street. A car burns in the left foreground with a big orange bloom halo; an eight wheeled armored vehicle on the right with warm headlights; a warm street lamp blooms top right; a tower about 100 m away is a flat grey shape in fog. Ground is dark and glossy with warm streaks reflected from the fire.
- rager_8: the armored vehicle mid frame, olive and dirty; a warm lamp head blooming; a distant fire low left; facades lose contrast within about 40 m; yellow and black striped barriers. The red vertical shop sign is NOT for us (neon sign, fails our rules).
- rager_15: the key still. A wide street that is basically a mirror: puddles reflect the fires, the facades and the sky. Fires recede down the street and fade into grey fog, the far end is a flat silhouette at roughly 100 to 150 m, the sky is a flat pale grey with no sun. Light rain. Again ignore the red "HOTEL" sign.
- rager_27: a wet plaza, a large burning car whose flames reflect in a mirror wet ground, a parked van, a smoke column, far facades turned to pale flat grey by fog within about 80 to 120 m, a flat white grey sky. Shows the amount of bloom we want on a hot warm source.
- Take from them: fog falloff, flat sky, cool desaturated grade, mirror wet ground, matte walls, the hot warm practicals with bloom, clutter density. Ignore: the European city architecture, the HUD, the enemies, the shop signs.

Interior set (n3o_1, n3o_15, n3o_38; a dense neon corridor):
- n3o_1: a dark corridor, near black ceiling and walls. A huge red orange screen on the right lights the floor and the figures next to it red; small signs down the corridor; a polished dark floor with soft coloured reflections; props packed along both sides.
- n3o_15: a counter scene: very low key, chrome and gunmetal surfaces catching small sharp highlights, deep black shadows. Lanterns, a yellow sign and food props are NOT for us.
- n3o_38: a long tight corridor; emissive signs and strips at intervals receding into dark; the polished floor shows pools of coloured light under each source; strong bloom around the strips. Magenta and teal signs and lanterns are NOT for us.
- Take from them: low exposure, emissives as the main light, colour spill and reflections on polished floors and metal, bloom, tight density. Ignore: every cyberpunk prop and every hue that is not team red or team blue.

## 2. Where it lives in code (godot-port afc932a)

- Environment build: godot/scripts/hub/hub_builder.gd _build_environment (ProceduralSkyMaterial, AgX, glow, SSR, SSAO, fog, exposure 1.5) and _build_moonlight (a second DirectionalLight3D, energy 0.9, shadows on).
- Environment override: godot/scripts/hub/lighting_pass.gd _tune_environment, numbers from godot/scripts/tuning.gd LIGHT_ consts (lines 103 to 127): LIGHT_VOL_FOG_DENSITY 0.02, LIGHT_VOL_FOG_ALBEDO (0.60, 0.62, 0.64), LIGHT_VOL_FOG_EMISSION (0.004, 0.004, 0.005), LIGHT_FOG_LIGHT_COLOR (0.50, 0.53, 0.56), LIGHT_FOG_DENSITY 0.012, LIGHT_GLOW_BLOOM 0.03, LIGHT_GLOW_HDR_THRESHOLD 1.1, LIGHT_GLOW_INTENSITY 0.5, LIGHT_SSR_MAX_STEPS 64. Hard coded in lighting_pass: tonemap AgX, exposure 1.5, contrast 1.18, saturation 0.72, fog_aerial_perspective 0.35, fog_sky_affect 0.7, volumetric_fog_length 96, anisotropy 0.35.
- GI and screen space: godot/scripts/visual/gi_rig.gd duplicates the Environment two frames later and wins: SDFGI 4 cascades, SSIL, SSAO, SSR (max_steps 128, fade_in 0.15, fade_out 2.0, depth_tolerance 0.2), ambient from sky (contribution 0.6) plus AMBIENT_COLOR (0.45, 0.44, 0.42) at 0.25 (slightly warm today).
- Sun: godot/scripts/visual/overcast_sun_rig.gd (in PARTS): DirectionalLight3D energy 0.9, colour (0.78, 0.82, 0.88), PSSM 4 splits, shadow_blur 1.2, light_volumetric_fog_energy 1.5, set_overcast(amount) exists but nobody calls it. With hub_builder's moon there are TWO hard directionals (1.8 total), which is the opposite of flat overcast.
- Fog zones: godot/scripts/visual/volumetric_fog_zones.gd (FogVolume boxes: a warm hub haze (0.9, 0.7, 0.5), red west, blue east, parkour mist). The warm hub haze and the team tinted haze boxes fight the cool yard; see step i02h.
- fog_mood_controller.gd (dusk, storm, night, clear presets with purple fog colours): old rainy neon dusk look; must not be wired or called in the hub.
- Grade: godot/scripts/visual/grade_lut.gd (32^3 LUT, SATURATION 0.78, team hue pop at 0.986 and 0.597, off team saturation cap 0.45, warm highlight tint) is NOT wired anywhere.
- Camera: godot/scripts/visual/camera_look.gd (CameraAttributesPractical profiles, auto exposure on in "game") and camera_attributes_helper.gd are NOT wired. render_preset_data.gd max4k has dof_ads true and auto_exposure true as data only. Godot 4.8 has no built in motion blur; visual_effects_tuning.gd motion_blur is a number nobody reads.
- Materials: godot/scripts/visual/material_lib.gd SURFACES (tile, tint, roughness, metallic, folder), MIN_ROUGHNESS 0.30 in self_test (only glass_dirty exempt), MIN_FLOOR_LUMA 0.26 on concrete_floor. When the ORM map exists, roughness and metallic are set to 1.0 and the map drives them (so a wet variant must scale mat.roughness AFTER the ORM block). godot/scripts/visual/material_pass.gd repaints every non emissive mesh two frames after start from its "surface" meta via get_material(); an unknown key falls back to concrete_wall.
- Wet: hub_yard.gd paints "puddle" quads (WET_ROUGHNESS 0.15) and tags them surface "puddle". material_lib has no "puddle" key, so material_pass repaints them as concrete_wall (roughness 0.78): today the yard puddles are matte. Fixed by i01k. puddle_decals.gd (18 Decals, noise as albedo, ORM only if res://textures/puddle_orm.png exists, which it does not) gives no wetness today. wet_surface_material.gd is unused and its shader is render_mode unshaded (no lighting, no SSR): do NOT use it. floor_wetness_patch.gd is misnamed (it registers input actions).
- Rooms: godot/scripts/hub/hub_rooms.gd KEEP_CLEAR footprints: Armory Rect2(24, -49, 18, 18), Briefing Rect2(-58, -26, 18, 20), TeamLocker Rect2(-58, -50, 18, 18), RangeLane Rect2(-10, 30, 20, 28). Note: the team locker in code is at x -58..-40, z -50..-32 (room_team_locker.gd STATION (-44, 0, -41)), NOT at z 4..22 as in the i08 section 2.2 table. Use KEEP_CLEAR as the source of truth for zones.
- Room lights today: room_team_locker.gd _lighting (amber (1.0, 0.72, 0.35) lamp 1.2, white strip omni 2.5, white spot 3.0; self_test expects exactly 3 lights), room_briefing.gd (STRIP_ENERGY 1.6, BEAM_ENERGY 6.0, SCREEN_SIZE 6.0 x 3.4), room_armory.gd (SPOT_ENERGY 3.0, BENCH_ENERGY 1.8, ENTRY_ENERGY 0.8, spot colour (1, 0.93, 0.82)). practical_fixtures.gd: LIGHT_LIMIT 96, SHADOW_LIMIT 12, EMISSION 4.5, team RED (0.9, 0.15, 0.12), BLUE (0.12, 0.3, 0.95).
- Yard practicals today: hub_yard.gd _flood OmniLight3D colour (0.91, 0.9, 0.86), LIGHT_ENERGY 2.5, LIGHT_RANGE 14.

## 3. Yard (outdoor zone)

### 3.1 Sky and sun (no hard sun)
- Sky (hub_builder.gd ProceduralSkyMaterial): sky_top_color (0.50, 0.53, 0.56), sky_horizon_color (0.60, 0.62, 0.64), sky_curve 0.25, ground_horizon_color (0.42, 0.44, 0.46), ground_bottom_color (0.24, 0.25, 0.26), sun_angle_max 0.0 (no sun disc), sky_energy_multiplier 1.0. The fog covers the sky anyway (fog_sky_affect 1.0); the sky only feeds ambient and SDFGI sky light, so it must be flat and cool.
- Sun (overcast_sun_rig.gd): light_energy 0.35, light_color (0.74, 0.79, 0.86), shadow_enabled true, light_angular_distance 12.0 (very soft penumbra), shadow_blur 4.0, light_volumetric_fog_energy 0.6 (no visible shafts outdoors). It stays as the one directional so contact shadows and SDFGI have a key.
- hub_builder.gd _build_moonlight: light_energy 0.0 and shadow_enabled false (or remove the light). Only one directional in the hub.

### 3.2 Fog (cool grey, gone by 150 m)
Target falloff on a mid grey wall: at least 60 percent of its contrast left at 30 m, about 15 to 20 percent at 100 m, under 5 percent at 150 m (hidden).
- Exponential fog (tonight, Environment.FOG_MODE_EXPONENTIAL): fog_enabled true, fog_light_color (0.56, 0.60, 0.64), fog_light_energy 1.0, fog_sun_scatter 0.0, fog_density 0.010, fog_aerial_perspective 0.5, fog_sky_affect 1.0, fog_height 0.0, fog_height_density 0.0.
- Volumetric fog: volumetric_fog_enabled true, volumetric_fog_density 0.008, volumetric_fog_albedo (0.62, 0.65, 0.68), volumetric_fog_emission (0.030, 0.034, 0.040), volumetric_fog_emission_energy 1.0, volumetric_fog_gi_inject 0.6 (team and warm light tint the haze), volumetric_fog_anisotropy 0.2 (overcast scatter, no strong forward lobe), volumetric_fog_length 128, volumetric_fog_detail_spread 2.0, volumetric_fog_ambient_inject 0.35, volumetric_fog_sky_affect 0.8, volumetric_fog_temporal_reprojection_enabled true, volumetric_fog_temporal_reprojection_amount 0.9. Froxel grid: RenderingServer.environment_set_volumetric_fog_volume_size(160, 128) at runtime (look_zones.gd), not in project.godot.
- Combined (0.008 volumetric to 128 m plus 0.010 exponential): about 58 percent contrast at 30 m, 16 percent at 100 m, 8 percent at 150 m. The gauntlet step i02h then adds the hard end:
- Depth fog (gauntlet, i02h): fog_mode Environment.FOG_MODE_DEPTH, fog_depth_begin 20, fog_depth_end 150, fog_depth_curve 1.6. Verify in the 4.8 build that the 150 m frame is fully fog coloured; if depth mode loses the near haze, stay on exponential at fog_density 0.012.
- Ground mist: keep volumetric_fog_zones.gd _build_parkour_mist but recolour it to (0.62, 0.65, 0.68). Recolour _build_hub_haze from warm (0.9, 0.7, 0.5) to the fog albedo, and drop _build_west_red and _build_east_blue to density 0.004 (team haze only near the team camps, never a pink or blue yard).

### 3.3 Tonemap, exposure and grade
- Tonemap: AgX (Environment.TONE_MAPPER_AGX), unchanged. AgX handles the hot fires and bright fog without clipping; Filmic is not used. Team emissives stay saturated by keeping their energy moderate (section 4.3) and letting bloom carry the colour.
- Exposure: tonemap_exposure 1.3 for the yard (was 1.5; the fog emission and the flatter brighter sky add light). Tune in steps of 0.05 until the yard shots land in the yard luma band (section 6). Camera auto exposure stays OFF in the hub (camera_look.gd "game" profile must not be applied to the hub camera, or the interior band means nothing). If a quality preset forces auto exposure, cap auto_exposure_scale at 0.15.
- Adjustments (tonight, before the LUT exists): adjustment_enabled true, adjustment_brightness 1.0, adjustment_contrast 1.18 (never below 1.1), adjustment_saturation 0.66.
- Grade (gauntlet, i02i, grade_lut.gd wired by look_zones.gd): SATURATION 0.70, SHADOW_TINT (0.94, 0.99, 1.06), HIGHLIGHT_TINT (0.99, 1.0, 1.03), TINT_STRENGTH 0.12 (cool overall, the yard reads around 7000 K: a grey card comes out with blue about 4 to 6 percent above red), POP_HUES stay [0.986, 0.597] with POP_BOOST 1.20, OFFTEAM_SAT_CAP 0.40, plus a hot warm exception: hues 0.03 to 0.12 keep up to 0.85 saturation only where value is above 0.70 (fire, flood heads and their bloom keep colour; warm brown surfaces stay capped). With the LUT on, adjustment_saturation goes back to 0.9 (the LUT does the selective desaturation).

### 3.4 Glow and bloom
- glow_enabled true, glow_normalized false, glow_intensity 0.9, glow_strength 1.0, glow_bloom 0.04, glow_blend_mode Environment.GLOW_BLEND_MODE_SCREEN, glow_hdr_threshold 0.95, glow_hdr_scale 2.5, glow_hdr_luminance_cap 16.0.
- glow levels (gauntlet; set_glow_level index 1 to 7): 0.0, 0.4, 1.0, 1.0, 0.8, 0.5, 0.2 (wide soft halos around fires and flood heads, no sparkle on wet specular). render_preset_data.gd max4k glow_levels should be updated to match.

### 3.5 SSR and reflections
- gi_rig.gd values stay: ssr_enabled true, ssr_max_steps 128, ssr_fade_in 0.15, ssr_fade_out 2.0, ssr_depth_tolerance 0.2 (raise to 0.3 only if thin props leave holes in puddles). tuning.gd LIGHT_SSR_MAX_STEPS 64 to 128 so lighting_pass and gi_rig agree.
- Roughness quality: RenderingServer.environment_set_ssr_roughness_quality(RenderingServer.ENV_SSR_ROUGHNESS_QUALITY_HIGH) once at start (gi_rig.gd _ready), so the 0.15 to 0.35 wet film blurs correctly instead of going noisy.
- Off screen fallback: reflection_rig.gd probes (big hub probe plus four quadrant probes) keep box projection; update mode ONCE after the lighting is final (they already refresh three frames after build; refresh again after look_zones applies).

### 3.6 Wet ground, matte walls
Wet values (PBR, physically plausible):
- Wet film on porous ground (concrete, asphalt): albedo multiplied by 0.62, roughness 0.18 (dry concrete_floor is 0.72; with an ORM map: mat.roughness = 0.30 as a multiplier on the map), metallic 0, normal strength unchanged.
- Puddles: albedo multiplied by 0.35 (near black water over concrete), roughness 0.03, normal strength 0.1 (flat mirror, slight ripple at most), metallic 0. A 0.3 m soft edge where roughness ramps 0.03 to 0.35.
- Walls stay matte and dry: concrete_wall 0.78 roughness unchanged, metal_painted stays 0.55. Only a 0.3 to 0.5 m dark damp band at wall bases (grime and streak decals from decal_scatter.gd, darker tint, roughness 0.5), never a glossy wall.
- Mask: two layers. (1) The wet film is the whole yard ground (the hub floor is one 120 x 120 box, so the interiors get the same low roughness, which reads as polished floor: good). (2) Puddles are Decals (puddle_decals.gd, step i02j) with a runtime ORM texture: R = 1.0 (AO), G = 0.03 inside the mask and 0.35 at the rim, B = 0 (metal), and an albedo texture of near black with the mask in alpha (albedo_mix 0.65). Puddle shapes come from the oil_01 to oil_03 alpha decals in res://assets/local/textures/decals/ when they exist (ResourceLoader.exists), else from a FastNoiseLite FBM mask. 48 puddles, 1.5 to 6 m, yard only (outside every KEEP_CLEAR room rect, outside parkour lanes and the zipline corridors), clustered in low spots: along the wall bases, in vehicle tracks, at every door apron (one 3 to 4 m puddle 2 to 3 m in front of each door, so the door sign reflects).

material_lib.gd keys that get wet variants (step i01j adds the rows; a 6th row element "roughness_scale" is applied AFTER the ORM block, default 1.0; self_test exempts keys ending in "_wet" from MIN_ROUGHNESS):

| New key | From | Tile | Tint | Roughness (no ORM) | roughness_scale (with ORM) | Folder | Where |
| --- | --- | --- | --- | --- | --- | --- | --- |
| concrete_floor_wet | concrete_floor | 4.0 | (0.21, 0.21, 0.21) | 0.18 | 0.30 | concrete_floor | the hub floor (hub_builder.gd _build_floor meta "surface"), so the whole yard and the room floors |
| asphalt_wet | new (CC0 library set) | 2.0 | (0.14, 0.14, 0.14) | 0.22 | 0.85 | asphalt_wet | motor pool ground, approach lanes, vehicle tracks, door aprons, drainage strips (see below) |
| concrete_dark_wet | concrete_dark | 4.0 | (0.12, 0.12, 0.12) | 0.22 | 0.35 | concrete_scorch | scorched patches near the burning barrels and breaches |
| dirt_wet | dirt | 4.0 | (0.18, 0.16, 0.13) | 0.40 | 0.55 | dirt | mud in the tech bay and supply dump corners, tyre ruts |
| grate_wet | grate | 1.0 | (0.15, 0.15, 0.15) | 0.30 | 0.60 | grate | drain grates and the catwalk decks (they are outdoors) |
| puddle | new | 1.0 | (0.06, 0.065, 0.07) | 0.03 | 0.10 | (none) | for any script that tags a mesh "puddle" (normal_scale 0.1 on this row, no noise bump); hub_yard.gd's own puddle quads are protected by i01k |

MIN_FLOOR_LUMA (0.26) stays on concrete_floor only; the wet rows are darker on purpose and are exempt.

Wet asphalt (CC0 library key asphalt_wet, ambientCG Asphalt025C, 2.0 m tile, see specs/materials-library.md): it is the one set whose texture is already wet, so it keeps most of its own roughness map (scale 0.85). It goes where vehicles drive and water collects: (1) a 0.02 m ground plate under the motor pool footprint (x 19..41, z 36..57), (2) the approach lanes hub_yard.gd builds in _approach and its _tracks quads (retag their surface to asphalt_wet), (3) 4 x 3 m door aprons in front of each room door, (4) 1 m drainage strips along the north and south wall bases. Ship its three PNGs to res://assets/local/textures/asphalt_wet/ (gamepack.py, git ignored) and keep the procedural fallback (the row still works without the folder).

### 3.7 Warm practicals (the only warm saturation in the hub, yard only)
- Floodlamps (3 to 5, hub_yard.gd _flood, on the perimeter wall and the motor pool stand): SpotLight3D instead of OmniLight3D, light_color (1.0, 0.72, 0.42) (about 2700 K sodium white), light_energy 6.0, spot_range 24, spot_angle 38, spot_attenuation 1.0, shadow_enabled true (they count toward the 12 shadow lights), light_volumetric_fog_energy 2.0 (visible cones in the fog). Lamp head: emissive quad colour (1.0, 0.80, 0.55), emission energy 16 (blooms hard).
- Burning barrel (2: the smoke break group and the motor pool; replaces i08's "extinguished fire barrel"): OmniLight3D light_color (1.0, 0.52, 0.20), light_energy 3.5, omni_range 10, shadow on for the nearest one, light_volumetric_fog_energy 1.5, flicker 0.75 to 1.25 of base energy from FastNoiseLite at about 8 Hz. Flames: GPUParticles3D billboards, emission (1.0, 0.45, 0.12) energy 12; dark grey smoke (0.12, 0.12, 0.13) rising 6 m into the fog. No fire on vehicles near the parkour lines.
- Flare (optional, at most 1): warm orange (1.0, 0.42, 0.12), energy 2.5, range 6, on the ground by a barricade. Never a red flare (red reads as the red team).
- Everything else outdoors stays neutral: work lights on towers unlit in the day, drones white status lights only.

### 3.8 Clutter
Dense edges, open movement lines. hub_yard.gd MIN_PROPS 80 to 140. Add: two lines of jersey barriers (yellow and black stripes as matte dull amber and black paint, no emission), Hesco style sand barriers, crate stacks two and three high, a second light vehicle, a burnt out car hulk (code built, concrete_dark_wet under it), debris and rubble piles at wall bases, cable runs, pallets with tarps. Keep out: every prop passes the demo_layout keep out check (parkour course B, lane A, mantle boxes, slide ramp, catwalks, zipline corridors, door gaps at least 1.6 m) and the hub navmesh still bakes the doors (HUB_NAV doors_ok=all).

## 4. Interiors (armory, team locker, briefing)

### 4.1 Zone switch
All three rooms share the hub's one WorldEnvironment, so the interior values are applied by a zone switch: look_zones.gd (step i02h) reads hub_rooms.gd KEEP_CLEAR (Armory, Briefing, TeamLocker as "interior", RangeLane as "range") and tweens the Environment over 0.6 s when the active camera enters a rect (expanded by 0.5 m), and back to "yard" outside. Probe shots get the zone of their camera position automatically.

### 4.2 Interior values
- tonemap_exposure 1.0 (yard 1.3), adjustment_saturation 0.85 with the LUT (team hues pop, nothing else), contrast 1.18.
- Ambient: one ReflectionProbe per room (interior true, box_projection true, size = room footprint by ceiling height, update ONCE after lights are built) with ambient_mode ReflectionProbe.AMBIENT_COLOR, ambient_color (0.020, 0.022, 0.026), ambient_color_energy 1.0. This kills the sky ambient indoors so shadows go dark and cool; SDFGI still brings sky light in through the doors only.
- Fog: a FogVolume per room (box, the room size) with density -0.004 (halves the yard volumetric haze inside, so the team light still glows in a faint haze like the n3o corridor). Depth fog begins at 20 m, so 18 to 20 m rooms stay crisp.
- Glow: glow_intensity 1.1, glow_hdr_threshold 0.85, glow_hdr_scale 3.0, glow_bloom 0.02 (bloom only from emissives, the dark stays dark), levels as the yard.
- Neutral key: white fixtures dim, about one third of the light. Locker white strip omni 2.5 to 1.0, white station spot 3.0 to 2.0, the amber lamp (1.0, 0.72, 0.35) becomes neutral (1.0, 0.90, 0.78) at 0.8; briefing STRIP_ENERGY 1.6 to 0.7, the projector beam stays white; armory BENCH_ENERGY 1.8 to 0.8, SPOT_ENERGY 3.0 to 2.0, the "dull amber work lamp" over the display table becomes a neutral 4300 K (1.0, 0.93, 0.84) lamp. practical_fixtures.gd STRIP_ENERGY 2.1 and WORK_ENERGY 2.5 drop to 1.2 and 1.4 inside the room rects.
- Range: keeps its cold white strips (i08 section 2.2), exposure 1.1, the polished floor, no team emissives except the door sign. Its own luma band (section 6).

### 4.3 Team emissives (the main light indoors)
Team colours (one set everywhere, linear): RED (1.0, 0.12, 0.08), BLUE (0.10, 0.32, 1.0). Hues 0.007 and 0.626, inside grade_lut.gd's team pop bands. All hub interior emissives use the LOCAL team colour (the hub is the player's base; same source as the locker's set_team, default red). Every emissive is on a real fixture (a channel, frame or screen bezel), never floating.

| Element | Size | Emission energy | Paired light | Where |
| --- | --- | --- | --- | --- |
| LED trim, ceiling edge | 0.03 x 0.03 m in a gunmetal channel, 0.02 m under the ceiling | 8 | one shadowless OmniLight3D per 4 m, energy 0.8, range 5 | all four walls of each room, broken at doors |
| LED trim, baseboard | 0.03 x 0.02 m, 0.15 m above the floor | 6 | none (SDFGI and SSR pick it up on the polished floor) | the two long walls |
| Door frame strips (inside) | 0.04 x 2.8 m each side of the door | 8 | none | every interior door frame |
| Big team screen | briefing north wall 6.0 x 3.4 m (room_briefing.gd SCREEN_SIZE); armory 3.0 x 1.2 m over the cage counter; locker kiosk 1.16 x 1.29 m | 4 to 6 (body 4, UI lines 6) | one SpotLight3D facing out, angle 70, energy 2.5, range 9, shadow off | screen UI: dark team tinted base (value 0.15) with brighter team lines and greys; no white glow, no other hue |
| Rack backlight (armory) | 0.6 m panels behind the carbine, SMG and pistol racks | 3 | none | guns read as silhouettes against team light |
| Team wash strip (locker) | the existing team_strip, made emissive | 6 | the existing station spot stays white | room_team_locker.gd set_team must recolour emission too |
| Interior signage | 1.2 x 0.25 m panels ("ARMORY", "BRIEFING", "TEAM LOCKER" in dark stencil over team light) | 6 | none | over the inner side of each door |

Budget: team light should be about 60 to 70 percent of the light on the floor in each room. Interior light count stays inside LIGHT_LIMIT 96 and SHADOW_LIMIT 12 together with practical_fixtures.gd (team strip omnis are shadowless). If AgX turns the cores white or pink, drop emission to 5 before touching the tonemap.

### 4.4 Polished floors and metal
- The hub floor is concrete_floor_wet (section 3.6), which already reads polished indoors. Gauntlet step i08u adds a dry polished plate per room (no puddles indoors): new key concrete_polished: tint (0.16, 0.165, 0.17), roughness 0.12 (with ORM: roughness_scale 0.20), folder concrete_floor, 0.01 m above y 0 inside the room rect minus 0.4 m.
- Metal indoors: rack frames, lockers and counters use metal_stained with roughness 0.28 (new key metal_polished: tint (0.30, 0.30, 0.30), roughness 0.28, metallic 0.85, folder steel_stained, roughness_scale 0.55) so team light streaks along edges like the chrome in n3o_15.

## 5. Bridge (doors out to the yard)
- Above every room door on the yard side: a team emissive sign panel 1.6 x 0.35 m (dark stencil room name over team light), emission 8, in a gunmetal frame; one SpotLight3D under it pointing down and out at 50 degrees, team colour, energy 3.0, range 7, angle 50, shadow off, light_volumetric_fog_energy 1.0 (a coloured cone in the yard fog).
- The door apron below it is asphalt_wet with one 3 to 4 m puddle 2 to 3 m out, so the sign and its cone reflect on the ground in the door shots (a01, r03, l01, b01).
- Doors: hub_rooms.gd puts the armory door in the wall facing the hub centre at x 33.5, z -31; read the other door gaps from the room scripts (locker and briefing doors face east at about x -40; check the code, not the i08 table).
- The range door gaps get the same sign, but the range interior stays neutral white.

## 6. Luma and look audit per zone (replaces the single 0.30 to 0.40 band)
Rec.709 luma of the 1920x1080 PNG, 0 to 1, printed by LOOK_AUDIT with the shot's zone (DEMO_SHOTS rows get a "zone" field: yard, interior, range, door).

| Zone | Shots | Median luma | p5 luma | Highlights and colour |
| --- | --- | --- | --- | --- |
| yard | y01 to y09, d01 | 0.30 to 0.40 (unchanged) | at least 0.05 | warm practical shots (y04, y05): at least 0.3 percent of pixels at luma 0.85 or more |
| interior | a02, a03, a04, l02, l03, b02, b03 | 0.12 to 0.25 | at least 0.015 | highlights: 0.3 to 8 percent of pixels at luma 0.85 or more (emissives and bloom present); team pixels (saturation 0.5 or more, value 0.35 or more, hue within 0.07 of 0.986 or 0.597) 2 to 30 percent |
| range | r01, r02 | 0.18 to 0.30 | at least 0.03 | team pixels under 2 percent |
| door | a01, r03, l01, b01 | 0.18 to 0.35 | at least 0.02 | team pixels at least 0.5 percent once the door signs land |

Neon: unchanged gate; any green, cyan, purple or magenta emissive fails (kinetic_gates.py neon and LOOK_AUDIT neon percent stay at 0). Warm (hue 0.03 to 0.12) saturated pixels are allowed in yard shots only; in an interior shot, warm saturated pixels over 1 percent fail.

## 7. Camera
- DOF on ADS (step i02k): the player Camera3D gets a CameraAttributesPractical with auto exposure off; while the gun's ads value is above 0.5, dof_blur_far_enabled true, dof_blur_far_distance 18, dof_blur_far_transition 12, dof_blur_amount lerped 0 to 0.05 by ads; near blur off (the viewmodel is drawn by the overlay camera and stays sharp). Hip fire: no DOF.
- Motion blur: none. Godot 4.8 has no built in camera motion blur; do not add a custom one. visual_effects_tuning.gd motion_blur stays unused (set its default to 0.0 if anything ever reads it).

## 8. Steps (ids and lanes; details in the briefs)
CHEAP, for tonight's hubdemo1 cut (fog, wet roughness, SSR, bloom, emissive trim):
- i02g (PC) tuning.gd LIGHT_ fog, glow and SSR consts.
- i02g2 (PC) lighting_pass.gd: exposure, saturation, fog lines, glow_hdr_scale and blend mode.
- i02g3 (PC) gi_rig.gd: cool AMBIENT_COLOR, SSR roughness quality HIGH.
- i02g4 (PC) overcast_sun_rig.gd: soft dim sun.
- i02g5 (PC) hub_builder.gd: moon off.
- i01j (Astra API) material_lib.gd wet rows plus hub_builder floor tag.
- i01k (PC) hub_yard.gd puddle roughness and no_material_pass.
- i08r (Astra API) NEW hub_team_emissives.gd: interior LED trim. i08r2 (PC) its main.gd PARTS line. i08r3 (PC) locker team strip emissive.
Gauntlet, lighting pass: i02h look_zones.gd (+ i02h2 PARTS line), i02i grade LUT, i02j puddle decals and wet asphalt, i02k ADS DOF, i02l flat sky, i02m LOOK_AUDIT per zone.
Gauntlet, armory and rooms pass: i08s door signage, i08t1 to i08t3 team screens and dimmed neutral keys per room, i08u polished floors and metal, i08v yard warm practicals, i08w yard clutter.

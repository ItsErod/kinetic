# godot/scripts/visual

This folder contains scripts responsible for various visual effects and elements in the KINETIC game, such as ambient dust, camera attributes, floor markings, hazard stripes, lens effects, light shafts, overcast sun rig, panel lights, puddle decals, render presets, team trims, and visual effects presets.

- `ambient_dust.gd`: Manages ambient dust motes following the player using GPU particles.
- `camera_attributes_helper.gd`: Provides utility functions for applying camera attributes presets.
- `facility_stencils.gd`: Handles facility stencils and floor numbers in the environment.
- `floor_markings.gd`: Generates flat quads for lane lines, firing line, arrows, spawn ring, and number labels.
- `hazard_stripes.gd`: Creates striped patterns using shaders with adjustable frequency and noise scale.
- `lens_fx.gd`: Applies lens effects on a canvas layer with configurable strength.
- `light_shafts.gd`: Manages and renders light shafts for area lights in the scene.
- `overcast_sun_rig.gd`: Sets up a scene with a directional light and sky color for an overcast effect.
- `panel_light.gd`: Reusable panel light that matches the KINETIC visual style.
- `puddle_decals.gd`: Manages puddle decals with adjustable count and size.
- `render_preset_data.gd`: Defines configuration presets for different rendering settings.
- `team_trim.gd`: Manages team-specific visual trims with customizable thickness and emission energy.
- `visual_effects_presets.gd`: Manages visual effects presets with exported variables and signals.

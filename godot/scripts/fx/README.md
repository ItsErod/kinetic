# godot/scripts/fx

This folder contains various Godot scripts that manage different visual and audio effects in the KINETIC game, such as ambient lighting, camera dynamics, particle systems for dust and rain splashes, heat haze, and team-specific emissive materials. Each script is responsible for initializing, configuring, and updating specific effects within the game environment.

- `ambient_hub.gd`: Initializes and configures an ambient light in a 3D scene.
- `camera_punch.gd`: Manages camera rotation dynamics with spring and damper effects.
- `ceiling_fan_spin.gd`: Creates a ceiling fan with spinning blades and realistic textures.
- `dust_prop.gd`: Initializes and configures a GPU particle system for dust effects in a 3D scene.
- `duster_effect.gd`: Manages the duster effect for the hub area.
- `floor_stencil_lines.gd`: Renders a customizable line pattern in 3D space using shaders.
- `footstep_dust.gd`: Manages footstep dust effects in a 3D environment.
- `heat_haze.gd`: Applies a screen-space distortion effect using a custom shader.
- `hub_lamp_effect.gd`: Controls the glow intensity of a light and emits signals for lamp on/off events.
- `hub_overcast_lighting.gd`: Adjusts lighting settings for an overcast environment in a 3D scene.
- `overcast_lamps.gd`: Manages a group of lamps with flickering effects.
- `rain_splash.gd`: Manages rain splash effects.
- `red_team_emissive_material.gd`: Sets up a shader material for emissive lighting on nodes in the 'red_team' group.
- `slide_hop_dust.gd`: Manages the visual effect of dust particles during a player's slide hop action.
- `speed_curve.gd`: Calculates speed-related effects like intensity and field of view bonus.
- `team_emissive_materials.gd`: Applies team-specific materials to nodes in the scene.
- `wallrun_arc_visual_effect.gd`: Shows the arc path during a wallrun using particles.
- `wallrun_arc_visual_effect_tuning_helper.gd`: Manages tuning parameters for the wallrun arc visual effect.

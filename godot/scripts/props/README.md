# godot/scripts/props

This folder contains scripts for various props used in the KINETIC game, such as ammo pickups, elevators, hazard strips, and interactive signs. Each script extends different Godot nodes to provide specific functionalities like collision detection, animation, and visual effects.

- `ammo_pickup.gd`: Manages ammo pickup functionality, including respawning after being collected.
- `drying_rack_prop.gd`: Loads and displays a mesh and material for a drying rack prop.
- `elevator.gd`: Controls an elevator's movement, including travel height, speed, and wait time.
- `floor_markings.gd`: Applies color patterns to floor meshes, supporting stripe and dot patterns.
- `hazard_strip.gd`: Creates and configures a 3D hazard strip with customizable dimensions.
- `hazard_strip_prop.gd`: Generates a simple rectangular prism mesh with animated transparency for hazard strips.
- `hub_capture_zone.gd`: Handles the capture process for a prop, including sound playback and timeout.
- `hub_duster.gd`: Initializes a static body with a model and color for dusting props.
- `neon_flicker.gd`: Creates a neon sign effect with flickering lights and customizable colors.
- `sign_rusty.gd`: Sets up a rusty sign prop by loading and configuring its mesh.
- `wall_mount_sign.gd`: Creates and positions a wall-mounted sign with text.
- `wall_tv_screen.gd`: Builds a TV screen with a frame and screen quad, supporting custom sizes.

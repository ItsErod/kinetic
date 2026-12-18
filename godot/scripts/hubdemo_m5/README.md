# godot/scripts/hubdemo_m5

This folder contains scripts for various environmental elements in the KINETIC game, specifically designed for the hub demo level. Each script extends `Node3D` to create and configure different objects such as corrosion spots, rusty barrels, and signs.

- `corrosion_spot.gd`: A Godot Node3D script that creates and configures a spherical mesh with customizable size and color. It includes variables for spot size and color, and functions like `_ready`.

- `rusty_barrel.gd`: Creates a 3D node representing a cylindrical barrel with customizable properties. It includes variables for barrel radius and height, and functions like `_ready`.

- `rusty_sign.gd`: This script sets up a sign with a rusty mesh and area light in a 3D scene. It includes variables for the sign's mesh and light instances, and functions like `_ready`, `_build_sign_mesh`, `_setup_sign_light`, and `_create_rusty_mesh`.

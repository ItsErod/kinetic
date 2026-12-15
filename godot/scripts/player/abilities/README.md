# godot/scripts/player/abilities

This folder contains scripts related to various abilities that the player character can perform in the KINETIC game, such as sliding hops and wallruns. Each ability has its own script for functionality and tuning parameters.

- `slide_hop.gd`: Manages the slide hop ability, including starting and ending the slide, setting speed multipliers, and handling visual effects.
- `slide_hop_tuning.gd`: Provides tunable parameters for the slide hop ability, such as speed and duration.
- `wallrun_detection.gd`: Detects when the player is near a wall and emits a signal if a wallrun is possible.
- `wallrun_detection_tuning.gd`: Contains tunable parameters for wallrun detection, like range and angle.
- `wallrun_detection_tuning_helper.gd`: Assists with wallrun detection by updating parameters and responding to detected walls.

**Notes**: The scripts are designed to be extended and modified through Godot's editor, allowing for easy adjustments to gameplay mechanics without changing the core codebase.

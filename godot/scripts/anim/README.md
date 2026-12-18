# godot/scripts/anim

This folder contains scripts related to the player's animation state machine, blending, and tuning in the KINETIC game. These scripts manage various aspects of character animations, including transitions, blending times, and parameter adjustments to enhance the gameplay experience.

- `player_anim_state_machine_tuning.gd`: Manages the tuning of the player's animation state machine with exported variables for transition times, blend spaces, and state weights. It includes functions like `_ready`, `set_state`, `get_current_state`, `update_animation_parameters`, and `_process`.

- `player_animation_blending_tuning.gd`: Allows for the adjustment of blending weights between different animations. It has an exported variable `idle_blend_weight` and a function `_ready`.

- `player_animation_tuning_helper.gd`: A helper script for tuning player animations. It groups animations by type (e.g., movement, combat) and includes methods like `_ready`, `apply_tuning`, `reset_tuning`, and `_on_animation_finished`.

- `player_parkour_animation_blending.gd`: Manages animation blending transitions specific to parkour actions such as walking to running and running to jumping. It includes exported variables for blend times and functions like `_ready`, `start_blend`, `get_blend_time_for_transition`, and `_on_blend_timeout`.

# Folder: `godot/scripts/bot`

This folder contains scripts related to the behavior and navigation of bots within the KINETIC game. The scripts manage various aspects such as behavior tuning, navigation adjustments, and pathfinding in a 3D environment.

- `behavior_tuning.gd`: Extends `Node` and includes functions to adjust bot behavior through exports variables for behavior weights and thresholds. It also emits signals when behavior changes occur.
  
- `bot_navigation_tuner.gd`: Extends `Node` and is responsible for adjusting bot navigation parameters using exported variables. It listens to input actions to modify these parameters dynamically.
  
- `pathfinding_helper.gd`: Extends `Node3D` and manages pathfinding in a 3D environment. It defines grid cell sizes and obstacle avoidance distances, providing a function to simulate pathfinding.

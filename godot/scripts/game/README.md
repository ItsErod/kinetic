# godot/scripts/game

This folder contains scripts that manage various aspects of gameplay in the KINETIC game, including match timing, scoring, respawning, and team colors.

- `match_timer.gd`: A script that handles the countdown timer for rounds. It exports a round duration, emits signals for ticks, start, and end of the round, and includes functions to control the timer and display it on screen.
  
- `range_score.gd`: Manages scoring metrics such as hits, kills, shots, accuracy, current streak, and best streak during training sessions. It provides methods to register events like shots, hits, and kills, reset scores, and update UI labels.

- `respawn_manager.gd`: Controls the respawning of game entities by teleporting them to random spawn points and providing temporary invincibility after spawning. It emits a signal when an entity is respawned and includes functions to queue and perform respawns.

- `team_colors.gd`: Defines constants for team colors and provides utility functions to apply these colors to meshes, create lights, and determine the opposite team's color.

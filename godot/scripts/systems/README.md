# godot/scripts/systems

This folder contains scripts that manage various systems within the KINETIC game, such as bot behavior, player feedback, movement tuning, and scoring mechanisms. Each script handles specific functionalities related to game mechanics and ensures smooth gameplay.

- `argus_glitch_event.gd`: Handles Argus glitch events in the game by managing practical flickers.
- `bot_aim_jitter.gd`: Calculates aiming errors and reaction times for bots based on skill, distance, and movement.
- `bot_aim_model_tuning.gd`: Contains exported variables for aim accuracy, reaction time, and target priority, simulating bot aim.
- `bot_feedback_schema.gd`: Defines how bots react to different stimuli like player movements and environmental changes.
- `bot_parkour_planner_tuning_helper.gd`: Assists with bot parkour planner tuning by adjusting gravity scale, jump strength, and other parameters.
- `hit_stop.gd`: Manages a hitstop effect by controlling time scaling and timer.
- `killfeed_format.gd`: Formats kill feed messages and provides team colors.
- `loadout_validator.gd`: Validates a player's loadout against an item catalog and checks for duplicates.
- `movement_tuning.gd`: Manages player movement settings such as acceleration, deceleration, and max speed.
- `player_feedback_schema.gd`: Schema for player feedback, exporting vars for feedback types and updating feedback colors.
- `range_challenge_scoring.gd`: Calculates scores based on time, accuracy, and distance for range challenges.
- `settings_schema.gd`: Defines a schema for game settings and provides methods to sanitize input values.
- `spawn_scorer.gd`: Calculates scores for spawn positions based on proximity to enemies and allies.

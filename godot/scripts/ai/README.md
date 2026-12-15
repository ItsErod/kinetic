# godot/scripts/ai

This folder contains scripts related to artificial intelligence for the KINETIC game, focusing on bot behavior, navigation, and feedback mechanisms. Each script handles specific aspects such as data collection, tuning parameters, and pathfinding algorithms.

- `bot_feedback.gd`: Extends `Node3D` to collect and send feedback data from bots to a server, including player position and state information.
- `bot_feedback_logging.gd`: Logs feedback data from bots to a specified file, exposing an exported variable for the log file path.
- `bot_nav_tuning.gd`: Adjusts parameters like speed, pathfinding, and decision-making for bots, with functions to apply tuning settings and save/load configurations.
- `bot_navigation_data.gd`: Manages navigation data for bots, including waypoints, obstacles, and paths, with signals for updates and 25 exported variables grouped by level types.
- `bot_navigation_data_helper.gd`: Provides helper functions for managing bot navigation data, including updating and resetting navigation scenarios.
- `bot_navigation_tuning.gd`: Offers tunable parameters for bot navigation behaviors, such as patrol speed, with functions to update positions and end navigation.
- `nav_helper.gd`: Handles pathfinding and obstacle avoidance for nodes in scenes, with exported variables for maximum distance and obstacle avoidance aggressiveness.
- `nav_tuning.gd`: Manages bot navigation settings, including pathfinding speed, obstacle avoidance, and patrol radius, with input setup and application of settings.
- `pathfinding_data.gd`: Stores data for bot pathfinding, including nodes, edges, and weights, with functions to add nodes and edges and retrieve node positions and edge weights.

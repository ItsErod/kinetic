# godot/scripts/debug

This folder contains scripts used for debugging purposes in the KINETIC game. These scripts provide various tools such as event logging, input recording, performance monitoring, and movement visualization to help developers diagnose and fix issues during development.

- `debug_actions.gd`: Provides functions for teleporting to groups, resetting range targets, and reloading scenes.
- `debug_toggles.gd`: Manages debug toggles like PSX look mode through UI elements.
- `event_log.gd`: Handles logging of events with a limited number of stored entries.
- `feedback_capture.gd`: Sets up a UI for capturing and displaying player feedback.
- `input_recorder.gd`: Records and replays input actions for testing purposes.
- `input_script_player.gd`: Manages sequences of input actions with timing control.
- `movement_trail.gd`: Visualizes the player's path with color-coded speed indicators.
- `perf_overlay.gd`: Displays performance metrics on screen for real-time monitoring.
- `probe_mode.gd`: Applies render presets and runs look audits based on command-line arguments.
- `stuck_detector.gd`: Tracks player movement to determine if they are stuck.

# Rerouted job s00_M5102_settings_store_and_applier

Rerouted from strata because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. This is a tablet page that M5 could not finish on the local model, tablet pages are your area.

---

FILE: godot/scripts/tablet/settings_store.gd
ESCALATED JOB M5102 (failed twice on the M5). Create the file godot/scripts/tablet/settings_store.gd.
Create godot/scripts/tablet/settings_store.gd, extends RefCounted, all static. Reads and writes the ConfigFile user://settings.cfg section "tablet_settings" with the keys listed in the contract. static func get_value(key: String, default = null), static func set_value(key: String, value) -> void (saves), static func defaults() -> Dictionary, static func apply_key(tree: SceneTree, key: String, value) -> void which applies one key: window_mode via DisplayServer.window_set_mode and borderless flag (skip in headless), vsync via DisplayServer.window_set_vsync_mode, fps_cap via Engine.max_fps, fov by setting fov on the first node in group "player_camera" when it is a Camera3D, render_scale via tree.root.scaling_3d_scale, quality via a small preset (Low msaa off and scaling 0.7, Medium msaa 2x, High 4x, Ultra 4x plus screen space AA on tree.root), master_db sfx_db music_db via AudioServer.set_bus_volume_db for the buses named Master, SFX, Music when AudioServer.get_bus_index(name) >= 0 (-80 means mute), mouse_sens_mult stored only plus set meta "mouse_sens_mult" on tree.root, invert_y toggle_crouch toggle_ads gamepad_deadzone stored only plus set_meta on tree.root. static func apply_all(tree: SceneTree) -> void applies every stored key. static func self_test() -> bool.
Acceptance: loads headless, apply_all(tree) does not error with no window, set_value then get_value round trips, self_test() returns true; under 300 lines.
TABLET PAGE CONTRACT (KINETIC wrist tablet, decided Dec 13 2026, full spec in docs/kb/briefs/tablet.md). A page is a Control script shown in a 1280 x 800 SubViewport on the 3D tablet screen.
- extends Control. Build all UI in code in _ready(). Fill the parent with set_anchors_preset(Control.PRESET_FULL_RECT) and use containers so it works at any size. No .tscn, no class_name, preload other scripts.
- Required: var page_title: String; func refresh() -> void; func handle_action(action: String) -> bool. Actions are "up", "down", "left", "right", "accept", "back". Return true when the page used the action. Return false for "back" when the page has nothing to close, then the host goes back one page.
- Optional signals (the host connects them only when they exist): signal navigate(page_id: String, args: Dictionary) opens another page; signal back_requested; signal action_requested(action_id: String, args: Dictionary) with ids "play", "resume", "quit", "leave_match". Optional funcs: on_shown(args: Dictionary), on_hidden().
- Page ids: main_menu, loadout, customize, profile, stats, leaderboards, settings, settings_graphics, settings_audio, settings_controls, map, objectives, scoreboard, messages, logs, placeholder.
- Mouse works as well as keys and gamepad: hovering a row selects it, left click activates it (the tablet forwards real mouse events into the viewport).
- Palette: BG Color(0.02, 0.04, 0.07), PANEL Color(0.06, 0.08, 0.11, 0.9), TEXT Color(0.92, 0.94, 0.96), MUTED Color(0.55, 0.6, 0.66), RED Color(1.0, 0.25, 0.2), BLUE Color(0.25, 0.55, 1.0), CYAN Color(0.3, 0.9, 1.0), AMBER Color(1.0, 0.75, 0.2). Font sizes: title 40, heading 28, body 22, small 18. A selected row has a cyan bar on its left edge and a lighter panel. Put the palette in consts at the top of the file (never require tablet_theme.gd, it may not exist yet).
- Settings storage: ConfigFile at user://settings.cfg, section "tablet_settings". Keys: window_mode (int 0 windowed, 1 borderless, 2 fullscreen), vsync (bool), fps_cap (int, 0 means unlimited), fov (float 70 to 110), render_scale (float 0.5 to 1.0), quality (int 0 to 3), master_db, sfx_db, music_db (float -40 to 6), mouse_sens_mult (float 0.25 to 3.0), invert_y (bool), toggle_crouch (bool), toggle_ads (bool), gamepad_deadzone (float 0.05 to 0.5). After a change call settings_store.apply_key(get_tree(), key, value) when res://scripts/tablet/settings_store.gd exists (ResourceLoader.exists, then load()), otherwise just save. The old PSX look is removed from the game, so there is no PSX setting.
Never use the em dash character anywhere (code, comments, UI text, commit messages). Use plain hyphens or commas.

PREVIOUS FAILURE: failed: no code block (50s)
This is a re-brief. Write a SIMPLER and SHORTER version (under 110 lines), only use Godot 4.8 APIs you are certain about, no exotic enums, no optional extras.

PREVIOUS FAILURE: failed: no code block (0s)
This is a re-brief. Write a SIMPLER and SHORTER version (under 110 lines), only use Godot 4.8 APIs you are certain about, no exotic enums, no optional extras.

Previous error: failed: no code block (27s)
RULES FOR THIS JOB: create only the file named in this job. Do NOT edit main.gd, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character. Guard everything so it works headless. Run the smoke test from the instructions when done.

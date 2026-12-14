# Rerouted job s00_M5104_tablet_page_controls_settings

Rerouted from strata because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. This is a tablet page that M5 could not finish on the local model, tablet pages are your area.

---

FILE: godot/scripts/tablet/page_settings_controls.gd
ESCALATED JOB M5104 (failed twice on the M5). Create the file godot/scripts/tablet/page_settings_controls.gd.
Create godot/scripts/tablet/page_settings_controls.gd. Section one (rows with value and arrows, left and right change): MOUSE SENSITIVITY (mouse_sens_mult 0.25 to 3.0 step 0.05), INVERT Y (invert_y), TOGGLE CROUCH (toggle_crouch), TOGGLE AIM (toggle_ads), GAMEPAD DEADZONE (gamepad_deadzone 0.05 to 0.5 step 0.05). Section two: KEY BINDINGS list (read only for now) for the actions move_forward, move_back, move_left, move_right, jump, crouch, walk, reload, inspect, tablet, fire, aim: show a friendly name on the left and the first bound event as text on the right (InputEvent.as_text(), or NOT BOUND), skipping actions that do not exist in InputMap. Add a REBIND hint in MUTED: rebinding arrives later. up and down move through all rows with a scroll container keeping the selection visible, hover selects, handle_action("back") returns false. Every change saves and calls settings_store.apply_key when available. page_title = "CONTROLS". signal setting_changed(key: String, value).
Acceptance: loads headless, lists at least the actions that exist, self_test() -> bool returns true; under 300 lines.
TABLET PAGE CONTRACT (KINETIC wrist tablet, decided Dec 13 2026, full spec in docs/kb/briefs/tablet.md). A page is a Control script shown in a 1280 x 800 SubViewport on the 3D tablet screen.
- extends Control. Build all UI in code in _ready(). Fill the parent with set_anchors_preset(Control.PRESET_FULL_RECT) and use containers so it works at any size. No .tscn, no class_name, preload other scripts.
- Required: var page_title: String; func refresh() -> void; func handle_action(action: String) -> bool. Actions are "up", "down", "left", "right", "accept", "back". Return true when the page used the action. Return false for "back" when the page has nothing to close, then the host goes back one page.
- Optional signals (the host connects them only when they exist): signal navigate(page_id: String, args: Dictionary) opens another page; signal back_requested; signal action_requested(action_id: String, args: Dictionary) with ids "play", "resume", "quit", "leave_match". Optional funcs: on_shown(args: Dictionary), on_hidden().
- Page ids: main_menu, loadout, customize, profile, stats, leaderboards, settings, settings_graphics, settings_audio, settings_controls, map, objectives, scoreboard, messages, logs, placeholder.
- Mouse works as well as keys and gamepad: hovering a row selects it, left click activates it (the tablet forwards real mouse events into the viewport).
- Palette: BG Color(0.02, 0.04, 0.07), PANEL Color(0.06, 0.08, 0.11, 0.9), TEXT Color(0.92, 0.94, 0.96), MUTED Color(0.55, 0.6, 0.66), RED Color(1.0, 0.25, 0.2), BLUE Color(0.25, 0.55, 1.0), CYAN Color(0.3, 0.9, 1.0), AMBER Color(1.0, 0.75, 0.2). Font sizes: title 40, heading 28, body 22, small 18. A selected row has a cyan bar on its left edge and a lighter panel. Put the palette in consts at the top of the file (never require tablet_theme.gd, it may not exist yet).
- Settings storage: ConfigFile at user://settings.cfg, section "tablet_settings". Keys: window_mode (int 0 windowed, 1 borderless, 2 fullscreen), vsync (bool), fps_cap (int, 0 means unlimited), fov (float 70 to 110), render_scale (float 0.5 to 1.0), quality (int 0 to 3), master_db, sfx_db, music_db (float -40 to 6), mouse_sens_mult (float 0.25 to 3.0), invert_y (bool), toggle_crouch (bool), toggle_ads (bool), gamepad_deadzone (float 0.05 to 0.5). After a change call settings_store.apply_key(get_tree(), key, value) when res://scripts/tablet/settings_store.gd exists (ResourceLoader.exists, then load()), otherwise just save. The old PSX look is removed from the game, so there is no PSX setting.
Never use the em dash character anywhere (code, comments, UI text, commit messages). Use plain hyphens or commas.

PREVIOUS FAILURE: failed: no code block (0s)
This is a re-brief. Write a SIMPLER and SHORTER version (under 110 lines), only use Godot 4.8 APIs you are certain about, no exotic enums, no optional extras.

PREVIOUS FAILURE: failed: no code block (28s)
This is a re-brief. Write a SIMPLER and SHORTER version (under 110 lines), only use Godot 4.8 APIs you are certain about, no exotic enums, no optional extras.

Previous error: failed: no code block (0s)
RULES FOR THIS JOB: create only the file named in this job. Do NOT edit main.gd, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character. Guard everything so it works headless. Run the smoke test from the instructions when done.

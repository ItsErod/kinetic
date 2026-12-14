# Architecture and file ownership

## Project layout (res:// is `godot/`)

```
godot/
  project.godot        Godot 4.8, Forward+, 1920x1080, physics 120 Hz, nearest texture filter. Integrator only.
  scenes/main.tscn     Root scene. Runs scripts/main.gd. Integrator only.
  scripts/
    main.gd            Entry point. Instances every PARTS script in order. Integrator only.
    input_setup.gd     Registers input actions at startup. Integrator only.
    tuning.gd          Every tuning number (from the frozen Bevy kinetic-sim crate). Integrator owns structure;
                       workers may append constants in their own clearly commented block.
    hub/               Hub level: graybox builder, dressing, PSX props.
    player/            player.gd (CharacterBody3D) and abilities/ (slide, wallrun, mantle).
    weapons/           gun.gd (hitscan carbine, procedural recoil), range_targets.gd.
    ui/                Wrist tablet, scoreboard, HUD and menus.
    psx/               PSX post process controller.
    debug/, debug_menu.gd   F5 debug menu.
    audio/  game/  match/  combat/  data/  fx/  systems/  world/  props/  ai/  save/  online/  tablet/
                       Feature parts from the workers (see ownership below).
  shaders/             PSX post shader.
  tests/smoke.gd       Headless smoke test used by the gate. Integrator only.
  tests/capture.gd     Windowed screenshot and fps capture.
  tests/duet/          Duet self tests (one per script).
  tools/gate.ps1       The gate. Integrator only.
  assets/              Committable original assets only. assets/thirdparty/ is local and git-ignored.
docs/kb/               This knowledge base.
crates/ (repo root)  Frozen Rust + Bevy build. Do not edit. Reference for tuning and design only.
```

## main.gd PARTS

`main.gd` calls `InputSetup.ensure()`, then for each path in `PARTS` that exists it does
`load(path).new()`, names the node from the file name in PascalCase and `add_child()`s it to Main, in order.
A part must therefore be a Node (Node3D, CanvasLayer, Control...) that builds everything in `_ready()`.

Current PARTS order on godot-port:

1. res://scripts/hub/hub_builder.gd
2. res://scripts/hub/hub_dressing.gd
3. res://scripts/hub/psx_props.gd
4. res://scripts/weapons/range_targets.gd
5. res://scripts/player/player.gd
6. res://scripts/weapons/gun.gd
7. res://scripts/ui/wrist_tablet.gd
8. res://scripts/psx/psx_post.gd
9. res://scripts/ui/scoreboard.gd
10. res://scripts/debug_menu.gd

Workers do not edit PARTS. In your commit message or job board row, say how your file plugs in
(a PARTS entry, a child of another part, or a helper loaded with preload). The integrator wires it.

## Autoloads

None yet. Everything is a PARTS child or a preloaded helper. Scripts that offer to be an autoload
(for example Duet's TeamManager or SpawnSystem) must also work as a plain child of Main and find each other by group.
Adding an autoload is an integrator decision and gets a line in 05-decisions.md.

## Input actions (scripts/input_setup.gd)

move_forward, move_back, move_left, move_right, jump, crouch, walk, fire, aim, reload, tablet, psx_toggle,
plus Godot's ui_cancel. Keys: WASD, mouse look, Space jump, Ctrl or C slide/crouch, Alt walk, LMB fire, R reload,
Tab tablet, F7 PSX look toggle, F5 debug menu, Esc free mouse. Planned (design round 17): Shift sprint, Q gadget,
G grenade, T inspect.

## Groups (the contract between parts)

| Group | Members | Added by |
| --- | --- | --- |
| `player` | the player CharacterBody3D | player.gd |
| `player_camera` | the player Camera3D | player.gd |
| `player_spawn` | Marker3D spawn points | hub_builder.gd |
| `target_spawn` | Marker3D range target spots | hub_builder.gd |
| `wallrun` | StaticBody3D walls you can wall run on | hub_builder.gd |
| `target` | shootable bodies with `func hit(damage: float, point: Vector3)` | range_targets.gd |
| `range_targets` | range target nodes | range_targets.gd |
| `range` | the range controller | range_targets.gd |
| `gun` | the active gun | gun.gd |
| `psx_post` | PSX post controller | psx_post.gd |
| `match_timer` | match timer | game/match_timer.gd (godot-mac) |
| `match_state`, `damage_numbers`, `screen_shake`, `config_persistence`, `localization` | services | godot-m5 scripts |
| `damageable` | anything with health | combat/health_component.gd (godot-m5), range_bot.gd (godot-duet) |
| `team_manager`, `spawn_system`, `mode_tdm`, `game_mode`, `ping_system`, `ghost_replay`, `profile_store`, `stats_tracker`, `leaderboard_client`, `range_bots`, `team_light_rigs`, `tablet_pages` | Duet services | godot-duet scripts |
| `team_red`, `team_blue` | team members | team_manager.gd |
| `spawn_red`, `spawn_blue` | team spawn points | hub or map builder |
| `game_events` | any node that emits game event signals | emitters (see below) |
| `tablet_pages` | Control pages for the wrist tablet (page_title, refresh(), handle_action(action)) | tablet/page_*.gd (godot-duet) |
| `bot_nav` | waypoint graph and cover picker | ai/bot_nav.gd (godot-duet) |
| `bot_waypoints`, `bot_cover` | Node3D nav points; a cover node's -Z points at its wall | level builders, ai/bot_squad.gd (godot-duet) |
| `neon_sign_builder`, `neon_signs` | sign builder and each built sign (meta team, flicker) | hub/neon_signs.gd (godot-duet) |
| `nanobot_fx` | running nanobot assembly effects | fx/nanobot_assembly.gd (godot-duet) |
| `objectives`, `map_markers` | Node3D markers the tablet map draws (meta map_color, map_label, team) | any objective script |
| `map_geometry` | nodes whose BoxShape3D collision the tablet map outlines | level builders |
| spectator_cam | scripts/game/spectator_cam.gd (D36, PARTS) | start(killer), stop(), is_active(); signal finished; listens to game_events died(runner, killer) and kill(killer, victim, headshot), and the player's respawned or spawned | follows meta soldier of the killer when present; restores the Camera3D that was current |
| soldier_team_fx | scripts/game/soldier_team_fx.gd (D35), child of each soldier from soldier_factory (meta team_fx) | set_team, flash_hit, set_dead; signals flashed, died_dimmed, faded; listens to owner damaged, took_damage, died, respawned, spawned and game_events died(runner, killer) | nearest FX_LIGHT_MAX soldiers get a team OmniLight3D |
| quality_presets | scripts/visual/quality_presets.gd (c98) | apply(preset) Low, Medium, High, Ultra; get_preset(); signal preset_changed(name); saved in user://graphics.cfg | settings_store quality key forwards to it |
| anim_lod | godot/scripts/game/anim_lod.gd | register(soldier), unregister(soldier), set_budget_ms(ms), get_stats() -> {count, avg_update_ms, frame_ms, budget_ms, lod_scale, near_m, far_m, levels}, level_of, updates_of, step(delta); puts registered AnimTrees in manual mode | D34 |
| anim_ledge | godot/scripts/game/anim_ledge.gd | SkeletonModifier3D on every controller driven body (anim_controller add_ledge_layer); reads optional keys ledge, ledge_dir, ledge_pull plus aiming or firing; apply(sk, inputs, delta), static hand_targets(cycle, dir); weight, phase, hands, last_amounts | D33 |
| body_assembly | godot/scripts/game/body_assembly.gd (+ shaders/body_assembly.gdshader) | assemble(node, s), disassemble(node, s), swap_loadout(soldier, new_weapon), spawn_in(soldier), is_running, fill_of, step; signals assembly_finished(node), disassembled(node); swaps material_override per mesh and restores it; soldier meta weapon | D32 |
| settings_store | godot/scripts/tablet/settings_store.gd | static get_value, set_value, all_values, defaults, apply_key(tree, key, value), apply_all(tree), self_test; user://settings.cfg tablet_settings; root metas mouse_sens_mult, invert_y, toggle_crouch, toggle_ads, gamepad_deadzone; hud keys forwarded to group visor_hud set_style | s00_M5102 (M18) |
| visor_hud | godot/scripts/ui/visor_hud.gd (+ shaders/visor.gdshader) | CanvasLayer 5; set_style(key, value), get_style(key), load_settings(path), hit(strength), restart_boot(), effective_opacity(); keys hud_color, hud_accent, hud_opacity, helmet_frame from user://settings.cfg tablet_settings; fades to 20 percent while group tablet_up or a raised tablet_rig | c57 (M17) |
| tablet_messages_feed | godot/scripts/tablet/tablet_messages_feed.gd | listens to group game_events kill(killer, victim, headshot) or died; calls add_message(sender, text, kind) on group tablet_messages; keeps 30 lines and replays them to a new page | c56 (M16) |
| page_registry | godot/scripts/tablet/page_registry.gd | static PAGE_IDS (17), path_for(id), available(), register_all(ui) -> int; ready_room.register_pages and the in game tablet use it | c56 (M16) |
| tablet_ingame, tablet_up | godot/scripts/tablet/tablet_ingame.gd | tablet action toggles a TabletRig plus TabletUI ingame; raise(), lower(), toggle(), is_up(); signal toggled(up); group tablet_up while up; player metas tablet_up, tablet_move_scale; static move_scale(tree), fire_blocked(tree); sfx play_ui(tablet_raise, tablet_lower, tablet_page) | c55 (M15) |
| game_flow play flow | godot/scripts/flow/game_flow.gd | handle_action(play, quit, leave_match, resume); play(), leave_match(), quit_game(); group match_reset nodes get reset_match() on leave; --autoplay user arg; fast and quit_enabled flags for tests | c54 (M14) |
| screen_wipe | godot/scripts/flow/screen_wipe.gd | CanvasLayer 100; await flash_to_black(t), await fade_in(t), show_linking(on), set_progress(v), alpha(); signal finished(to_black) | c54 (M14) |
| game_flow, ready_room | godot/scripts/flow/game_flow.gd, godot/scripts/flow/ready_room.gd | states BOOT, READY_ROOM, LOADING_HUB, HUB, MATCH; signal state_changed(old, new); boot(skip), build_hub(), enter_ready_room(); static should_skip_menu(), main_parts(); ready_room signal action_requested | c53 (M13) |
| tablet_rig | godot/scripts/tablet/tablet_rig.gd (+ shaders/tablet_bg_blur.gdshader) | attach_to_camera, raise, lower, force_lower, set_raised_instant, is_raised, ready_room_mode; signals raise_finished, lower_finished; uses group tablet_arm when present | c52 (M12) |
| tablet_device | godot/scripts/tablet/tablet_device.gd (+ tablet_math.gd, tablet_tuning.gd, shaders/tablet_screen.gdshader, page_status.gd) | 1280 x 800 SubViewport on a screen quad, UIRoot, forward_mouse(camera, event), set_model_path swap point, set_active, set_flash; signal screen_ready | c50 (M10) |
| viewmodel_camera | godot/scripts/game/viewmodel_camera.gd | overlay pass for layer 18 (fov 55, shared world, clear env copy); vm_camera(), overlay_active(), fov_for(); signal overlay_changed(active) | c95 (M9) |
| weapon_models (no group, RefCounted) | godot/scripts/game/weapon_models.gd | build_weapon(id, team), attach_to_hand(soldier, weapon), markers Muzzle, EjectPort, GripRight, GripLeft; soldier meta weapon | D31 |
| tablet_arm | game/tablet_arm.gd (D37) | Left forearm, glove and sleeve on the shared soldier skeleton (rest of the body hidden), layer 19, under the camera in group player_camera (or attach_to_camera); set_raise(t), play_raise(0.35), play_lower(0.25), get_wrist_socket() -> Marker3D WristSocket (+Z toward the viewer, +Y up the screen, +X right; raised it sits low and left, real size device), get_holo_socket() -> Marker3D HoloSocket (unfolds from the wrist, settles on the camera axis at 0.4 m, D97), holo_progress(), holo_size(cam) and static holo_size_for(fov, aspect) (78 percent of the width, capped at 0.9 of the height, 1280 x 800 shape), set_sway, set_ready_room, set_team, step(delta); static screen_fill_fraction, screen_width_for_fraction; signals raise_finished, lower_finished; hides viewmodel left arm segments while up |
| fp_shading | game/fp_shading.gd (D39) | Rewrites the viewmodel_arms materials in place with the realistic presets of game/duet_materials.gd (woven fabric sleeves, rubber gloves, matte black guards, worn cerakote carbine, locked team trim), moves the viewmodel rig and arms to visual layer 18, shades the fp_body and tablet_arm soldier bodies; lowers the weapon near walls unless a node is in group viewmodel_camera; signals shaded(what), wall_changed(amount) |
| viewmodel_camera | (Claude, planned) | The camera that draws visual layer 18 (the first person viewmodel) on top with a narrower fov. fp_shading.gd only checks that the group has a node |
| soldier_shading | game/soldier_shading.gd (D40) | Rewrites every third person soldier_bodies body in place with game/duet_materials.gd presets (matte black plates, woven fabric, rubber, glossy visor, locked team trim), adds a faint team rim pass, reshades on the body team_changed signal, flashes on a damaged or took_damage signal of the soldier carrier (parent or meta soldier owner) or flash(body, strength); leaves fp_body and tablet_arm bodies to fp_shading and never changes layers 19 or 20; signals shaded(body), flashed(body) |
| anim_reactions | game/anim_reactions.gd (D29) | SkeletonModifier3D after AnimAim on third person soldiers: play_hit(bone, direction, strength) flinch (0.25 s) and stagger, play_death(direction, speed) fall back, forward, sideways or slide to stop into a rest pose, is_dead(), revive(); listens to the controller dead key, the carrier damaged and died signals and game_events shot_hit; signals hit_played(bone, strength), death_started(kind), death_finished(kind), revived; after REACT_FADE_DELAY calls disassemble(soldier) on group body_assembly. The PARTS instance (group anim_reactions_manager) hands a layer to every third person soldier |
| anim_events | game/anim_events.gd (D30) | Animation event bus. Signals footstep(runner, foot, surface, strength), reload_mag_out(shooter), reload_mag_in(shooter), reload_bolt(shooter), shell_eject(shooter, position, right_dir), weapon_raise(shooter), weapon_lower(shooter), body_land(runner, strength); emit_event(name, args). Sources: soldier AnimController clip markers (EVENT_MARKERS) and inputs, viewmodel_arms signals, tablet_arm raise, the FootstepPhase autoload when present. Surface from a down ray: meta surface, else a surface group, else concrete. Not in group game_events (the event bridge owns it) |
| anim_debug_viewer | game/anim_debug_viewer.gd (D27) | CanvasLayer, action anim_debug on F12; open(), close(), toggle(); test soldier from a private SoldierFactory, orbit Camera3D (cull mask skips layer 19); cycle_state, cycle_team, cycle_armor(slot), cycle_weapon, set_speed (controller debug_speed), set_scrub (pauses, seeks), aim, pitch, firing, skeleton overlay, body toggle; readout() dict; signals opened(soldier), closed |
| anim_aim | game/anim_aim.gd (D26) | SkeletonModifier3D on third person soldiers only, after anim_parkour: look_pitch over Spine, Chest, Neck, Head; aim_amount raises the carbine; firing kicks the chest; reloading drops the support arm; turn_rate leans; fades out in AnimTuning.AIM_SUPPRESS states and when dead; amounts dict for debug |
| soldier_factory | game/soldier_factory.gd (D26) | build_soldier(team, armor := {}) -> Node3D (SoldierBody on layer 20 with AnimController, anim_parkour and anim_aim; set_anim_state(dict) takes the player anim state contract); attach_to(node, team := "", armor := {}) follows node.get_anim_state() and uses node.attach_body(body, false) when present; static controller_of(soldier), aim_of(soldier); signal soldier_built(soldier, team) |
| `anim_parkour` | parkour procedural layer on a soldier skeleton (SkeletonModifier3D): landing impact scaling, wall run lean by speed, falling arms by air_time, mantle and vault hand plants by two bone IK | game/anim_parkour.gd (godot-duet) |
| `viewmodel_arms` | first person arms and carbine (fire, reload, equip, inspect; signals fired, reload_started, mag_out, mag_in, bolt_released, reload_finished) | game/viewmodel_arms.gd (godot-duet) |
| `fp_body` | local first-person body: soldier body under the player, camera bob and head roll tied to the anim state | game/fp_body.gd (godot-duet) |
| `anim_controllers` | AnimationTree state machines on soldier bodies (state, update(inputs), force_state, blend_weights) | game/anim_controller.gd (godot-duet) |
| `soldier_bodies` | realistic code-built humanoid soldier bodies (Skeleton3D child "Skeleton3D", 19 SkeletonProfileHumanoid bones, swappable armor: set_armor(slot, id) for helmet, torso, arms, legs, signal armor_changed(slot, id), team strips) | game/soldier_body.gd, game/soldier_armor.gd, game/mesh_kit.gd (godot-duet) |
| `duet_event_bridge` | relays range bot and health component hits and deaths as shot_hit and kill (also in game_events) | game/duet_event_bridge.gd (godot-duet) |
| `leaderboard_mock` | offline server for leaderboard_client mock mode (handle, serve) | net/leaderboard_mock.gd (godot-duet) |
| `team_score_banner` | top of screen red vs blue score and clock | match/team_score_banner.gd (godot-duet) |


### Optional anim state keys (Duet, D28, Dec 13, 10:40 PM ET)

The anim state contract (05-decisions.md) stays the required set. Duet's animation code also reads these optional keys
when present, so a player, bot or remote player may add them; missing keys fall back as noted.

| Key | Type | Read by | Meaning and fallback |
| --- | --- | --- | --- |
| state | String | anim_controller | Forces the state by name (remote players can send the sender's state); otherwise picked from the other keys |
| vertical_speed | float | anim_controller | Rise or fall speed in m/s; falls back to vel_local.y |
| mantle_height | float | anim_controller, anim_parkour | Ledge height above the feet; at or under VAULT_MAX_HEIGHT picks vault, also sets hand plant height |
| ledge, ledge_hang | bool | anim_controller, anim_ledge | Hanging on a ledge (ledge_hang state; anim_ledge puts both hands on the ledge, D33) |
| ledge_dir | float -1 to 1 | anim_ledge | Shimmy left (negative) or right, hand over hand; 0 or missing hangs still |
| ledge_pull | float 0 to 1 | anim_ledge | Pull up into the mantle (hips rise, knees come up); 0 or missing is a plain hang |
| slide_kick | bool | anim_controller | Slide kick (movement melee) while sliding |
| wallrunning | bool | anim_controller | Set false to keep wallrun_side without the wall run state (default true) |
| mantle | bool | anim_controller | Alias of mantling |
| reloading, firing, aim_amount, turn_rate | bool, float | anim_aim | Already in the contract; anim_aim uses them on third person soldiers only |

## Game event signals

Emitted by any node in group `game_events`. Listeners connect only to names they know and accept fewer
arguments than listed. A null actor means the local player. Teams are the strings "red" and "blue".

| Signal | Arguments |
| --- | --- |
| `kill`, `player_killed` | killer, victim, headshot |
| `weapon_fired` | shooter |
| `shot_hit` | shooter, target, headshot |
| `wall_run_ended`, `wall_run_distance` | runner, meters |
| `slide_started` | runner |
| `mantle_started`, `mantled` | runner |
| `match_started`, `match_ended` | (none), winner |
| `match_time_up` | (none) |
| `run_started`, `run_finished` | (none), time_ms |

Full Duet API notes: `godot/docs/duet-architecture.md` on godot-duet.

## File ownership

Rule: the worker that created a file owns it. Only the owner edits it, except the integrator, who may make the
smallest fix needed to pass the gate during review. To change someone else's file, open a question.

| Owner (branch) | Files |
| --- | --- |
| Integrator: Claude Code (godot-claude, godot-port) | project.godot, scenes/main.tscn, scripts/main.gd, scripts/input_setup.gd, scripts/tuning.gd, tools/gate.ps1, tests/smoke.gd, tests/capture.gd, shaders/, docs/kb/README.md structure |
| Claude Code (godot-claude) | hub/hub_builder.gd, hub/hub_dressing.gd, hub/psx_props.gd, player/player.gd, player/abilities/slide.gd, wallrun.gd, mantle.gd, weapons/gun.gd, weapons/range_targets.gd, ui/wrist_tablet.gd, psx/psx_post.gd, plus files named in chunks c12 to c20 (HUD, pause menu, lighting, audio, range loop, boot flow) |
| M1 Pro (godot-mac) | debug_menu.gd, debug/debug_toggles.gd, debug/debug_actions.gd, audio/audio_buses.gd, audio/footstep_audio.gd, ui/scoreboard.gd, game/match_timer.gd, props/ammo_pickup.gd, game/respawn_manager.gd, and every file named in G jobs (see job board) |
| M5 Pro (godot-m5) | match/match_state.gd, match/match_results.gd, match/capture_zone.gd, match/killcam_stub.gd, combat/health_component.gd, combat/damage_numbers.gd, combat/damage_types.gd, data/weapon_stats.gd, data/recoil_pattern.gd, fx/tracer_spawner.gd, fx/camera_fov_kick.gd, fx/screen_shake.gd, systems/*.gd, audio/footstep_surfaces.gd, world/*.gd |
| Claude Duet (godot-duet) | game/team_manager.gd, game/spawn_system.gd, game/mode_tdm.gd, game/ghost_replay.gd, game/ping_system.gd, ai/*.gd, save/*.gd, online/*.gd, tablet/*.gd, fx/team_light_rig.gd, fx/nanobot_assembly.gd, hub/neon_signs.gd, match/team_score_banner.gd, net/leaderboard_mock.gd, game/soldier_body.gd, game/soldier_armor.gd, game/mesh_kit.gd, game/anim_*.gd, game/fp_body.gd, game/viewmodel_arms.gd, game/soldier_factory.gd, tests/duet/, godot/docs/duet-*.md, .duet/status.json |
| Strata (local, PC) | s-job files, assigned per job (tests, perf overlay, tools). Listed in its job board section. |
| KINETIC bot | docs/kb/ (except each worker's own job board section and question files), docs/HUB_BRIEF.md |

Known overlaps to watch: M1 G025 (floating damage numbers) and G027 (screen shake) duplicate M5004 and M5010,
G017 (rain splash) duplicates M5025, G018 (neon flicker) overlaps M5016 and D16. The first one merged wins;
the KINETIC bot drops the duplicates from the queues.

## Pipeline

1. A worker commits one job to its branch and pushes.
2. Claude Code's review pass on the PC (every few chunks, and every 20 minutes overnight) cherry-picks new
   commits from godot-mac, godot-m5 and godot-duet onto godot-claude, runs the gate, and asks Claude to fix
   failures with the smallest edit. Passing commits are kept.
3. godot-claude is fast-forwarded into godot-port.
4. The auto-builder on the PC exports a Windows EXE on every godot-port commit to Ethan's desktop:
   `KINETIC Builds\KINETIC v0.2.0-dev.N\KINETIC.exe`, with a `KINETIC Latest` shortcut.
5. Releases: tagged on GitHub with a Windows zip.

## Additions, Dec 13, 2026 9:55 PM ET (KINETIC bot)

Function keys: F1 what to test, F2 whats new, F3 perf overlay, F4 frame graph, F5 debug menu, F6 controls overlay, F7 PSX look,
F8 movement trail, F9 feedback, F10 record input, F11 replay input, F12 anim debug viewer. Gameplay: T inspect (new), planned Shift sprint, Q gadget, G grenade.

New ownership rows:

| Owner (branch) | Files |
| --- | --- |
| Claude Code (godot-claude) | bots/*.gd (waypoint_builder, waypoint_graph, bot_agent, bot_brain, bot_parkour, bot_manager), hub/parkour_course.gd, hub/skyline_backdrop.gd, player/abilities/vault.gd, game/range_challenge.gd, tests/routes/*.json, tools/gate.ps1 |
| Claude Duet (godot-duet) | game/ animation files (soldier model, anim controller, first person body, viewmodel arms, third person factory, anim_tuning.gd, anim_events.gd, anim_reactions.gd, weapon_models.gd, body_assembly.gd, anim_ledge.gd, anim_lod.gd, soldier_team_fx.gd, spectator_cam.gd), tests/duet/test_anim_*.gd |
| M1 Pro (godot-mac) | ui/version_tag.gd, whats_new_popup.gd, test_checklist.gd, feedback_toast.gd, frame_graph.gd, speedometer.gd, range_timer_hud.gd, wallrun_arc.gd, reload_ring.gd, damage_indicator.gd, compass.gd, controls_overlay.gd, audio/ui_sounds.gd, debug/playtest_overlay.gd |
| M5 Pro (godot-m5) | systems/ (two_bone_ik, spring_damper, locomotion_blend, footstep_phase, flow_meter, range_scoring, bot_callsigns, bot_aim_model, cover_scoring, bot_parkour_planner, perf_budget, feedback_schema), data/ (range_challenges, weapon_profiles), fx/ (muzzle_flash_fx, shell_eject), match/killstreak_tracker.gd, audio/ (movement_sfx, sfx_recipes, hit_feedback_sfx, reverb_zones), world/ (wallrun_strip_marker, storm_lightning, fog_mood_controller, steam_vent_fx, searchlight_sweep), debug/ (feedback_capture, frame_stats, playtest_runner, recording_hotkeys) |
| Gaming PC (godot-strata) | debug/input_recorder.gd, debug/perf_overlay.gd, debug/movement_trail.gd, tests/unit/*.gd, tools/*.ps1 |

New groups: `bot`, `bot_manager`, `bot_waypoint`, `waypoint_graph`, `soldier_factory`, `flow_meter`, `killstreaks`, `feedback_capture`, `frame_stats`,
`playtest_runner`, `movement_sfx`, `hit_feedback_sfx`, `ui_sounds`, `reverb_zone` (Area3D with meta zone), `version_tag`, `whats_new`, `test_checklist`, `toast`, `spectator_cam`, `anim_lod`.

Anim state contract and the extra game_events signals are in 05-decisions.md (2026-12-13, 9:55 PM ET entry).

## Tablet

One tablet UI everywhere (ready room, hub, matches). Groups: tablet_ui (scripts/tablet/tablet_ui.gd, the shell with the
page registry, menu stack, tabs and chrome), tablet_device (scripts/tablet/tablet_device.gd, the 3D device with its
1280 x 800 viewport and mouse forwarding), tablet_rig (scripts/tablet/tablet_rig.gd, raise and lower), game_flow
(scripts/flow/game_flow.gd). Shell signals: page_changed(id), action_requested(action_id, args) with play, resume, quit,
leave_match, close_requested. Pages follow the TABLET PAGE CONTRACT in briefs/tablet.md.

File ownership: tablet_ui, tablet_device, tablet_rig, ready_room and game_flow are Claude Code's. While Claude Code is
paused (inbox M9 to M17) Duet builds them on godot-duet; Claude Code takes them back when it returns. page_*.gd files
are shared: the worker that created a page owns it. Tablet tuning numbers: scripts/tablet/tablet_tuning.gd.

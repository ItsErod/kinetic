# Duet scripts: architecture

Standalone GDScript pieces written by the duet worker on branch godot-duet. None of them edits an existing
file, and none needs another to exist. They meet the rest of the game only through groups and signals:

- The player is a CharacterBody3D in group `player`.
- Teams are the strings `"red"` and `"blue"`. A node's team is read, in order, from its meta `team`,
  a `team` property, or membership in group `team_red` or `team_blue`. `team_manager.gd` writes the meta
  and the group, so everything else can read teams without it.
- Game events are signals on any node in group `game_events`. Each script connects only to the signal
  names it knows and ignores the rest, and also picks up `game_events` nodes added after it. Handlers take loose optional arguments, so an emitter may send
  fewer arguments than listed. When the first argument (the actor) is null, the event is the local player's.

Event signal names the duet scripts listen for:

| Signal | Arguments | Used by |
| --- | --- | --- |
| `kill`, `player_killed` | killer, victim, headshot | mode_tdm, stats_tracker |
| `weapon_fired` | shooter | spawn_system (ends protection), stats_tracker |
| `shot_hit` | shooter, target, headshot | stats_tracker |
| `wall_run_ended`, `wall_run_distance` | runner, meters | stats_tracker |
| `slide_started` | runner | stats_tracker |
| `mantle_started`, `mantled` | runner | stats_tracker |
| `match_started`, `match_ended` | (none), winner | stats_tracker |
| `match_time_up` | (none) | mode_tdm |
| `run_started`, `run_finished` | (none), time_ms | ghost_replay |

Every script has a headless self test in `godot/tests/duet/`, run with
`godot --headless --path godot -s res://tests/duet/test_<name>.gd` (exit code 0 means pass).

## scripts/game/team_manager.gd

Purpose: assigns members to red or blue, auto-balances the teams and owns the team colors.

Wiring: autoload named `TeamManager`, or a child of main. Joins group `team_manager`.

Public API:
- Constants `RED`, `BLUE`, `TEAMS`, `COLOR_RED` (#ff2a3a), `COLOR_BLUE` (#2a7bff).
- Static `is_valid_team(team)`, `other_team(team)`, `color_for(team)`.
- `assign(member, team = "") -> String`: an empty or invalid team picks the smaller team (red on a tie) for a
  new member and keeps the current team for an existing one.
- `switch_team(member) -> String`, `remove(member)`, `clear()`.
- `team_of(member)`, `members_of(team)`, `count(team)`, `smaller_team()`, `is_balanced()`.
- `rebalance() -> Array[Node]`: moves the newest joiners from the bigger team until the gap is within
  `max_imbalance`. With `protect_player` on, the player only moves when nobody else can.
- Exports: `auto_balance` (rebalance when someone leaves), `max_imbalance`, `protect_player`.

Signals: `team_changed(member, old_team, new_team)` (new_team is "" on removal),
`teams_rebalanced(moved: Array)`.

Side effects on members: meta `team` and group `team_red` or `team_blue`. Members that leave the tree
are forgotten automatically.

## scripts/game/spawn_system.gd

Purpose: picks the safest spawn point for a team and gives fresh spawns short protection.

Wiring: child of main, or autoload named `SpawnSystem`. Joins group `spawn_system`. Spawn points are any
Node3D in group `spawn_red` or `spawn_blue`.

Public API:
- `spawn(body, team = "") -> Node3D`: moves the body to the best point (keeping the point's yaw), zeroes its
  velocity, clears meta `dead` and starts protection. Returns the point, or null when there is none.
- `pick_spawn(team, exclude = null) -> Node3D`: unblocked points first (nobody within `blocked_radius`), then
  the point whose nearest living enemy is farthest away, then the least recently used.
- `spawn_points(team)`, `enemies_of(team, exclude)`, static `team_of(node)`.
- `start_protection(body, seconds)`, `end_protection(body)`, `is_protected(body)`, `time_left(body)`,
  `damage_scale(body)` (0.0 while protected, multiply incoming damage by it), `tick(delta)`.
- Exports: `protection_time` (2 s), `blocked_radius`, `fallback_to_any` (use the other team's points when a
  team has none).

Signals: `spawned(body, point, team)`, `protection_started(body, duration)`, `protection_ended(body)`.

Combatants are read from groups `player`, `team_red`, `team_blue` and `combatants`; meta `dead` = true skips
one. Protected bodies carry meta `spawn_protected` = true. Firing (`weapon_fired` on `game_events`) ends
the shooter's protection.

## scripts/game/mode_tdm.gd

Purpose: team deathmatch rules: score limit, time limit, win and draw.

Wiring: child of main when a TDM match starts; call `start_match()`. Joins groups `game_mode` and
`mode_tdm`.

Public API:
- `start_match()`, `register_kill(killer, victim) -> String`, `add_score(team, amount) -> bool`.
- `advance(delta)`, `set_time_left(seconds)`, `time_up()`, `leading_team()`, `has_time_limit()`.
- State: `scores` ({"red": int, "blue": int}), `time_left`, `running`, `ended`, `winner`.
- Exports: `score_limit` (50), `time_limit` (600 s, 0 for none), `points_per_kill`, `teamkill_penalty`
  (0 by default, scores never go below 0), `use_internal_clock`.

Signals: `match_started(score_limit, time_limit)`, `score_changed(team, score, scores)`,
`time_left_changed(seconds_left)` (once per whole second), `match_won(team)`, `match_draw()`,
`match_ended(winner, scores)` (winner "" on a draw).

Time limit hookup: the internal clock counts down by default. Turn `use_internal_clock` off to drive it with
`set_time_left()` or `time_up()`, or emit `match_time_up` on a `game_events` node. Kills arrive through
`register_kill()` or the `kill` and `player_killed` event signals.

## scripts/ai/range_bot.gd

Purpose: a moving practice bot for the firing range. It walks a Path3D (ping-pong on open paths, loops on
closed ones), strafes side to side, hops at random intervals, takes damage and respawns.

Wiring: `RangeBot.new()` added as a child of the range or main, then `set_patrol_path(path)` or the
`patrol_path_node` export. Without a path it strafes around where it started. Joins groups `range_bots`
and `damageable`. Builds its own capsule collision and placeholder capsule mesh (origin at the feet).

Public API:
- `take_damage(amount, hit_pos = Vector3.ZERO, headshot = false) -> float`: headshots multiply by
  `headshot_multiplier` (2.0); returns damage dealt, clamped to remaining health; ignored while dead.
- `respawn()`, `is_dead()`, `set_patrol_path(path)`, `get_patrol_path()`, `step(delta)`.
- State: `health`, `dead` (also meta `dead`).
- Exports: `max_health`, `respawn_time`, `patrol_speed`, `ping_pong`, `strafe_speed`, `strafe_range`,
  `strafe_switch_min/max`, `jump_speed`, `jump_interval_min/max`, `gravity`, `height`, `radius`, `rng_seed`.

Signals: `damaged(bot, amount, hit_pos, headshot, health_left)`, `died(bot, headshot)`, `respawned(bot)`.

## scripts/save/profile_store.gd

Purpose: the player profile (name, team preference, loadout ids, settings snapshot, extra sections) saved to
`user://profile.json` with a schema version and step by step migration.

Wiring: autoload named `ProfileStore`, or a child of main. Joins group `profile_store`. Loads on ready.

Public API:
- `load_profile() -> bool` (false when the file was unreadable; it is kept as `<path>.bad`),
  `save_profile() -> bool` (writes a temp file, then swaps it in).
- `get_player_name()` / `set_player_name()` (trimmed, at most 24 characters, never empty),
  `get_team_preference()` / `set_team_preference()` ("", "red" or "blue"),
  `get_loadout_ids()` / `set_loadout_ids()` (unique, non-empty strings), `get_settings_snapshot()` /
  `snapshot_settings(dict)`, `get_section(key)` / `set_section(key, dict)`, `reset_to_defaults()`.
- Static `defaults()`, `migrate(data)`, `sanitize(data)`, `clean_name(text)`.
- Exports: `path`, `load_on_ready`, `autosave`. State: `profile`, `loaded_version`.

Signals: `profile_loaded(profile)`, `profile_saved(path)`, `profile_changed(key)`.

Schema: version 2 is `{schema_version, name, team_preference, loadout_ids, settings, sections}`. Version 1
(`version`, `team`, single `loadout`) and files with no version migrate to 2. Newer versions load the known
fields with a warning.

## scripts/save/stats_tracker.gd

Purpose: lifetime and per-match stats for the local player: kills, deaths, headshots, shots fired and hit,
accuracy, wall run distance, slides, mantles and matches played.

Wiring: autoload named `StatsTracker`, or a child of main. Joins group `stats_tracker`. Connects to the
event signals listed at the top on every `game_events` node, including ones added later.

Public API:
- `begin_match()`, `end_match()`, `add(key, amount = 1)`, `get_stat(key, lifetime = false)`,
  `accuracy(lifetime = false)`, `reset_lifetime()`.
- `load_from_profile()`, `save_to_profile() -> bool` (false when no `profile_store` is present).
- Static `blank()`, `accuracy_of(stats)`, `kd_of(stats)`. State: `lifetime`, `match_stats`, `in_match`.
- Export: `save_on_match_end`.

Signals: `stats_changed(key, match_value, lifetime_value)`, `match_stats_finalized(match_stats)` (includes
`accuracy`).

Saving: lifetime stats go into the profile's `stats` section through `set_section()` and `save_profile()` on
the first node in group `profile_store`, and load from it on ready.

## scripts/online/leaderboard_client.gd

Purpose: HTTPRequest client for the future leaderboard API at https://api.kinetic.erod.dev, with an offline
mock that is on by default. Uses no keys or tokens.

Wiring: autoload named `LeaderboardClient`, or a child of main. Joins group `leaderboard_client`.

Public API:
- `submit_run({player_name, map_id, time_ms, team?}) -> int` and `fetch_top(map_id, limit = 10) -> int`
  return a request id; the answer always comes later as exactly one signal.
- `pending_count()`, `cancel_all()`, `clear_mock()`, static `validate_run(run)`,
  `handle_response(id, kind, map_id, result, code, body)` (turns an HTTP reply into a signal).
- Exports: `mock_mode` (true), `base_url`, `timeout_seconds` (8), `max_in_flight` (4).

Signals: `run_submitted(request_id, result)`, `top_fetched(request_id, map_id, entries)`,
`request_failed(request_id, kind, message)` with kind `invalid`, `busy`, `network`, `timeout`, `http` or
`parse`.

Assumed endpoints (change when the server exists): `POST /v1/runs` returning `{rank, best_time_ms, run_id}`
and `GET /v1/leaderboards/{map_id}/top?limit=N` returning `{entries: [...]}`. The mock keeps each player's
best time per map in memory and ranks fastest first.

## scripts/game/ghost_replay.gd

Purpose: records a body's transform at 20 Hz during a run, saves and loads it, and plays it back as a
translucent capsule ghost.

Wiring: child of main or a run course. Joins group `ghost_replay`. Records the first node in group `player`
unless `set_target()` names another. With `auto_record` on, `run_started` and `run_finished` on
`game_events` start and stop recording.

Public API:
- `start_recording() -> bool`, `stop_recording() -> int`, `play(from_seconds = 0) -> bool`,
  `stop_playback()`, `sample_at(seconds) -> Transform3D` (interpolated), `duration()`, `tick(delta)`.
- `save_ghost(name, meta = {}) -> bool` and `load_ghost(name) -> bool` use `user://ghosts/<name>.json`
  (format version 1, one `[x, y, z, qx, qy, qz, qw]` row per frame). A bad file leaves the current frames.
- `set_target(node)`, `get_target()`, `ghost_node()`. State: `frames`, `recording`, `playing`.
- Exports: `ghost_color`, `ghost_height`, `ghost_radius`, `loop_playback`, `auto_record`, `feet_origin`.

Signals: `recording_started()`, `recording_stopped(frame_count)`, `playback_started(frame_count)`,
`playback_finished()`.

Recording stops by itself at 20 minutes or when the target disappears.

## scripts/game/ping_system.gd

Purpose: tactical ping. A ray from the camera marks a spot with a team colored marker and a live distance
readout. Team-only, expires after 8 s, at most 3 per player (the oldest is replaced).

Wiring: child of main. Joins group `ping_system`. Registers a `ping` action on the middle mouse button when
no `ping` action exists, and pings from the local player with the viewport camera when it is pressed.

Public API:
- `ping(owner, camera = null) -> Node3D` (null when the ray hits nothing within `max_range`),
  `ping_at(owner, world_pos, normal = UP) -> Node3D` (for direct or network pings).
- `raycast(from, to, exclude_owner)`, `active_pings()`, `pings_for_team(team)`, `count_for(owner)`,
  `clear()`, `tick(delta)`, static `team_of(node)`, `color_for(team)`, `distance_text(meters)`.
- Exports: `lifetime` (8), `max_per_owner` (3), `max_range` (300), `ray_mask`, `register_input`,
  `marker_size`.

Signals: `ping_added(marker, owner, team)`, `ping_removed(marker, reason)` with reason `expired`,
`replaced` or `cleared`.

The viewer is the first node in group `player`. Pings from another team are hidden from the viewer.

## scripts/fx/team_light_rig.gd

Purpose: red or blue character lighting: a rim SpotLight3D behind and above the character and a softer
fill OmniLight3D in front, with intensity presets and a damage flicker.

Wiring: `TeamLightRig.attach(character, team = "", preset = "normal")` or add it as a child of a character.
Joins group `team_light_rigs`.

Public API:
- Static `attach(character, team, preset) -> Node3D`, `color_for(team)`, `team_of(node)`.
- `set_team(team)`, `set_preset(name) -> bool` with presets `off`, `subtle`, `normal`, `hero`,
  `flicker(strength = 1, duration = -1)`, `tick(delta)`, `rim_energy()`, `fill_energy()`.
- State: `rim`, `fill`, `flickering`. Exports: `team`, `preset`, `aim_height`, `flicker_time`,
  `flicker_depth`, `rng_seed`.

Signals: `flicker_finished()`.

With no team given it reads the parent's team. It follows `team_changed` from the `team_manager` group and
flickers on the parent's own `damaged` or `took_damage` signal (range_bot.gd has `damaged`). Shadows are
off on both lights to keep the cost low.

## Animation and player models (D21 to D28)

Realistic Mirror's Edge style soldiers built in code on one humanoid skeleton, with a state machine, procedural layers
and a debug viewer. Every number lives in `scripts/game/anim_tuning.gd`. Optional model and clip files load from the
git-ignored `res://assets/local/` folder when present; a clean clone runs on the code-built fallback.

| File | Role |
| --- | --- |
| `game/mesh_kit.gd` | Static mesh builders (beveled boxes, lathes, ellipsoids) and PBR material presets with shared noise detail maps |
| `game/soldier_body.gd` | The soldier: Skeleton3D with 19 SkeletonProfileHumanoid bones, code-built base body, team colours, armor slots, layer and first person helpers |
| `game/soldier_armor.gd` | Armor kit: helmet, torso, arms, legs, two ids each, about 4k triangles per piece at most |
| `game/anim_clips.gd`, `game/anim_clips_parkour.gd` | Procedural clips for the 15 states |
| `game/anim_controller.gd` | AnimationTree state machine; `follow(node)` or `set_anim_state(dict)`; picks the state from the anim state contract |
| `game/anim_parkour.gd` | SkeletonModifier3D: landing squash, wall run lean, falling arms, mantle and vault hand plants (two bone IK) |
| `game/anim_aim.gd` | SkeletonModifier3D on third person soldiers: look pitch, carbine raise, fire kick, reload, turn lean |
| `game/fp_body.gd` | First person body under the player on layer 19, head and helmet as shadow only, camera bob and roll |
| `game/viewmodel_arms.gd` | Realistic first person arms and carbine |
| `game/soldier_factory.gd` | Group `soldier_factory`: `build_soldier(team)` and `attach_to(node)` for bots and remote players (layer 20) |
| `game/anim_debug_viewer.gd` | F12 viewer: orbit camera, state, team, armor, weapon, speed, scrub, aim, skeleton overlay |

Wiring: `fp_body`, `viewmodel_arms`, `soldier_factory` and `anim_debug_viewer` are in main.gd PARTS. Groups:
`soldier_bodies`, `anim_controllers`, `anim_parkour`, `anim_aim`, `fp_body`, `soldier_factory`, `anim_debug_viewer`.
Signals: `team_changed`, `armor_changed(slot, id)` on soldiers, `state_changed(from, to)` on controllers,
`soldier_built(soldier, team)` on the factory, `opened(soldier)` and `closed` on the viewer. The parkour layer listens
for `landed(runner, impact_speed)` on group `game_events`.

Inputs: the player anim state contract (docs/kb/05-decisions.md) plus the optional keys listed in
docs/kb/02-architecture.md. Visual layers: 19 is the local first person body, 20 is every third person soldier.

Notes for whoever reads bone poses: Skeleton3D restores the unmodified pose after each update, so read the drawn pose
(after the modifiers) from the `<Bone>Part` BoneAttachment3D nodes, not from `get_bone_global_pose`.

Tests: `tests/duet/test_soldier_body.gd`, `test_anim_controller.gd`, `test_fp_body.gd`, `test_viewmodel_arms.gd`,
`test_anim_parkour.gd`, `test_soldier_factory.gd`, `test_anim_debug_viewer.gd` and the gate test
`test_anim_all_states.gd`, which feeds every state to a first person body and to red, blue and neutral soldiers and
checks each state plays with a sane, finite pose.

## How Duet materials are lit (D39 to D41)

game/duet_materials.gd holds every realistic preset Duet uses, matched to the locked concept in docs/kb/concept/:
matte black layered armor (#2C2C31, #111214), charcoal woven fatigues (#3B3C39), the carrier (#4E4C44), rubberized
gloves and boots, a glossy dark visor, painted team bands (#E3262E red, #2E7DFF blue, a little darker as paint), worn
black polymer and cerakote with scuffed edges, machined aluminum and a scratched steel blade. No image files: the woven
normal, scuff mask and grain are generated. docs/kb/modeling-reference.md (inbox M8) sets the realism rules: at most
one thin emissive accent per item, which is the visor slit on a soldier and the sight dot on the carbine.

- They are meant for the arena's realistic lighting: GI with soft bounce light and reflection probes or SSR. The armor
  and fabric are dark and rough, so they read through edges, scuffs, the woven normal and team light, not albedo.
- Do not light them flat or unshaded. Without reflections the visor and the steel look grey and dead.
- Team colour comes from the painted bands, the one visor slit accent and a faint fresnel rim pass (blend add). Keep
  glow and bloom on so the slit reads at distance; check under red and blue light, not only grey studio light.
- Filtering is always linear with mipmaps and anisotropy. Never nearest.
- The viewmodel sits on visual layer 18 for a narrower fov camera (group viewmodel_camera). Without that camera,
  fp_shading.gd lowers the weapon near walls so it never clips.
- tests/duet/test_visual_rules.gd keeps this true: it scans godot/scripts/game and Duet's tablet pages for retro look
  wording (nearest filtering, screen-door shading, low poly, triangle caps) and checks at run time that every material
  on a soldier, the viewmodel and the tablet arm is a Duet preset with linear anisotropic filtering and solid or alpha fading.

## Wrist tablet hologram (D97)

tablet_arm.gd follows the bot's answer of Dec 13, 10:58 PM ET: the wrist device is real size and, raised, sits low and
left (TABLET_WRIST_RAISED_POS) with its screen turned toward the eye. get_holo_socket() is where the tablet device puts
its unlit hologram plane: it starts on the wrist device and unfolds (holo_progress, from TABLET_HOLO_UNFOLD_START of
the raise) to the camera axis 0.4 m out. holo_size(cam) sizes it from the live fov and viewport aspect. The plane is
Claude's (c50, c52); Duet only provides the sockets and the sizes.

## Hit reactions and deaths (D29)

game/anim_reactions.gd is an additive SkeletonModifier3D after AnimAim. Flinches spread from the hit bone to its
parents (REACT_SPREAD) and push away from the shooter; strong hits stagger. Deaths pick fall_back, fall_forward,
side_left, side_right or slide_stop from the shot direction and the controller state, ease into a rest pose, emit
death_finished, and REACT_FADE_DELAY later hand the soldier to group body_assembly to disassemble. Inputs: the
controller's dead key, the carrier's damaged and died signals, game_events shot_hit.

## Animation event bus (D30)

game/anim_events.gd, group anim_events (not game_events, whose first node is the event bridge). Signals:

| Signal | When |
| --- | --- |
| footstep(runner, foot, surface, strength) | a clip passes a foot marker (EVENT_MARKERS), or FootstepPhase steps for the player |
| reload_mag_out(shooter), reload_mag_in(shooter), reload_bolt(shooter) | viewmodel signals, or the third person reload timeline (EVENT_RELOAD_MARKS) |
| shell_eject(shooter, position, right_dir) | the viewmodel fires, or a third person soldier's shots or firing edge |
| weapon_lower(shooter), weapon_raise(shooter) | sprint in and out, tablet up and down |
| body_land(runner, strength) | a jump or fall lands (fall speed / EVENT_LAND_FULL_SPEED) |

Surface: the floor collider's meta "surface", else one of EVENT_SURFACES as a group, else "concrete".

## Third person weapons (D31)

game/weapon_models.gd builds the held weapons in code: carbine, smg, pistol, shotgun, marksman and knife, with realistic
lengths (carbine about 0.92 m, pistol 0.21 m, knife 0.32 m), Duet material presets and one emissive accent at most. Each
weapon has Muzzle, EjectPort, GripRight and GripLeft markers. attach_to_hand(soldier, weapon_or_id) puts it under the
RightHandPart bone attachment as "Weapon", replaces the old one, copies the soldier's layer and sets soldier meta
"weapon". soldier_factory adds the default weapon after set_visual_layer. A GLB at assets/models/weapons/<id>.glb, when
one exists, replaces the code shape. Note: a later set_visual_layer on the body does not relayer the weapon; call
attach_to_hand again after a layer change.

## Viewmodel overlay pass (c95)

game/viewmodel_camera.gd (group viewmodel_camera) renders visual layer 18 (the viewmodel, moved there by fp_shading.gd)
with its own Camera3D at 55 degrees in a SubViewport that shares the world, so the arms and weapon are lit by the same
sun, sky ambient and probes. The overlay camera uses a copy of the world Environment with a clear background and no
fog, volumetric fog, glow or screen space effects. It sits on canvas layer -1: above the 3D world, below the HUD. The
player camera stops drawing layer 18 while the overlay is active, and gets it back when the node is disabled or freed.

## Tablet device (c50)

scripts/tablet/tablet_device.gd is the physical tablet: a code built rugged frame (or tablet.glb with a ScreenAnchor
marker when it exists), a screen QuadMesh facing +Z with shaders/tablet_screen.gdshader, and a 1280 x 800 SubViewport
whose Control root "UIRoot" holds the pages. forward_mouse(camera, event) intersects the camera ray with the screen
quad (tablet_math.ray_hit_quad, no physics) and pushes a copy of the event into the viewport at the hit pixel, with a
cyan cursor ring. set_active(true) forwards keys and joypad input too. Tuning in scripts/tablet/tablet_tuning.gd.

## Tablet rig (c52)

scripts/tablet/tablet_rig.gd (group tablet_rig) owns the raise and lower. It drives the Duet tablet_arm (or a
placeholder forearm) and puts the tablet_device at the arm's HoloSocket, frame hidden, scaled so the screen fills
TabletTuning.SCREEN_WIDTH_FRACTION of the window width at the camera's current fov. While raised it dips the camera
(pitch, drop, fov pull, applied as deltas so other camera code keeps working, undone on lower and on free) and blurs
the world behind on CanvasLayer 60, except the screen rectangle (screen_rect_uv()).

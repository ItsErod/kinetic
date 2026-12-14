# Claude Code briefs c21 to c42

Run in order. A brief starting with #REVIEW runs a review and merge pass first. Anything named Duet-owned is wired, never written, by Claude.

## c21_anim_state_contract: Player anim state contract and event signals

Ethan priority: P1 animations
Main file: `godot/scripts/player/player.gd`

Animation support, step 1 of 3 (Claude Duet owns the animation system in godot/scripts/game/, you only expose the data it needs). Edit godot/scripts/player/player.gd and the abilities slide.gd, wallrun.gd, mantle.gd.
PLAYER ANIM CONTRACT (decided Dec 13, see docs/kb/05-decisions.md). Duet's animation system and the bots read exactly these names, so do not rename them.
func get_anim_state() -> Dictionary with keys: speed (float, horizontal m/s), vel_local (Vector3, velocity in body yaw space, forward is -Z), wish_local (Vector2, x right, y back, from input), on_floor (bool), crouched (bool), sprinting (bool), sliding (bool), wallrun_side (int, -1 wall on left, 1 wall on right, 0 none), mantling (bool), mantle_t (float 0 to 1), vaulting (bool), air_time (float seconds), look_pitch (float radians, positive looks up), turn_rate (float radians per second of yaw), aiming (bool), aim_amount (float 0 to 1), firing (bool), reloading (bool), inspecting (bool), health_ratio (float 0 to 1), dead (bool), team (String "red", "blue" or "").
Signals (the owner node is also in group "game_events"): jumped(runner), landed(runner, impact_speed), slide_started(runner), slide_ended(runner), wall_run_started(runner, side), wall_run_ended(runner, meters), mantle_started(runner), mantled(runner), vault_started(runner), died(runner, killer), respawned(runner). The gun adds weapon_fired(shooter), reload_started(shooter), reload_finished(shooter), inspect_started(shooter).
- Add all the signals above to player.gd (declare the ones the player emits: jumped, landed, slide_started, slide_ended, wall_run_started, wall_run_ended, mantle_started, mantled, vault_started, died, respawned) and add_to_group("game_events") in _ready.
- Implement get_anim_state() reading the abilities (slide.sliding, wallrun.running and wallrun.side, mantle.active and its t over MANTLE_DURATION). Use a null-safe lookup for abilities; missing ones mean false. If player.gd has no health yet, health_ratio is 1.0 and dead false, and team comes from meta "team" if set. aiming, firing, reloading, inspecting come from the first node in group "gun" using "x" in obj checks, defaulting to false.
- Emit jumped when a jump is consumed, landed on the floor transition with impact_speed = abs of the vertical speed just before landing, slide_started and slide_ended from slide.gd, wall_run_started(self, side) when wallrun.gd latches and wall_run_ended(self, meters) when it lets go (meters is distance travelled along the wall), mantle_started and mantled from mantle.gd. Vault and death signals are declared now and emitted by later chunks.
- Keep every existing public var and func working. Every new number goes in tuning.gd under an "Anim state" comment.
- Make sure the smoke test passes and that get_anim_state() returns every key listed above (check this once by hand, do not leave debug prints behind).

## c22_gun_anim_state: Gun anim state, inspect key and viewmodel hooks

Ethan priority: P1 animations
Main file: `godot/scripts/weapons/gun.gd`

Animation support, step 2 of 3. Edit godot/scripts/weapons/gun.gd and godot/scripts/input_setup.gd (you own both). Duet's D24 builds the real first-person arms and carbine animation; you only make the gun script easy to drive and observe.
PLAYER ANIM CONTRACT (decided Dec 13, see docs/kb/05-decisions.md). Duet's animation system and the bots read exactly these names, so do not rename them.
func get_anim_state() -> Dictionary with keys: speed (float, horizontal m/s), vel_local (Vector3, velocity in body yaw space, forward is -Z), wish_local (Vector2, x right, y back, from input), on_floor (bool), crouched (bool), sprinting (bool), sliding (bool), wallrun_side (int, -1 wall on left, 1 wall on right, 0 none), mantling (bool), mantle_t (float 0 to 1), vaulting (bool), air_time (float seconds), look_pitch (float radians, positive looks up), turn_rate (float radians per second of yaw), aiming (bool), aim_amount (float 0 to 1), firing (bool), reloading (bool), inspecting (bool), health_ratio (float 0 to 1), dead (bool), team (String "red", "blue" or "").
Signals (the owner node is also in group "game_events"): jumped(runner), landed(runner, impact_speed), slide_started(runner), slide_ended(runner), wall_run_started(runner, side), wall_run_ended(runner, meters), mantle_started(runner), mantled(runner), vault_started(runner), died(runner, killer), respawned(runner). The gun adds weapon_fired(shooter), reload_started(shooter), reload_finished(shooter), inspect_started(shooter).
- gun.gd: add add_to_group("game_events") and the signals weapon_fired(shooter), reload_started(shooter), reload_finished(shooter), inspect_started(shooter). Emit them at the right moments (shooter is the player node, found through group "player").
- Add public vars aim_amount (0 to 1, smoothed toward 1 while the aim action is held and not reloading, with ADS_TIME in tuning.gd, about 0.16 s) and inspecting (bool).
- Register a new input action inspect on KEY_T in input_setup.gd. Pressing it while idle (not firing, not reloading, not aiming) sets inspecting true for INSPECT_TIME (about 2.4 s), emits inspect_started, and plays a simple procedural turn of the viewmodel (roll about 40 degrees and lift). Firing or reloading cancels it.
- Viewmodel hooks: keep the node named viewmodel, add a child Node3D named "WeaponSocket" at the grip position and make the carbine mesh pieces children of a Node3D named "ProceduralCarbine". Add func set_procedural_visible(on: bool) that hides or shows ProceduralCarbine and the muzzle flash pieces (so Duet's arms and weapon model can replace them without breaking recoil), plus func get_muzzle_marker() -> Node3D returning a Marker3D at the barrel tip.
- Do not change the shooting or recoil behaviour. Keep ammo, reloading and the "gun" group.

## c23_body_layers_attach: Player body attach point and camera layers

Ethan priority: P1 animations
Main file: `godot/scripts/player/player.gd`

Animation support, step 3 of 3. Edit godot/scripts/player/player.gd. Duet's D21 and D23 build a code-made soldier body and a Mirror's Edge style first-person body; this chunk gives them a place to live and keeps the camera from seeing the wrong meshes.
- Add a Node3D child "BodyRoot" at the player origin that rotates with the player yaw (it is just a child of the player), and a Node3D child "HeadSocket" under head. Add func attach_body(node: Node3D, first_person: bool) -> void that adds the node under BodyRoot, remembers it, and sets the visual layers: bit 1 (layer 1) default world, bit 19 (layer 19) is "first person body": visible only to the player camera, bit 20 (layer 20) is "third person body": visible to every camera except the player camera (so mirrors, bots and the debug viewer see it, but the player never sees their own head from inside). Set the player Camera3D cull_mask to everything except layer 20. When first_person is true set the node and all its MeshInstance3D children to layer 19 only, else layer 20 only (keep it simple, no extra shadow copies).
- Add func detach_body() and func get_body() -> Node3D. If nothing is attached, behave exactly as before.
- Add func set_third_person_debug(on: bool) that moves the camera back 3 m and raises it 0.4 m and includes layer 20 in the cull mask (for Duet's anim viewer, default off, no key binding).
- Put the layer bit numbers and the offsets in tuning.gd under "Player body".
- Do not touch the gun. Keep smoke passing.

## c24_wallrun_feel: Wall run feel, Mirror's Edge style

Ethan priority: P2 movement
Main file: `godot/scripts/player/abilities/wallrun.gd`

Wall run feel pass. Edit godot/scripts/player/abilities/wallrun.gd (and player.gd only if needed). Goal: Mirror's Edge feel, wall run is the star of the movement loop. Every number in tuning.gd under a "Wallrun feel" comment.
- Entry: allow latching when airborne and moving at or above WALL_RUN_MIN_SPEED within WALL_RUN_DETECT of a wall in group "wallrun", at any angle up to about 70 degrees between velocity and the wall plane. Latching keeps the incoming horizontal speed and projects it along the wall with a small entry bonus (WALLRUN_ENTRY_BOOST about 0.6 m/s).
- During the run: vertical speed eases to a gentle hold (not a sudden stop), forward speed is maintained with a small decay, the camera rolls toward the wall smoothly (WALL_RUN_CAMERA_ROLL_DEG, ease in about 0.12 s and out about 0.2 s), and the FOV widens by 3 degrees. The run ends at WALL_RUN_HOLD then dips until WALL_RUN_MAX.
- Exit: jump kicks out and forward using WALL_KICK_FORWARD, WALL_KICK_OUT and WALL_KICK_UP, and the look direction biases the kick (up to 25 percent blend toward where the player looks). Letting go without jumping drops cleanly. WALL_RELATCH prevents re-latching the same wall for that time but allows a different wall straight away, so wall to wall chains work along a corridor.
- Emit through the player: wall_run_started(runner, side), wall_run_ended(runner, meters) as set up by chunk c21, keeping the signal names exactly.
- Do not change the slide or mantle files.

## c25_vault_mantle: Fast vault and mantle polish

Ethan priority: P2 movement
Main file: `godot/scripts/player/abilities/vault.gd`

Vault and mantle. Create godot/scripts/player/abilities/vault.gd (extends Node, same physics(p, delta) -> bool contract as the other abilities) and add its path to ABILITY_PATHS in player.gd BEFORE mantle.gd. Edit mantle.gd only for the polish listed below. Every number in tuning.gd under a "Vault" comment.
- Vault: while moving forward at 5 m/s or faster and the jump button is pressed (or held) in front of an obstacle between VAULT_MIN_HEIGHT (about 0.5 m) and VAULT_MAX_HEIGHT (about 1.15 m) with clear space on top and beyond, carry the player over in about VAULT_TIME (0.3 s) along a low arc, keep VAULT_SPEED_KEEP (about 0.8) of the entry speed, and set a vaulting flag read by get_anim_state() (key vaulting). Emit vault_started(runner) and give a small camera dip at the top.
- Use a shape or ray check from knee height and from above to find the obstacle top, like mantle.gd does. Obstacles in group "wallrun" can also be vaulted if they are low enough. Never vault when the head would hit a ceiling.
- Mantle polish: when the player mantles while holding forward at speed, keep MANTLE_EXIT_SPEED_KEEP (about 0.5) of the entry speed on exit instead of stopping, and ease the camera up with a slight forward tilt. Also expose mantle_t (0 to 1 progress) as a var for the anim state.
- Keep the existing mantle behaviour for standing starts.

## c26_movement_course: Parkour movement course in the hub

Ethan priority: P2 movement
Main file: `godot/scripts/hub/parkour_course.gd`

Parkour practice course. Create godot/scripts/hub/parkour_course.gd: extends Node3D, appended to PARTS in main.gd after hub_dressing.gd, builds everything in code. It must also work when the hub changes: find the parkour area by looking for a Marker3D in group "target_spawn" free area, or place it at x 0, z 60 behind the range if nothing exists (check the hub layout in hub_builder.gd first and pick an empty rectangle of about 40 by 14 meters).
- Course layout, in order: a 6 m start pad with a Marker3D "course_start"; a pair of tall parallel wall run corridors (8 m long, walls in group "wallrun") so a sprint into a wall run is natural; three vault boxes of 0.9 m height spaced 5 m apart; a mantle ledge of 1.8 m height followed by a 2.6 m ledge; a slide tunnel (a low ceiling at 1.1 m, 7 m long) with a slope; a final gap jump of 4 m onto a landing pad with the finish zone.
- Checkpoints: trigger Area3D volumes with the script godot/scripts/world/trigger_volume.gd if it exists (check ResourceLoader.exists), otherwise your own Area3D with body_entered. Add the checkpoint tracker godot/scripts/systems/checkpoint_tracker.gd as a child if it exists and register the checkpoints with it using has_method checks, else count them yourself. Emit run_started and run_finished(time_ms) as game_events (add the node to group "game_events") when the player crosses start and finish, and show the last time and best time (ConfigFile user://course.cfg) as a big floating Label3D over the finish.
- Materials: PSX graybox concrete with emissive edge strips on every wall run surface (blue on the east side, red on the west side, white in the middle), neon arrows on the floor. Put dimensions and heights in tuning.gd under "Course".

## c27_duet_anim_wiring_a: Wire Duet's animation parts (pass A)

Ethan priority: P1 animations
Main file: `godot/scripts/main.gd`

#REVIEW
Wire Duet's animation work into the game. Claude Duet writes the animation system on branch godot-duet under godot/scripts/game/ (files like player_body, soldier_model, anim_controller, first_person_body, viewmodel_arms, third_person, anim_tuning, anim_debug_viewer; the exact names are Duet's choice). The review pass at the top of this chunk cherry-picks whatever passed the gate.
- After the review pass, list godot/scripts/game/ on this branch. For every script that exists and whose name contains anim, soldier, body, viewmodel, arms or third_person, read its header comments for how it plugs in (Duet states this in the commit body and at the top of the file).
- Wire only what exists: append the parts to PARTS in main.gd in a sensible order (soldier and controller after player.gd, arms after gun.gd), call player.attach_body(node, true) for the first-person body (see c23), and use gun.set_procedural_visible(false) once Duet's viewmodel arms are present and working. Keep a fallback: if the new parts fail to load, the old procedural carbine still shows.
- If none of the animation files exist yet, do not invent any. Print nothing, change nothing and finish (a later chunk repeats this pass).
- Run the gate. Keep the F5 debug menu working.

## c28_range_time_attack: Range challenge scored on fastest time

Ethan priority: P3 range
Main file: `godot/scripts/game/range_challenge.gd`

Range challenge, fastest time scoring (Ethan's rule: the range is scored on fastest time, not points). Edit godot/scripts/game/range_challenge.gd and godot/scripts/ui/wrist_tablet.gd (both yours from c19).
- Mode "time_attack" becomes the default: a fixed sequence of 12 pop-up targets across the range lanes (use the "target_spawn" markers in a fixed order, a new one pops when the previous one dies, or two at a time for the last four). The clock counts up from the first shot-ready moment after the 3, 2, 1 countdown and stops at the last kill.
- Penalties: +1.0 s for every target that is allowed to retract (each stays up 3 s), +0.4 s for every 10 shots fired over 24. Final time = raw time + penalties. Medal par times (gold, silver, bronze) in tuning.gd under "Range challenge".
- If the file godot/scripts/systems/range_scoring.gd exists (M5 helper, check ResourceLoader.exists) use it for the maths and medals through has_method checks; otherwise keep your own.
- Save the best time and the medal in user://range_challenge.cfg. Emit run_started and run_finished(time_ms) (the node is in group "game_events"). The tablet shows live time, penalties, and a results line: final time, best, medal, and a delta against the best.
- Keep the old points mode behind a var mode = "points" for later, off by default.

## c29_carbine_m4_pass2: Carbine feel pass 2 (CoD M4 target)

Ethan priority: P4 carbine
Main file: `godot/scripts/weapons/gun.gd`

Carbine feel pass 2, target is the Call of Duty M4: snappy, controllable, a little kick. Edit godot/scripts/weapons/gun.gd and tuning.gd ("Carbine M4" comment). If godot/scripts/data/weapon_stats.gd, recoil_pattern.gd or weapon_profiles.gd exist (M5 files), read the carbine values from them through has_method and "x" in obj checks, else use tuning.gd.
- Numbers: 800 rpm, 30 round mag, tactical reload 2.0 s and empty reload 2.5 s with a bolt release, ADS time 0.16 s, ADS FOV multiplier 0.8, hip spread that blooms by 0.35 degrees per shot and recovers in 0.25 s, damage 25 body and 2.0 headshot multiplier.
- Feel: per shot camera FOV punch of 0.6 degrees that returns in 0.08 s, a small positional kick on the viewmodel, a dry fire click and a LOW AMMO sound hook (emit a signal ammo_low once at 8 rounds), sprint pose (viewmodel lowers and tilts when horizontal speed is above sprint speed and not aiming), and landing weight (viewmodel dips briefly on a landing signal).
- First shot accuracy: the first shot after 0.3 s idle has no spread.
- Hit confirm: expose signal shot_hit(shooter, target, headshot) on the gun (add to game_events as the architecture table says) so audio and HUD can react.
- Keep all public names working.

## c30_player_health_combat: Player health, damage and death

Ethan priority: P5 team deathmatch
Main file: `godot/scripts/player/player.gd`

Player health and death so team deathmatch can hurt the player. Edit godot/scripts/player/player.gd (and create nothing else unless you need a tiny helper).
- If godot/scripts/combat/health_component.gd exists (M5 file) add one as a child through load()/new() and use it, checking the API first with Get-Content; otherwise keep health as vars: health, max_health (100), armor. Add the player to group "damageable". func take_damage(amount: float, hit_pos: Vector3 = Vector3.ZERO, headshot: bool = false, attacker: Node = null) -> float returns the damage applied.
- Regeneration (design: regenerating health): 5 s after the last hit, regain 25 health per second. Fall damage only above 22 m/s impact speed (scaled).
- Death: when health reaches 0, set dead true, emit died(runner, killer), drop control (ignore input, slide to a stop), tilt the camera to the floor over 0.6 s, then after RESPAWN_DELAY (3 s) respawn: use a node in group "spawn_system" with a method respawn_point(team) or similar if it has one (check has_method), else a "player_spawn" marker. Reset health, emit respawned(runner), restore the camera.
- Add a signal damage_taken(amount, from_position) (from_position is attacker position or Vector3.ZERO) that a damage direction HUD can use. Put numbers in tuning.gd under "Player health".
- get_anim_state() health_ratio and dead keys must now reflect real values.

## c31_bot_waypoints: Bot waypoint graph for the hub

Ethan priority: P5 team deathmatch
Main file: `godot/scripts/bots/waypoint_graph.gd`

Bot navigation without a navmesh. Create godot/scripts/bots/waypoint_graph.gd and godot/scripts/bots/waypoint_builder.gd (new folder godot/scripts/bots/, owned by Claude Code; Duet's ai/ folder is not touched). Check godot/scripts/ai/bot_nav.gd on origin/godot-duet with git show if you want to stay compatible, but do not import it.
- waypoint_builder.gd: extends Node3D, appended to PARTS in main.gd after the hub parts. In _ready (after one physics frame) sample a grid of 2.5 m spacing over the hub bounds, cast a ray down to find floors with a 1.8 m free capsule above, keep the points, and add each as a Marker3D in group "bot_waypoint" (named WP_n, store the point in meta "kind" = "floor"). Also add "ledge" waypoints on top of mantle height boxes if the floor ray finds a higher surface.
- waypoint_graph.gd: extends Node, group "waypoint_graph", builds neighbour links between waypoints within 4 m when a ray at chest height is clear and the height difference is at most 0.45 m (walk link), or up to MANTLE_HIGH with link type "mantle", or a flat gap up to 5 m with link type "jump" if the landing is clear. Public API: func find_path(from: Vector3, to: Vector3) -> PackedVector3Array (A star), func nearest(point: Vector3) -> int, func random_point() -> Vector3, func get_link_type(a: int, b: int) -> String, and signal graph_ready. Store at most 1500 waypoints; build over several frames so smoke stays fast. In headless mode build a smaller graph (spacing 5 m).
- A debug draw toggle is optional: a var show_debug that draws lines with ImmediateMesh. Numbers in tuning.gd under "Bot nav".

## c32_bot_agent: Bot agent body, health and anim state

Ethan priority: P5 team deathmatch
Main file: `godot/scripts/bots/bot_agent.gd`

Bot body for team deathmatch. Create godot/scripts/bots/bot_agent.gd: extends CharacterBody3D, groups "bot", "damageable" and "game_events". Builds a capsule collider (Tuning.RADIUS, Tuning.STAND_HEIGHT) and a placeholder body in code (box torso, head, team coloured emissive visor and shoulder strips: red #ff2a3a for team red, blue #2a7bff for team blue).
PLAYER ANIM CONTRACT (decided Dec 13, see docs/kb/05-decisions.md). Duet's animation system and the bots read exactly these names, so do not rename them.
func get_anim_state() -> Dictionary with keys: speed (float, horizontal m/s), vel_local (Vector3, velocity in body yaw space, forward is -Z), wish_local (Vector2, x right, y back, from input), on_floor (bool), crouched (bool), sprinting (bool), sliding (bool), wallrun_side (int, -1 wall on left, 1 wall on right, 0 none), mantling (bool), mantle_t (float 0 to 1), vaulting (bool), air_time (float seconds), look_pitch (float radians, positive looks up), turn_rate (float radians per second of yaw), aiming (bool), aim_amount (float 0 to 1), firing (bool), reloading (bool), inspecting (bool), health_ratio (float 0 to 1), dead (bool), team (String "red", "blue" or "").
Signals (the owner node is also in group "game_events"): jumped(runner), landed(runner, impact_speed), slide_started(runner), slide_ended(runner), wall_run_started(runner, side), wall_run_ended(runner, meters), mantle_started(runner), mantled(runner), vault_started(runner), died(runner, killer), respawned(runner). The gun adds weapon_fired(shooter), reload_started(shooter), reload_finished(shooter), inspect_started(shooter).
- Fields: team (String "red" or "blue"), health 100, dead. Same func get_anim_state() -> Dictionary as the player, same keys (bots do not aim down sights, aiming and firing come from the brain). take_damage(amount, hit_pos, headshot, attacker) with the headshot multiplier from the gun (2.0), signals damaged and died(runner, killer), emits game_events kill through the node in group "game_events" that already handles kills if one exists (call it with has_method), and respawn(at: Vector3) that restores health.
- Add func hit(damage: float, point: Vector3) so the player's gun (which calls hit on bodies in group "target" or checks "damageable") can hurt it; also add the bot to group "target" only when the player gun requires that (read gun.gd _fire to see how it finds hits and follow its contract).
- Third person model hook: look for a node in group "soldier_factory" (Duet D26) with method build_soldier(team: String) -> Node3D. If it exists add the result under the agent, hide the placeholder, and each physics frame call set_anim_state(get_anim_state()) on it when it has that method. If it does not exist keep the placeholder.
- Movement: func set_intent(move_dir: Vector3, wants_jump: bool, wants_slide: bool, look_dir: Vector3) that the brain calls each frame; the agent applies Quake style movement with Tuning constants (same accel, friction, gravity, jump). Parkour moves come in a later chunk, so only walk, sprint, jump and crouch here.
- Must run headless without errors.

## c33_duet_anim_wiring_b: Wire Duet's animation parts (pass B)

Ethan priority: P1 animations
Main file: `godot/scripts/main.gd`

#REVIEW
Second animation wiring pass. Repeat the job of chunk c27: after the review pass, list godot/scripts/game/ and wire every Duet animation script that now exists on this branch and is not in PARTS yet (soldier model, anim controller, first person body, viewmodel arms, third person factory for bots, anim debug viewer, hit reactions, weapon models, anim events). Read each file header for how it plugs in.
- Make the first person body visible to the player only (c23 layers), the third person soldier visible to bots and the debug viewer, and the viewmodel arms replace the procedural carbine mesh through gun.set_procedural_visible(false).
- If Duet's soldier_factory group node exists, bot_agent.gd (c32) will pick it up automatically; confirm by spawning one bot headless and checking no errors.
- Bind the anim debug viewer key if Duet documents one (it must not use a key in the taken list: WASD Space Ctrl C Alt R Tab T F1 F2 F3 F4 F5 F6 F7 F8 F9 F10 F11 Escape). If it has no key, bind F12 to toggle it from main.gd via a method call.
- Run the gate and the smoke test. If a Duet file fails to load or breaks smoke, remove only that file from PARTS and say so in the commit message.

## c34_bot_brain: Bot brain for team deathmatch

Ethan priority: P5 team deathmatch
Main file: `godot/scripts/bots/bot_brain.gd`

Bot brain. Create godot/scripts/bots/bot_brain.gd: extends Node, a child of bot_agent (c32) created by bot_agent through preload. Uses the waypoint graph (c31, group "waypoint_graph") for pathing and falls back to straight line steering with a down-and-forward ray obstacle check when it is missing.
- State machine: SEEK (path to a point near the objective or to the last known enemy position), ENGAGE (enemy visible: strafe, stop at 8 to 25 m, shoot), COVER (health under 35 percent: path to the best cover point away from enemies), RELOAD (hide briefly), RESPAWN_WAIT. Each bot has a difficulty (0 to 1, from tuning.gd under "Bot skill") that sets reaction time (0.6 s down to 0.2 s), aim error (4 degrees down to 0.8), burst length and strafe frequency.
- Vision: enemies are bots or the player of the other team (read team from node property team, or meta "team", or groups team_red and team_blue). Field of view 110 degrees, ray test for line of sight at the head, view range 60 m. Remember the last seen position for 4 s.
- Shooting: hitscan with the aim error as a random cone, damage Tuning.GUN_DAMAGE times a bot factor (0.6 to 1.0 by difficulty), fire rate from Tuning.GUN_RPM times 0.8, tracer and muzzle flash via godot/scripts/fx/muzzle_flash_fx.gd if it exists (M5 helper, check ResourceLoader.exists). Call take_damage on the hit node if it has it (the player included, with attacker set to the bot).
- If godot/scripts/systems/bot_aim_model.gd or cover_scoring.gd exist (M5 helpers) use them through has_method checks.
- Drive the agent only through set_intent(...). No parkour here, that is c35.

## c35_bot_parkour: Bots that parkour

Ethan priority: P5 team deathmatch
Main file: `godot/scripts/bots/bot_parkour.gd`

Bot parkour moves (Ethan wants bots that parkour). Create godot/scripts/bots/bot_parkour.gd: extends Node, a helper owned by bot_agent that the brain calls while walking a path. Edit bot_agent.gd only to instantiate it and add the movement states.
- Use the waypoint graph link types from c31: "jump" links make the bot sprint at the edge and jump with the same Tuning.JUMP_SPEED, "mantle" links trigger a mantle (reuse the player mantle numbers: rise over MANTLE_DURATION and keep half the speed), walls in group "wallrun" along a path let the bot wall run: latch when moving at WALL_RUN_MIN_SPEED or faster within WALL_RUN_DETECT of such a wall, hold along the wall for up to WALL_RUN_HOLD, then kick off toward the next waypoint with the WALL_KICK numbers. Low obstacles on a link are vaulted. Slide when a link goes under a low ceiling or when entering cover at speed above SLIDE_MIN_ENTER.
- If godot/scripts/systems/bot_parkour_planner.gd exists (M5 helper) use its feasibility maths through has_method; otherwise compute: a jump is allowed when gap_length is below horizontal_speed * 2.0 * JUMP_SPEED / GRAVITY.
- The bots must emit the same anim state keys as the player (wallrun_side, sliding, mantling, vaulting, air_time) and the same game_events signals (jumped, landed, slide_started, wall_run_started, mantle_started, vault_started) so Duet's animation controller and the footstep and movement sounds react to them.
- Keep it deterministic enough to test: bots take at most 3 failed jump attempts then repath. Numbers in tuning.gd under "Bot parkour".

## c36_bot_manager_tdm: Bot manager: team deathmatch bots

Ethan priority: P5 team deathmatch
Main file: `godot/scripts/bots/bot_manager.gd`

Create godot/scripts/bots/bot_manager.gd: extends Node, group "bot_manager", appended to PARTS in main.gd. Spawns and respawns the bots of a match.
- func start_match(per_team: int = 5, player_team: String = "blue", difficulty: float = 0.5) -> void spawns per_team minus one bots on the player's team and per_team on the other team (so 5 versus 5 with the player), at the spawn points: use a node in group "spawn_system" with a method for team spawn points if one exists (Duet), otherwise Marker3D nodes in groups "spawn_red" and "spawn_blue", otherwise the "player_spawn" markers with a spread. Red spawns on the west side (negative X) and blue on the east (positive X).
- Assign teams through a node in group "team_manager" (Duet) using has_method checks (try assign, add_member or set_team), and always also set the bot's team property and meta. Names come from godot/scripts/systems/bot_callsigns.gd if it exists (M5 helper, pick(team, seed) -> String), else Bot 1.
- Respawn dead bots after 3 s at a spawn point away from living enemies. func stop_match() frees all bots. Listen to game_events kill signals to keep a kill and death table (dictionary callsign to kills and deaths), with func get_scores() -> Dictionary and signal scores_changed.
- Does not start by itself: waits for start_match from the tablet or the debug menu. Add a debug hook: if the user arg --bots=N is passed (OS.get_cmdline_user_args), call start_match(N) after the hub is ready. Headless smoke must still pass with no bots.
- Numbers in tuning.gd under "Bot match".

## c37_tdm_match_flow: Team deathmatch match flow

Ethan priority: P5 team deathmatch
Main file: `godot/scripts/ui/wrist_tablet.gd`

Team deathmatch flow, start to finish. Edit godot/scripts/ui/wrist_tablet.gd (and main.gd PARTS).
- Add a "PLAY: Team Deathmatch vs bots" action on the tablet main page and a difficulty selector (easy, normal, hard mapped to 0.2, 0.5, 0.8). It calls start_match on the node in group "bot_manager" (c36).
- Match rules: first to 30 kills or 10 minutes (use godot/scripts/match/match_state.gd and godot/scripts/game/match_timer.gd if they exist with has_method checks, plus a node in group "mode_tdm" from Duet if present; otherwise count kills yourself from game_events kill signals). 3 second respawns.
- Flow: countdown 3, 2, 1 with the HUD, match runs, a score banner at the top (godot/scripts/match/team_score_banner.gd from Duet if present, else a simple red and blue score label), end of match: freeze bots, show a results panel on the tablet or a full screen overlay (winner, your kills and deaths, best bot, time), then a "Back to hub" button that calls stop_match and respawns the player in the hub.
- The match results data model godot/scripts/match/match_results.gd (M5) can store the result if present. Show the scoreboard on hold of Tab as already planned when a match runs (keep the tablet behaviour on a tap if tablet and scoreboard share Tab: scoreboard while a match is running and the tablet is closed, tablet on a tap).
- Add the --tdm launch argument (user arg) to jump straight into a match for testing.

## c38_sound_integration: Sound integration pass (guns and movement first)

Ethan priority: P7 sound
Main file: `godot/scripts/audio/sfx.gd`

Sound pass 2, guns and movement first (Ethan's sound priority). Edit godot/scripts/audio/sfx.gd (yours from c18) and main.gd PARTS.
- If godot/scripts/audio/sfx_recipes.gd (M5 PCM synth library), godot/scripts/audio/movement_sfx.gd (M5, listens to game_events), godot/scripts/audio/hit_feedback_sfx.gd (M5) and godot/scripts/audio/ui_sounds.gd (M1) exist on this branch, add the node parts to PARTS (movement_sfx and hit_feedback_sfx after player.gd) and let sfx.gd keep the gun, reload and rain sounds. Read each file header for how it plugs in.
- Gun sound: improve the carbine shot using sfx_recipes if present: a sharper crack, a low thump and a short tail; room reverb through an AudioEffectReverb on the "SFX" bus (room size 0.35, wet 0.18), reduce the tail when outdoors if a "reverb_zone" trigger exists (M5 reverb_zones.gd). Enemy bot shots use a quieter AudioStreamPlayer3D with distance falloff (unit size 14, max distance 80).
- Mix: set sensible bus volumes (Master 0 dB, SFX -4, Ambient -12, UI -8) through audio_buses.gd if it exposes setters, else AudioServer directly with null checks.
- Never duplicate a sound that movement_sfx or the footstep script already plays: before adding a footstep or landing sound in sfx.gd, check for nodes in group "footsteps" or "movement_sfx" and skip.
- Headless safe: AudioServer works headless but guard every player with null checks.

## c39_skyline_backdrop: Dusk sky and city skyline backdrop

> **CANCELLED Dec 14 2026 (Ethan: drop the neon).** The neon skyline is removed from the game (jobs G803 and M5818). Do not build or restore skyline_backdrop.gd.


Ethan priority: P6 look
Main file: `godot/scripts/hub/skyline_backdrop.gd`

Look pass: rainy neon dusk needs something beyond the walls. Create godot/scripts/hub/skyline_backdrop.gd: extends Node3D, appended to PARTS in main.gd after lighting_pass.gd. Build in code, no assets.
- Sky: a ProceduralSkyMaterial (or a simple gradient Sky) with a purple to orange dusk gradient low on the horizon and heavy cloud tint; apply it to the WorldEnvironment if one exists (do not replace the fog and glow that lighting_pass.gd sets).
- Skyline: a ring of 40 to 60 tall dark boxes (PSX chunky) 120 to 260 m from the hub centre, heights 30 to 160 m, each with a grid of small emissive window quads (use one MultiMeshInstance3D per ring to stay cheap), a few red aircraft warning lights that blink, and magenta and cyan neon billboard quads facing the hub. Keep emissive colors tasteful: mostly warm windows, accents in cyan and magenta, and red toward the west and blue toward the east.
- Distant haze: add a few large translucent fog quads between the hub and the skyline.
- Performance budget: under 600 triangles for windows total via MultiMesh, no real lights.
- All numbers in tuning.gd under "Skyline".

## c40_build_info_wiring: Version tag, whats new and what to test wiring

Ethan priority: P8 build info
Main file: `godot/scripts/main.gd`

Build info wiring. The auto builder will write godot/build_info.json into every exported build (keys: version, sha, built_at, changes (array of strings), tests (array of strings)). It is generated by godot/tools/gen_build_info.ps1 (a Strata job). If godot/tools/gen_build_info.ps1 does not exist yet, write a short version yourself with the same output.
- Edit godot/export_presets.cfg (if it exists, else tell in the commit message) so that *.json under res:// is included in exports (include_filter="build_info.json"), and set application/config/version in project.godot if it is still missing.
- Wire the M1 parts that exist on this branch into PARTS: godot/scripts/ui/version_tag.gd (corner tag), godot/scripts/ui/whats_new_popup.gd (shown once per build on launch, F2 reopens), godot/scripts/ui/test_checklist.gd (F1 toggles the what to test list), godot/scripts/ui/controls_overlay.gd (F6). Read each file's header for how it plugs in. Keep keys exactly: F1 what to test, F2 whats new, F3 perf overlay, F4 frame graph, F5 debug menu, F6 controls, F7 PSX toggle, F8 movement trail, F9 feedback, F10 record, F11 replay.
- Wire the s06 perf overlay (scripts/debug/perf_overlay.gd) if it exists.
- If a part is missing, skip it. Add a tiny default godot/build_info.json for dev runs only if it is git-ignored (add it to .gitignore).

## c41_feedback_perf_playtest_wiring: Wire F9 feedback, frame stats, playtest bot and gate stages

Ethan priority: P9 P10 P11
Main file: `godot/tools/gate.ps1`

Wire the tester tools and extend the gate (you own gate.ps1, main.gd and smoke.gd).
- PARTS: add godot/scripts/debug/feedback_capture.gd (F9), godot/scripts/debug/frame_stats.gd, godot/scripts/debug/recording_hotkeys.gd (F10 record, F11 replay), godot/scripts/debug/movement_trail.gd (F8), godot/scripts/ui/feedback_toast.gd and frame_graph.gd, whichever exist (M5, M1 and Strata files; read each header). Do not wire godot/scripts/debug/playtest_runner.gd in PARTS.
- Playtest stage in gate.ps1: after the smoke test, run the game headless with user args --playtest and --route=res://tests/routes/hub_route.json for up to 40 seconds of game time. The route file is a small JSON list of timed input steps (create godot/tests/routes/hub_route.json yourself: spawn, sprint forward, jump, slide, a wall run toward the wall run corridor if present, a few shots, ending with the line to print). The runner is godot/scripts/debug/playtest_runner.gd (M5): it prints PLAYTEST OK or PLAYTEST FAIL and quits. Add the stage so that a missing runner counts as SKIP, not a failure, and a PLAYTEST FAIL or a SCRIPT ERROR fails the gate.
- Frame budget stage: if godot/scripts/systems/perf_budget.gd and frame_stats exist, run the playtest with --perf-report and fail the gate when the average physics plus process time exceeds the budget in perf_budget.gd. Warn only when headless numbers look wrong.
- Screenshot compare stage: skeleton only. Add a function Test-ScreenshotCompare that runs tests/capture.gd when a -Screens switch is passed and compares to the folder godot/tests/golden if it exists; off by default so the gate stays fast.
- Keep gate.ps1 runtime under about 3 minutes.

## c42_duet_anim_wiring_c: Wire Duet's animation parts (pass C) and final check

Ethan priority: P1 animations
Main file: `godot/scripts/main.gd`

#REVIEW
Third animation wiring pass. After the review pass, wire any Duet animation parts still missing from PARTS (same rules as c27 and c33). Then verify the whole chain headless: start the game with --bots=2, wait 300 frames, assert that player.get_anim_state() returns all contract keys, a bot has a third person soldier child if the factory exists, and no SCRIPT ERROR was printed. Fix the smallest thing that breaks. Add one line per animation part to docs/duet-log.md only if that file exists and Duet has not already listed it (never edit the KB folder).

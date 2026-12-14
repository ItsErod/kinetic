> **Dec 14 2026:** the code-built low-poly soldier and weapons and the under 350 triangles budgets in this file (D21, D31 and the weapon builder) are superseded. The player is the realistic Blender model (briefs/player-model.md) with the 4K budgets in modeling-reference.md (soldier 30k to 40k, FP arms plus weapon 60k).

# Claude Duet briefs D21 to D36

Inbox: before every job and about every 5 minutes during long jobs, run `git fetch origin` and read `git show origin/kb:docs/kb/inbox/duet.md`. Act on new messages and ack them in docs/kb/inbox/duet-ack.md on godot-duet (protocol: docs/kb/inbox/README.md).

Run order: D13 (finish), D21 to D28, D14 to D20, D29 to D36. New files go under godot/scripts/game/, tuning in godot/scripts/game/anim_tuning.gd, tests in godot/tests/duet/. Contracts to follow are in ../05-decisions.md (2026-12-13, anim state, soldier_factory, body layers).

# Ethan's jobs, D21 to D28 (priority P1, nobody else is assigned these)

## D21: Code-built low-poly soldier on a humanoid Skeleton3D with team strips

Ethan priority: P1 animations

A code-built low-poly soldier on a humanoid Skeleton3D, with red (#ff2a3a) and blue (#2a7bff) team emissive strips on visor, shoulders and chest. No model files.

## D22: AnimationTree state machine with procedural clips and a loader for optional git-ignored clips

Ethan priority: P1 animations

An AnimationTree state machine with procedural clips (idle, walk, run, strafe, crouch, slide, jump, fall, land, wall run, mantle, vault) plus a loader for optional git-ignored clips under godot/assets/thirdparty so real clips can replace procedural ones later (check ResourceLoader.exists, never require them).

## D23: Mirror's Edge style first-person body

Ethan priority: P1 animations

A Mirror's Edge style first-person body: the player sees their own legs and arms during sprint, slide, jump, wall run and mantle, attached through player.attach_body(node, true) from Claude chunk c23 (visual layer 19).

## D24: Viewmodel arms and carbine animations

Ethan priority: P1 animations

Viewmodel arms and carbine animations: idle sway, sprint pose, aim, fire kick, reload (tactical and empty), inspect (T key, signal inspect_started), draw. Attach at gun.WeaponSocket and use gun.set_procedural_visible(false) from chunk c22 to replace the procedural carbine. Read gun.aim_amount.

## D25: Parkour animations (slide, wall run, mantle, vault, land, jump)

Ethan priority: P1 animations

Parkour animations: slide, wall run (left and right), mantle, vault, jump, fall, land with impact scaling, driven by the anim state keys sliding, wallrun_side, mantling, mantle_t, vaulting, air_time.

## D26: Third person for bots and remote players

Ethan priority: P1 animations

Third person for bots and remote players: a node in group soldier_factory with func build_soldier(team: String) -> Node3D whose result has func set_anim_state(state: Dictionary) taking the same dictionary as player get_anim_state(). The soldier is on visual layer 20 (see decisions).

## D27: Anim debug viewer

Ethan priority: P1 animations

Anim debug viewer: a toggleable third person camera and panel to cycle states, speed, team and weapon on a test soldier, plus a skeleton overlay. Pick a key from the free list in 02-architecture.md (F12 is free).

## D28: Headless anim test and KB updates

Ethan priority: P1 animations

Headless anim test and KB updates: tests/duet/test_anim_*.gd that build the soldier and controller, feed every state and assert no errors, plus updates to godot/docs/duet-architecture.md and docs/kb/02-architecture.md (new groups, signals, optional anim state keys).

# Follow ups, D29 to D36

## D29: Hit reactions and death animations

Ethan priority: P1 animations
Main file: `godot/scripts/game/anim_reactions.gd`

New file under godot/scripts/game/ with tuning in anim_tuning.gd. Procedural additive hit reactions for the soldier skeleton from D21 and D22: a flinch on the hit bone (head, chest, left or right arm, legs) driven by the direction of the hit (damaged signal or game_events shot_hit with the point), strength scaled by damage, recovering over 0.25 s; a stagger on heavy hits; and death animations chosen by the direction and speed at death (fall back, fall forward, side collapse, slide to stop when sliding), ending in a rest pose, plus a fade out through the nanobot dissolve (D15) when it exists. API: func play_hit(bone_name: String, direction: Vector3, strength: float), func play_death(direction: Vector3, speed: float), func is_dead() -> bool, func revive(). Works for the player body (third person debug) and bots. Includes a headless test in tests/duet/.

## D30: Anim event bus (footsteps, reloads, shells)

Ethan priority: P1 animations
Main file: `godot/scripts/game/anim_events.gd`

New file under godot/scripts/game/. A node in group "game_events" that turns animation moments into signals the audio and fx workers can use: footstep(runner, foot, surface, strength) from the walk and run cycle phases (use the M5 helper godot/scripts/systems/footstep_phase.gd if it exists, else your own phase), reload_mag_out(shooter), reload_mag_in(shooter), reload_bolt(shooter), shell_eject(shooter, position, right_dir), weapon_raise(shooter), weapon_lower(shooter), body_land(runner, strength). The anim controller (D22) calls func emit_event(name: String, args: Array) from clip markers (a Dictionary of clip name to events at normalized times in anim_tuning.gd). Surface comes from a downward ray hit group or meta "surface" (default "concrete"). Document the signal list in godot/docs/duet-architecture.md and docs/kb/02-architecture.md (one table row). Headless test in tests/duet/.

## D31: Third person weapon models set

Ethan priority: P1 animations
Main file: `godot/scripts/game/weapon_models.gd`

New file under godot/scripts/game/. Code-built low-poly weapon models (chunky PSX shapes, dark gunmetal with a small team coloured emissive accent) for: carbine (assault rifle), SMG, pistol, shotgun, marksman rifle. API: func build_weapon(id: String, team: String = "") -> Node3D returns a node with child Marker3D nodes "Muzzle", "EjectPort", "GripRight", "GripLeft" (the hand targets used by the IK or arm poses in D21 and D25). Also func attach_to_hand(soldier: Node3D, weapon: Node3D) -> void attaching to the right hand bone attachment. Each model under 350 triangles. Use weapon ids from godot/scripts/data/weapon_profiles.gd when it exists (M5 file). The first person viewmodel (D24) can reuse build_weapon for the carbine. Headless test.

## D32: Nanobot assembly on the body and weapons

Ethan priority: P1 animations
Main file: `godot/scripts/game/body_assembly.gd`

New file under godot/scripts/game/. Use your D15 nanobot assembly effect on the soldier and weapon: func assemble(node: Node3D, seconds: float = 1.5) -> void (wireframe outline fills to solid), func disassemble(node: Node3D, seconds: float = 1.0), func swap_loadout(soldier: Node3D, new_weapon: Node3D) which disassembles the old weapon then assembles the new one, and a spawn in effect for bots at respawn (func spawn_in(soldier: Node3D)). Works on any Node3D with MeshInstance3D children by swapping materials temporarily and restoring them. Emits assembly_finished(node). Add tuning to anim_tuning.gd. Headless test.

## D33: Ledge hang and shimmy animations

Ethan priority: P2 movement
Main file: `godot/scripts/game/anim_ledge.gd`

New file under godot/scripts/game/. The ledge hang mechanic is a later job (unassigned idea in the board, Claude Code will own the mechanic), so this is the animation side only: procedural hang pose (both hands on the ledge, body swinging slightly), shimmy left and right with hand over hand motion, pull up transition into the mantle, drop down, and one handed shooting pose while hanging. Driven by extra optional keys in the anim state dictionary: ledge (bool), ledge_dir (float -1 to 1), ledge_pull (float 0 to 1). The anim controller (D22) must ignore the keys when missing. Add the new keys to docs/kb/02-architecture.md as optional keys. Headless test.

## D34: Animation level of detail for bot crowds

Ethan priority: P5 team deathmatch
Main file: `godot/scripts/game/anim_lod.gd`

New file under godot/scripts/game/. A ten bot match must stay inside the frame budget. Implement distance and visibility based animation LOD: within 15 m full rate with IK, 15 to 40 m half rate without IK, beyond 40 m a quarter rate and a simplified pose, and when not visible to the player camera (use VisibleOnScreenNotifier3D or a frustum test) update at 5 Hz. API: func register(soldier: Node3D), func unregister(soldier: Node3D), func set_budget_ms(ms: float) which lowers the LOD distances when the measured update cost is over budget. Group "anim_lod". Report the average per bot update cost through a method get_stats() -> Dictionary. Headless test with 12 fake soldiers.

## D35: Soldier damage flash, team rim light and death fade

Ethan priority: P6 look
Main file: `godot/scripts/game/soldier_team_fx.gd`

New file under godot/scripts/game/. Visual feedback on the soldier model from D21: a short white to team colour emissive flash on hit (0.12 s), a stronger team coloured rim light so friend and enemy read instantly at speed (red #ff2a3a, blue #2a7bff; rim as emissive fresnel on the strips and visor, plus a faint OmniLight3D with range 3 only for the nearest 6 soldiers), strips that dim to grey when dead, and a fade out at the end of the death animation. API: func set_team(team: String), func flash_hit(strength: float = 1.0), func set_dead(dead: bool). Uses the team colours from team_manager.gd when present. Headless test.

## D36: Killer follow camera on death

Ethan priority: P5 team deathmatch
Main file: `godot/scripts/game/spectator_cam.gd`

New file under godot/scripts/game/. When the player dies, a Camera3D follows the killer's third person body for 3 seconds (over the shoulder, slightly above, smooth follow with a spring), then hands back to the player camera at respawn. Listens for died(runner, killer) on game_events. API: func start(killer: Node3D), func stop(), signal finished. Shows the killer's callsign through a Label3D above them while active (callsign property or node name). It uses the third person soldier from D26 and must leave the player camera's current state restorable (store and restore Camera3D.current). Group "spectator_cam". Headless test.

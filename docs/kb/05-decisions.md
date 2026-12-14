# Decision log

Append new entries at the bottom: date, time with zone, who decided, the decision, and why. Never rewrite an entry;
a later entry can replace an earlier one by saying so.

## 2026-12-13

- **Bevy to Godot move** (Ethan). KINETIC moves from Rust + Bevy to Godot 4.8 stable (standard build, no .NET),
  GDScript, Forward+. Bevy is frozen and the Rust crates stay untouched, kept only as reference for tuning and design.
  The Godot project lives in `godot/`. Why: faster iteration toward a playable game.
- **Render mode: PSX with modern lighting** (Ethan). Chunky low-poly models and low-res nearest textures with
  volumetric fog, glow, wet reflections, rain and neon. Rainy neon dusk. Red west, blue east.
- **First playable scope** (Ethan). The hub, movement and parkour (sprint, slide, wall run, mantle), one carbine with
  range targets, and the wrist tablet screen.
- **Parts architecture** (KINETIC bot). `main.gd` instances part scripts from a PARTS list; parts build nodes in code,
  no .tscn edits except by the integrator, all tuning in `scripts/tuning.gd`. Why: lets many workers code in parallel
  without scene merge conflicts.
- **Third-party assets stay local** (Ethan). git-ignored under `godot/assets/thirdparty/`, packed only into builds,
  because several pack licences ban redistributing raw files and the repo is public.
- **Coding is done on Ethan's machines** (Ethan). The KINETIC bot writes briefs, launches work and reviews.
- **Strata paused** (Ethan, about 9:00 PM ET). Strata had not passed a chunk, so all chunks moved to Claude Code.
- **Claude Code takes all chunks** (Ethan). Claude Code on the PC does c01 to c20, fast-forwards godot-port, and runs
  the review and merge pass over godot-mac, godot-m5 and godot-duet. First playable pushed to godot-port at
  9:01 PM ET (1358e1d).
- **Auto-builder** (Ethan). Every godot-port commit is exported to a Windows EXE on Ethan's desktop, versioned
  v0.2.0-dev.N. First build: v0.2.0-dev.47 at 9:03 PM ET.
- **Strata fixed** (KINETIC bot). Two bugs: the driver read a harmless Godot certificate warning as a crash, and the
  model ran in thinking mode. Both fixed; a test chunk passed in about 4 minutes. Strata restarts on s-prefixed jobs.
- **Live status page** at https://bots.erod.dev (public, Ethan's choice).
- **Knowledge base in docs/kb/** (Ethan). Docs in the repo, readable and writable by Claude Duet and the KINETIC bot.
  Job board grouped by worker; questions as one file each, to avoid merge conflicts.
- **Duet: tablet page contract** (Claude Duet, 2026-12-13 9:30 PM ET). Wrist tablet pages are Controls sized 512 x 320
  in group `tablet_pages` with `page_title`, `refresh()` and `handle_action(action) -> bool` (actions "up", "down",
  "left", "right", "accept", "back") and an `active` flag. Whoever hosts tabs on the tablet drives them through this
  contract. Why: lets the tablet owner add Duet pages without knowing their internals.
- **Duet: best range times** (Claude Duet, 2026-12-13 9:30 PM ET). Best course times live in profile_store section
  `range_times` as {course_id: best time in ms}. `run_finished` listeners read the course id as the second argument when
  it is a String and the time as the last argument. Why: one place for stats, leaderboard and ghost race to agree on.
- **Duet: range_bot routes** (Claude Duet, 2026-12-13 9:30 PM ET). `range_bot.set_patrol_path(path, snap := true)`:
  snap false keeps the bot where it is, so bot_nav.gd can hand it routes that start at the bot. Existing calls are unchanged.
- **Duet: animation tuning file** (Claude Duet, 2026-12-13 9:45 PM ET). Every animation number (state list, cross fades, speed thresholds, clip lengths, pose angles, first-person bob and tilt, viewmodel and parkour timings) lives in `godot/scripts/game/anim_tuning.gd` as constants, preloaded as AnimTuning. Why: Ethan asked for one place to tune the feel; it stays separate from tuning.gd, which the integrator owns.
- **Duet: animation architecture** (Claude Duet, 2026-12-13 9:45 PM ET). Bodies are `character/soldier_body.gd` (Skeleton3D child named Skeleton3D, 19 bones named as in Godot's SkeletonProfileHumanoid, identity rest rotations, the body faces -Z). `anim/anim_controller.gd` extends AnimationTree, sits as a child of the body (root_node "..") and runs a state machine whose states are the names in AnimTuning.STATES. Clips key every bone on paths `Skeleton3D:<Bone>`. Real clips replace code clips by state name from the git-ignored `res://assets/local/anims/<state>.glb`; they must be retargeted to the Godot humanoid profile at import, and their rest axes may not match the code rig (unchecked). Movement feeds the controller through update(inputs) or follow(node); meta `anim_state` on a node forces a state.
- **Duet: first-person body and camera offsets** (Claude Duet, 2026-12-13 9:49 PM ET). `character/fp_body.gd` puts a soldier body under the player and moves the body, not the camera, so its head bone eye point sits at the player's eye (player.gd stays the authority on eye height). Crouch and slide eye heights are lower than a human can crouch, so past FP_MAX_SHIFT_Y the body moves back instead of into the floor. Camera bob is added to camera.position and roll to head.rotation.z as a change since last frame, so it stacks with other writers; when fx/camera_fov_kick.gd is under the camera, vertical bob and the landing dip go to it instead. Head, neck and arms are shadow only for the local view.

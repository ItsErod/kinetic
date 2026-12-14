DUET, SOLDIER VIEWS (merged i05c call + i05e fp arms tablet check, wave 4, after the hub demo jobs). Do the two parts in order. The player is always first person with the full body visible and has NO third-person toggle. Deferred by Art (not part of this job): i05f LOD distance and i05g third person player views.

=== PART 1: rf_d02_i05c_team_mask_call ===
Integration step i05c, Duet part: one call from player_model_loader.gd's team tint function to visual/team_mask_material.gd (Astra job rf_i05c_team_mask_material creates it; if it is not in git yet, wait for it or skip and ack). Colors from team_colors.gd so a02's pick flows through.

VISIBLE ACCEPTANCE: In the build you can see team colored accent and rim on the soldier model.
replay-shot: bot pair at 12 m


=== PART 2: rf_d03_i05e_fp_arms_tablet_check ===
Integration step i05e: i05e (Duet) first person: fp_arms_model.gd already poses the GLB arms on the two bone solve; verify the left wrist tablet bone follows tablet_arm.gd's raise (tablet_mount socket) and the TabletRig positions the tablet screen on the GLB cradle. Fix only if the shots show a mismatch.

VISIBLE ACCEPTANCE: In the build you can see the wrist tablet on the GLB arms raising with the arm in red and blue.
replay-shot: tablet raised red then blue

VISIBLE ACCEPTANCE: In the build you can see the soldier with small team accents and the first person arms matching the tablet.
replay-shot: a bot at 10 m and the first person arms with the tablet raised
REPLAY GATE (C24, docs/kb/checks.md): add a shot for this to godot/tests/replay/session01.json (step types are documented at the top of godot/scripts/debug/replay_mode.gd): a warp and face that frame it, wait 0.5, then a step {"do": "shot", "name": "rf_d02_soldier_views"}. Keep the session under 90 s and keep every existing step; if session01.json conflicts on merge, put your steps in godot/tests/replay/session02_visuals.json instead.

RULES: base on origin/godot-port (abfd494 or newer; the godot-duet backlog is merged). Follow docs/kb/01-rules.md and the standing rules at the end of docs/kb/briefs/i00_audit_and_queue.md (kb branch). Look: docs/kb/specs/render-photoreal-4k.md and docs/kb/concept/README.md: grim hazy overcast brutalist facility, muted greys and browns, dull amber practicals, team red and blue the only saturated color; no neon, cyan, magenta, purple, rain or chromatic aberration. Visuals beat FPS (Ethan, Dec 14 12:23 PM ET): do not add frame time budgets and do not turn effects down for FPS. Raised asset budgets are confirmed (render-photoreal-4k.md 11b). Materials and models: procedural code, or local assets under res://assets/local/ (git-ignored) behind ResourceLoader.exists with a procedural fallback. Never commit third party asset files, images, .glb, .gltf, .fbx or .blend; dummies.glb stays git-ignored; never use SM-237 or DissonantVoid assets. Never open the Godot editor or a visible window: headless Godot only, the built EXE hidden and muted for looks. Blender only through C:\Users\ethan\kinetic-refs\pipeline\blender\run-blender.ps1, GPU work behind the GPU lock. Do not touch godot/scripts/game/anim_controller.gd until PC044 to PC047 and k01e land (unless this job is k01). Godot 4 syntax only. No em dashes anywhere. Commit message starts with the job id.


MOVEMENT AND CAMERA SPEC (Ethan, Dec 14 12:59 PM ET, applies to this job): grounded, physical Mirror's Edge feel at fast speed. Priorities in order: 1 wallrun, 2 slide, 3 vault and mantle, 4 ziplines, 5 wall climb. NO double jump (never add one). Always first person with the full body visible (legs, torso, arms); there is no third-person toggle for the player. Camera: head bob, FOV kick on sprint, camera tilt (roll) on wallrun; NO motion blur and NO screen shake by default (any such effect is off by default behind a setting).
DESIGN (Ethan, Dec 14 1:00 PM ET): maps are city rooftops, industrial facility, military base and ruined city streets; modes are TDM, domination and CTF at 6v6; the wrist tablet handles loadouts, customization, map and objectives, scoreboard and settings; the HUD is diegetic (on the gun and on the tablet, no flat screen HUD panels); there is NO main menu and no loading-screen menu, the game boots straight into the hub.

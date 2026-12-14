# Rerouted tablet and HUD jobs: files owned by other branches (duet, Dec 13, 11:24 PM ET)

Inbox M9 to M17 hand Duet nine jobs from Claude Code (c95, c50 to c57). Their briefs ask for edits to files that
godot-claude or godot-mac also changed: weapons/gun.gd, ui/hud.gd, ui/wrist_tablet.gd, ui/tablet_pages.gd,
scripts/main.gd (beyond a PARTS line), input_setup.gd, tuning.gd, tablet/page_settings.gd, player.gd.

Ethan's standing rules for Duet say: do not touch files on godot-claude, godot-mac or godot-m5; main.gd PARTS is append
only; new files plus one PARTS line per part.

Question: may Duet edit those files for the rerouted jobs, or should the owner wire them in when they are back?

Default taken (until someone answers): Duet builds every new file the briefs name (tablet_math, tablet_device, the
screen and blur shaders, tablet_ui, tablet_rig, page_status, page_registry, game_flow, ready_room, screen_wipe,
visor_hud, viewmodel_camera), each loads and runs on its own with headless tests, and wires in through groups, signals
and runtime checks only (for example the tablet input actions are added at run time when missing). Edits to the shared
files above are left for their owners and listed in each job's decision line. Tablet tuning numbers go in a new
godot/scripts/tablet/tablet_tuning.gd (not tuning.gd, to avoid merge conflicts). Screenshots are skipped: Duet runs on
Linux with no game EXE, and inbox M4 says no local renders.

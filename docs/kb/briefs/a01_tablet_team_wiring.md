## a01_tablet_team_wiring: tint the wrist tablet to the local player's team, in the match and in the ready room

Written Dec 14 2026, 10:45 AM ET by KINETIC Art. Ethan priority: P1 look (tablet UI tinted to team color, decision Dec 14 7:49 AM ET in 05-decisions.md).
Branch: godot-port. Lane: PC edit lane as five one-file steps (a01a to a01e, in order), or Claude Code (heavy lane) as one job after 11:32 AM ET. Whoever claims first owns it.
Depends on: nothing. Supersedes the open M5821 (tablet_team_tint.gd was never created). Does not replace Duet D57 (page_*.gd accents), see Out of scope.

### What already landed (do not redo)

- PC008 (which replaced G820 and M5825) shipped as PC026 and PC027 on godot-pcedit, merged to godot-port (commits e76471b and 91c7839, 10:16 to 10:17 AM ET Dec 14). tablet_theme.gd now has `static func set_team(team: String)` that sets the static accent var CYAN to red Color(0.93, 0.33, 0.32), blue Color(0.38, 0.62, 1.0) or off-white Color(0.92, 0.94, 0.96).
- Nothing calls TabletTheme.set_team yet. Checked godot-port and every remote branch on Dec 14 at 10:40 AM ET: zero callers.
- tablet_rig.gd set_team(t) and tablet_arm.gd set_team(t) already tint the arm model and the placeholder TeamStrip. Leave them as they are.

### Why the tablet still is not tinted

1. No caller: the ready room and the match never call TabletTheme.set_team.
2. Order: tablet_ui.gd builds its Theme once in _ready (_apply_theme calls TabletTheme.build_theme). Calling set_team after that changes CYAN but not the Theme already applied.
3. tablet_ui.gd has its own `const CYAN := Color(0.3, 0.9, 1.0)` (true cyan, a no-neon violation) used for the tab buttons (lines 585 and 586).
4. ready_room.gd `var team := ""` is never set. The player's choice lives in profile_store.gd get_team_preference() (group "profile_store", "" when unset).
5. In a match, tdm_match_flow.gd starts bot_manager.start_match(PER_TEAM, PLAYER_TEAM, ...); bot_manager._set_team(player, team) calls team_manager.assign, which emits team_manager.team_changed(member, old_team, new_team); bot_manager also emits match_started(per_team, player_team). The player is the first node in group "player".

### Steps (one file each)

- a01a godot/scripts/tablet/tablet_theme.gd: add `static func accent() -> Color: return CYAN` (tablet.md already documents accent(), it does not exist). No other change; self_test must still pass.
- a01b godot/scripts/tablet/tablet_ui.gd: delete the local CYAN const and use TabletTheme.accent() where it was used (load tablet_theme.gd behind ResourceLoader.exists like _apply_theme does; fall back to off-white Color(0.92, 0.94, 0.96), never cyan). Add a public `func refresh_theme() -> void` that calls _apply_theme() and re-applies the accent overrides on the tab buttons (call the existing tab refresh, do not rebuild pages).
- a01c NEW godot/scripts/tablet/tablet_team_tint.gd (extends Node, joins group "tablet_team_tint"):
  - `static func apply(tree: SceneTree, team: String) -> void`: TabletTheme.set_team(team), then call refresh_theme() on every node in group "tablet_ui" that has it, and set_team(team) on every node in group "tablet_rig" or the rig passed in (has_method guarded).
  - Instance behaviour: in _ready resolve the local player's team (team_manager.team_of(player), else player meta "team", else player "team" property, else "") and apply it. Connect team_manager.team_changed (only react when member is the local player) and bot_manager.match_started (use player_team). Connect late (call_deferred) and retry for up to 2 s if the managers are not in the tree yet. Disconnect in _exit_tree.
  - Only "red", "blue" or "" are valid; anything else maps to "".
- a01d godot/scripts/tablet/tablet_ingame.gd: in build() add one TabletTeamTint child after the rig and UI exist. Nothing else.
- a01e godot/scripts/flow/ready_room.gd: before _build_tablet read the team from the node in group "profile_store" (get_team_preference(), guarded) into `team`; after the UI is added call TabletTeamTint.apply(get_tree(), team). Add `func set_team(t: String) -> void` that updates `team`, the rig and calls apply again, so a team change on the tablet's team page retints live.
- a01f (probe, small) godot/scripts/debug/probe_mode.gd: add an option `--probe-tablet=red|blue|both`. After the hub route, for each team: assign the player to that team through team_manager.assign (or bot_manager._set_team when present), raise the in-game tablet (node in group "tablet_ingame", raise()), wait 1.5 s, save `tablet_match_<team>.png`; then lower it. Also `--probe-readyroom-team=red|blue`: enter the ready room through game_flow, call ready_room.set_team, wait 1.5 s, save `tablet_readyroom_<team>.png`. Keep the existing route untouched and keep HARD_LIMIT_MS.

### Files

May touch: tablet_theme.gd, tablet_ui.gd, tablet_ingame.gd, new tablet_team_tint.gd (+ .uid), ready_room.gd, probe_mode.gd, new godot/tests/unit/test_tablet_team_tint.gd.
Must not touch: anim_controller.gd, page_*.gd (Duet D57), tablet_arm.gd, tablet_rig.gd, viewmodel_arms.gd, soldier_*.gd, team_manager.gd, bot_manager.gd, tdm_match_flow.gd, any .tscn, project.godot, main.gd.

### Acceptance

1. Headless --check-only on every touched file and the PC pre-commit gate (parse plus neon lint) pass. No cyan literal is added; the tablet_ui CYAN const is gone.
2. test_tablet_team_tint.gd (headless): apply(tree, "red") makes TabletTheme.accent() the red accent and a TabletUI's theme focus border red; "blue" likewise; "green" maps to off-white; team_changed for a non-local member changes nothing. test_tablet_theme.gd still passes.
3. Screenshots from the built dev EXE only, run hidden and muted at background priority with the GPU lock held: `<exe> -- --quiet --probe --probe-tablet=both --probe-readyroom-team=red --probe-out=<dir>` and again with blue. Required shots: tablet_match_red.png, tablet_match_blue.png, tablet_readyroom_red.png, tablet_readyroom_blue.png, each showing the tablet raised in first person with borders, selection bar and tab highlight in the team color and no cyan anywhere. Copy them to the box at /workspace/kinetic-review/look-a01/ as dev<N>-tablet_match_red.png and so on.
4. The tint is thin lines only: no glow or bloom spill, no OmniLight or SpotLight from the tablet, screen emission energy at most 1.0 (render-photoreal-4k.md section 0.1).
5. Commit message lists the build number and the four shot paths.

### Out of scope

- Page bodies that still use their own CYAN consts (18 page_*.gd files and slot_card.gd) are Duet D57. If D57 is still open when a01 lands, the Pipeline bot re-queues D57 to the PC edit lane one page per job; a01 must not edit pages.
- Final team colors: a02 decides the canon set. a01 uses the accents that are in tablet_theme.gd today.

## Standing rules for this job (all four a-briefs)

- Follow docs/kb/01-rules.md. Never use the em dash character anywhere (code, comments, strings, docs, commit messages). Plain ASCII.
- Everything on Ethan's PC runs hidden at background (below normal) priority: no visible window, no focus steal, no mouse grab or confine.
- Never open the Godot editor or the engine to look at the game. Headless Godot only for import, --check-only and the export build. Looking at the game means the built dev EXE launched hidden and muted (-- --quiet --probe --probe-out=<dir>), nothing else.
- GPU work (EXE probe runs, Blender, texture bakes) takes the GPU lock first: C:\Users\ethan\kinetic-refs\pipeline\gpu-lock.ps1 (it writes C:\Users\ethan\kinetic-refs\gpu-busy.flag). Release it when done, also on failure.
- Blender only through C:\Users\ethan\kinetic-refs\pipeline\blender\run-blender.ps1 (background). Never blender.exe directly.
- No third-party asset files in the repo (no PNG, JPG, EXR, GLB, GLTF, FBX, BLEND). CC0 only. dummies.glb stays git-ignored and out of every shot used for art review.
- Never touch godot/scripts/game/anim_controller.gd (Claude Duet owns it). Do not edit .tscn files, project.godot, autoloads or main.gd PARTS unless the brief says so (the integrator owns them).
- No secrets in files or logs. No force-push. Commit message starts with the job id.
- Screenshots: copy every acceptance shot to the box review folder named in the brief (the KINETIC Pipeline bot syncs PC probe output to /workspace/kinetic-review/). Name shots dev<N>-<shot>.png so before and after pair up.

## Scope note (Dec 14 2026, 12:50 PM ET)

a01f (probe option) and the unit test are CUT (Dec 14 12:50 PM, i00_audit_and_queue.md): the shots come from the i00c harness. PC032, PC033 (tablet_team_tint.gd is still the empty stub on every branch), PC035 must be re-queued; PC033 as a Claude job.

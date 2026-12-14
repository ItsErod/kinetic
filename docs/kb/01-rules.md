# Rules and style guide

Every agent follows these. Review rejects work that breaks them.

## Hard rules

1. Never use the em dash character anywhere: code, comments, strings, docs, commit messages, UI copy.
   Use commas, colons, periods or plain hyphens.
2. No third-party asset files in the repo. Packs live in `godot/assets/thirdparty/`, which is git-ignored.
   They are only packed into exported builds. Code that loads them checks `ResourceLoader.exists()` first so a
   fresh clone still runs on graybox geometry. Never create .glb, .gltf, .fbx or .blend files.
3. The SM-237 model and the DissonantVoid assets must never go near AI tools: do not open, list, describe,
   upload or reference them. Do not list or open anything under godot/assets/thirdparty unless a task names the path.
4. The training dummy model file (a Sketchfab GLB) stays git-ignored and out of marketing art.
5. No force-push, ever. No history rewrites on shared branches.
6. No secrets in files: no passwords, tokens, API keys or credentials in code, docs, logs or commits.
7. Every version is tagged (v0.1.0, v0.2.0, ...) and released on GitHub with a Windows zip build.
8. Do not copy credentials between machines. Do not touch other agents' worktrees.
9. No files over 5 MB.

## Code rules (Godot)

- GDScript only. Godot 4.8 syntax: @export, @onready, typed funcs, `move_and_slide()` with no arguments,
  `deg_to_rad`, `StandardMaterial3D`, `PhysicsRayQueryParameters3D.create()`, `create_tween()`.
  Never Godot 3 names (KinematicBody, Spatial, SpatialMaterial, rad2deg, yield, onready var, export var, instance()).
- Indent with tabs. Do not use `class_name`; load other scripts with `preload`.
- Only use `:=` when the right side has a known type; otherwise write `var x = ...` or give an explicit type.
- Parts build their nodes in code inside `_ready()`. Do not create or edit any .tscn file. Only the integrator
  (Claude Code on the PC) edits scenes, `main.gd` PARTS, `project.godot` and autoloads.
- Every tuning number goes in `godot/scripts/tuning.gd` (`const Tuning = preload("res://scripts/tuning.gd")`).
  No magic numbers for speeds, timings, damage or recoil in feature scripts.
- Guard anything optional with null checks. Headless runs have no window, no audio device and no GPU.
- Talk to other parts through groups and signals (see 02-architecture.md), not hard node paths.
- One job, one file (plus its test). Only create or edit the files your job names. Check origin before creating a
  file and skip it if another branch already has it.
- Third-party credits go in `godot/CREDITS.md`.

## Gate (must pass before anything reaches godot-port)

```
powershell -NoProfile -ExecutionPolicy Bypass -File godot/tools/gate.ps1
```

It fails on: em dashes or forbidden names in godot/ text files, files over 5 MB, model files outside
assets/thirdparty, tracked or staged third-party files, headless import errors, and the headless smoke test
(`godot/tests/smoke.gd`, 320 frames pressing every action) not printing SMOKE OK or printing SCRIPT ERROR or
Parse Error. Workers without Godot on Windows say "needs PC gate" in the commit message; the PC gates it in review.

For KB and docs files, check for em dashes yourself before committing, for example:
`grep -rnP "\x{2014}" docs/kb` must print nothing.

## Commit style

- Subject: `worker(<name>): <job id> <short title>` for worker jobs, for example `worker(duet): D14 tablet map page`.
- One job per commit. Push after every job.

## Contested files get split, not fought over (Ethan, Dec 13 2026)

- When two workers need the same file, nobody overwrites the other. Split the file instead: move the shared part
  into a new, smaller file (a component, helper or data script) that each side calls, and give each worker its own file.
- The worker that hits the conflict does the split in its own job, records it in 05-decisions.md (old file, new files,
  who owns each) and adds the new files to the ownership table in 02-architecture.md.
- Integrator files (main.gd PARTS list, project settings) are append only. If a job needs more than an append, it asks
  in questions/ and the integrator (Claude Code) does the split.
- Never revert, reformat or rename another worker's code to make room for yours.

## Pipeline rules (Ethan, Dec 13 2026)

- Everything runs 24/7 and restarts on its own after a reboot or login.
- Claude Code reviews and merges other branches in a batch every 30 minutes. A batch that breaks the full gate is
  reverted on godot-port with a plain revert commit (never a force push) and a fix chunk is queued on the side.
- Full gate after each batch: godot/tools/gate.ps1 plus the pipeline checks (headless boot of the main scene for
  600 frames, the scripted playtest route when `godot/tests/playtest_route.gd` exists and prints PLAYTEST OK, and a
  frame time budget of 16.7 ms p95 read from a `FRAMETIME p95_ms=<n>` line in that playtest output).
- Failed jobs escalate to a stronger worker: M1, then M5, then Gaming PC, then Claude Code.
- Local model queues refill themselves: under 5 open jobs, the worker adds 10 small jobs aimed at P1 to P11 and logs
  them in docs/kb/refill/<machine>.md.
- Claude Code stays inside Ethan's plan. No extra usage, no API keys. When the plan limit hits, it waits for the reset.

## Claude Duet inbox (Ethan, Dec 13 2026)

- Claude Duet reads docs/kb/inbox/duet.md on origin/kb (`git fetch origin` then `git show origin/kb:docs/kb/inbox/duet.md`)
  before every job and about every 5 minutes during long jobs, acts on new messages by priority, and acks each one in
  docs/kb/inbox/duet-ack.md on godot-duet. Protocol: [inbox/README.md](inbox/README.md). Only the KINETIC bot writes the inbox.
- Escalation handoffs live in docs/kb/escalation/ (see its README): a job failing twice moves up M1, M5, Gaming PC, Claude.

## Never open the engine or editor (Ethan, Dec 13 2026)

- Nobody and no script opens the Godot engine or editor on the PC to look at the game. Information about the game comes only from launching the built game EXE (the dev.N build in Desktop\KINETIC Builds).
- That launch is always quiet: hidden or off screen (the pipeline uses its own private desktop, see pipeline\hidden-desktop.ps1), started through hidden.vbs or the hidden desktop launcher, no visible window, no taskbar flash, no focus steal, audio muted (--audio-driver Dummy).
- Headless Godot (--headless) is allowed only for build, import, gate and test steps, never for looking at the game.
- A job that needs screenshots or frame stats uses the probe mode of the build (--probe --probe-out=<dir>) or movie maker capture on the EXE, not the editor.

## Visuals are priority zero (Ethan, Dec 13 2026, 10:16 PM)

- Ethan: "the game still looks like shit, we NEED TO FOCUS ON VISUALS". Every worker runs the visuals jobs first (see briefs/visuals-overhaul.md). Target: realistic Mirror's Edge style with real PBR materials and GI lighting.
- The PSX and low poly look is removed completely (Ethan, 10:20 PM: "get rid of the poly view, I don't like it"). No PSX post process, no F7 toggle, no render style option, no low resolution upscale, no nearest filtering, no dither, no vertex snap, no low poly props. The gate fails if psx_post, psx_toggle or RenderStyle appear in godot/ text files.
- Looking at the game means the quiet EXE only (see "Never open the engine or editor" above): the dev.N build launched hidden and muted with --probe --probe-out=<dir>. Never the engine, never the editor, never a visible window.
- Visual parts (godot/scripts/visual/, godot/scripts/hub/) keep their tuning consts at the top of their own file, not in tuning.gd (contested file, see the split rule above).
- Third party textures (CC0 Poly Haven) go only in git-ignored godot/assets/thirdparty/pbr/ and godot/assets/thirdparty/hdri/, are loaded behind ResourceLoader.exists with a procedural fallback, and are credited in godot/CREDITS.md.

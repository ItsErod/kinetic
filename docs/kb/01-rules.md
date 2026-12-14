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

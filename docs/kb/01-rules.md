# Rules and style guide

Every agent follows these. Review rejects work that breaks them.

## Hard rules

1. Never use the em dash character anywhere: code, comments, strings, docs, commit messages, UI copy.
   Use commas, colons, periods or plain hyphens.
2. No third-party asset files in the repo. Third-party assets are CC0 only (Ethan, Dec 14 2026). Packs live in `godot/assets/thirdparty/`, which is git-ignored.
   They are only packed into exported builds. Code that loads them checks `ResourceLoader.exists()` first so a
   fresh clone still runs on graybox geometry. Never commit .glb, .gltf, .fbx or .blend files.
3. The SM-237 model and the DissonantVoid assets must never go near AI tools: do not open, list, describe,
   upload or reference them. Do not list or open anything under godot/assets/thirdparty unless a task names the path.
4. The training dummy model file (a Sketchfab GLB) stays git-ignored and out of marketing art.
5. No force-push, ever. No history rewrites on shared branches.
6. No secrets in files: no passwords, tokens, API keys or credentials in code, docs, logs or commits.
7. Every tagged version ships a Windows zip and a macOS zip (see pipeline-macos-builds.md). There is one v0.2.0-preview.N release a week (Ethan, Dec 14 2026).
8. Do not copy credentials between machines. Do not touch other agents' worktrees.
9. No files over 5 MB.
10. No neon (Ethan, Dec 14 2026, 7:31 AM ET). No neon skyline, no magenta, cyan or purple world light, no floating neon signs or holo panels, no purple or night sky, no rain particles. Overcast daytime, grounded concrete and steel, practical industrial lighting, and the red and blue team light as the main saturated color, plus small team colored armor accents on soldiers (Ethan, Dec 14 2026, 12:59 PM ET), nothing else saturated. Full list and numbers: docs/kb/specs/render-photoreal-4k.md section 0.
11. Never send external messages or emails (Slack, email, posts) without Ethan's explicit approval.
12. When brainstorming or scoping, ask Ethan open questions first (in cards) before proposing options.
13. Everything on Ethan's PC runs hidden at background priority: no visible windows, no focus steal, no mouse grab or confine.
    Never open the Godot editor or engine to look at the game: only the quiet built EXE and headless Godot (see below).
14. When any worker hits a usage, rate or plan limit, its queued jobs move to the other workers right away (see Limit handoff).

## Code rules (Godot)

- GDScript only. Godot 4.8 syntax: @export, @onready, typed funcs, `move_and_slide()` with no arguments,
  `deg_to_rad`, `StandardMaterial3D`, `PhysicsRayQueryParameters3D.create()`, `create_tween()`.
  Never Godot 3 names (KinematicBody, Spatial, SpatialMaterial, rad2deg, yield, onready var, export var, instance()).
- Indent with tabs. `class_name` is allowed (live code uses it and checks.md relies on the class cache); `preload` is fine too.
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
- (Superseded Dec 13 2026 11:30 PM: see Merge lane below.) Claude Code reviews and merges other branches in a batch every 30 minutes. A batch that breaks the full gate is
  reverted on godot-port with a plain revert commit (never a force push) and a fix chunk is queued on the side.
- Full gate after each batch: godot/tools/gate.ps1 plus the pipeline checks (headless boot of the main scene for
  600 frames, the scripted playtest route when `godot/tests/playtest_route.gd` exists and prints PLAYTEST OK, and a
  frame time budget of 16.7 ms p95 read from a `FRAMETIME p95_ms=<n>` line in that playtest output).
- (Updated Dec 13 2026 11:30 PM: see Who does what below.) Failed jobs escalate along the single chain: M1, then M5, then Astra (or Strata for model jobs), then Duet.
- Local model queues refill themselves: under 5 open jobs, the worker adds 10 small jobs aimed at P1 to P11 and logs
  them in docs/kb/refill/<machine>.md.
- Claude Code stays inside Ethan's plan. No extra usage, no API keys. When the plan limit hits, its jobs move to the other workers (see Limit handoff below) and it resumes at the reset.

## Claude Duet inbox (Ethan, Dec 13 2026)

- Claude Duet reads docs/kb/inbox/duet.md on origin/kb (`git fetch origin` then `git show origin/kb:docs/kb/inbox/duet.md`)
  before every job and about every 5 minutes during long jobs, acts on new messages by priority, and acks each one in
  docs/kb/inbox/duet-ack.md on godot-duet. Protocol: [inbox/README.md](inbox/README.md). Only the KINETIC bot writes the inbox.
- Escalation handoffs live in docs/kb/escalation/ (see its README): a job failing twice moves up the single chain: M1, then M5, then Astra (or Strata for model jobs), then Duet.

## Never open the engine or editor (Ethan, Dec 13 2026)

- Nobody and no script opens the Godot engine or editor on the PC to look at the game. Information about the game comes only from launching the built game EXE (the dev.N build in Desktop\KINETIC Builds).
- That launch is always quiet: hidden or off screen (the pipeline uses its own private desktop, see pipeline\hidden-desktop.ps1), started through hidden.vbs or the hidden desktop launcher, no visible window, no taskbar flash, no focus steal, audio muted (--audio-driver Dummy).
- Headless Godot (--headless) is allowed only for build, import, gate and test steps, never for looking at the game.
- A job that needs screenshots or frame stats uses the probe mode of the build (--probe --probe-out=<dir>) or movie maker capture on the EXE, not the editor.

## Visuals are priority zero (Ethan, Dec 13 2026, 10:16 PM)

- Ethan: "the game still looks like shit, we NEED TO FOCUS ON VISUALS". Every worker runs the visuals jobs first (see briefs/visuals-overhaul.md). Target (updated Dec 14 2026): grim, hazy Blade Runner 2049 overcast look with no neon, real PBR materials, GI lighting and medium battle wear (specs/render-photoreal-4k.md).
- The PSX and low poly look is removed completely (Ethan, 10:20 PM: "get rid of the poly view, I don't like it"). No PSX post process, no F7 toggle, no render style option, no low resolution upscale, no nearest filtering, no dither, no vertex snap, no low poly props. The gate fails if psx_post, psx_toggle or RenderStyle appear in godot/ text files.
- Looking at the game means the quiet EXE only (see "Never open the engine or editor" above): the dev.N build launched hidden and muted with --probe --probe-out=<dir>. Never the engine, never the editor, never a visible window.
- Visual parts (godot/scripts/visual/, godot/scripts/hub/) keep their tuning consts at the top of their own file, not in tuning.gd (contested file, see the split rule above).
- Third party textures (CC0 Poly Haven) go only in git-ignored godot/assets/thirdparty/pbr/ and godot/assets/thirdparty/hdri/, are loaded behind ResourceLoader.exists with a procedural fallback, and are credited in godot/CREDITS.md.

## Limit handoff (standing rule, Ethan, Dec 13 2026)

- When any coding worker hits a usage, rate or plan limit (Claude Code, Astra, or any other cloud agent), its queued jobs move to the other workers at once. Nobody waits for the reset.
- The driver detects the limit text and the FIRST not-ready or not-logged-in answer (not only a clear limit message), writes limits\<worker>.limit (reset time, reason) and starts reroute.ps1 hidden. reroute.ps1 backs up the queue (queue.txt.bak-reroute), copies the pending jobs to other workers by fit, skips files owned by another worker, marks them moved, and the worker resumes normal work at the reset time.
- Destinations: heavy and Blender jobs go to Astra, then Duet, then Claude. Tablet jobs go to Duet first. Small Godot jobs go to Astra, then Duet. The order follows the single escalation chain. The Gaming PC local worker (Strata) is not a limit handoff destination: it does models first and its own sr_* briefs when idle. Workers that are paused, limited, or the wrong type (models only, Godot only, Blender only) are skipped.
- Duet is a cloud sandbox with no PC shell: it cannot run Blender or any PC tool, so it only gets Godot-only jobs.
- Plan only, never buy extra usage, no API keys.

## Merge lane (Ethan, Dec 13 2026, 11:30 PM and 11:32 PM ET; replaces "only Claude merges")

- ANY worker branch may merge into godot-port. The merge lane (PC task "KINETIC Merge Lane", merge-lane.ps1, single instance with a lock, hidden) takes every new commit from godot-claude, godot-astra, godot-duet, godot-m5, godot-mac and godot-strata, cherry-picks it (keeping only files under godot/, never docs, status files or model files), runs the gate and keeps it only if the gate passes. It pushes plain fast-forward pushes to godot-port, never a force push. A commit whose cherry-pick or gate fails is retried after other commits land (dependencies), and if it still fails it becomes a fix job at the FRONT of Astra's queue (mfix_<sha7>).
- The merge gate is the headless script check (parse) plus the headless import, with the file hygiene checks. Unit tests are NOT a merge gate: they run after each merge and a failing run becomes a tfix_ job for Astra. A smoke test only failure (no parse error) does not block a merge.
- Auto Build makes a new dev build (hidden, headless export) after every godot-port move. GitHub releases: one v0.2.0-preview.N release a week until v0.2.0 (Ethan, Dec 14 2026), never nightly and never per build; every release has a version tag plus Windows and Mac zips.
- v0.2.0 is tagged when the wrist tablet, nanobot live assembly and the gunsmith all work end to end (Ethan, Dec 14 2026), not before. Nobody tags it automatically.

## Who does what (Ethan, Dec 13 2026, 11:30 PM to 11:33 PM ET)

- Astra (Codex, GPT 6.3 Astra, own worktree and branch godot-astra) is a permanent peer. While Claude Code is at its limit Astra does everything Claude used to do: heavy jobs, Claude's queue, merge fixes and reviews. After Claude resets, Astra stays a full peer and Claude Code takes the hardest jobs only.
- Job handout: every worker keeps its own queue. An idle worker takes the next suitable job from the longest queue, respecting each worker's allowed paths (M1: godot/scripts/*.gd only, M5: godot/scripts and godot/tests, Strata: Blender model scripts only, Duet: Godot only) and giving Strata model jobs first and sr_* jobs only when it is idle.
- A job that fails twice moves to a stronger worker along the single chain (also in escalation/README.md): M1, then M5, then Astra (or Strata for model jobs), then Duet, skipping workers that are paused, limited or the wrong type. Path errors (bad path) go to a worker that is allowed to edit that path, not to a stronger model. Infrastructure errors (HTTP 400, timeouts, push failures) are retried in place and never escalated.
- Local model jobs may take up to about an hour: timeouts are 3600 seconds and a brief is sized for one file of 50 to 200 lines.
- Duet keeps a nonstop inbox: the Duet feeder task tops it up from Astra's queue tail when fewer than 4 messages are outstanding, and posts standing orders when nothing is left to feed.
- Zero idle on every machine is the top priority. Queues refill themselves from the kb briefs and the job board (no waiting on Ethan); workers may refactor old code if the gate still passes and nothing breaks; workers write plenty of unit tests.

## Priorities (Ethan, Dec 13 2026, 11:33 PM ET)

1. Bugs found in builds (F9 feedback, probe failures, gate failures, mfix_ and tfix_ jobs): top priority, ahead of new features, in every queue.
2. Player model and first person arms (pm01 to pm07). Astra and Claude after its reset do the hard rigging and wiring, the Gaming PC does the Blender model and texture jobs.
3. Wrist tablet menu, nanobot live assembly and gunsmith. v0.2.0 is tagged when all three work end to end.
4. Visuals P0, movement, range, carbine, the rest of the job board.

## Machines (Ethan, Dec 13 2026)

- Gaming PC: pause heavy work (Strata, Blender, the model runner, Astra local runs, Auto Build) while ANY app is fullscreen in the foreground (detected by game-watch.ps1, read only, no focus steal, no mouse access) or a heavy game runs; resume automatically when it exits (gaming.flag). The merge lane is light and keeps running. RAM: about 3.5 GB free while Ethan is away and 10 GB while he is present (see RAM floor below; PC only, the Macs are unrestricted).
- M1 Pro Mac (always on at work): maximum load, 24/7.
- M5 Pro Mac: pauses while Ethan is using it (macOS HIDIdleTime under 3 minutes means he is active) and resumes by itself once idle. Override flag: ~/m5-ignore-idle.flag.
- Dec 14 2026, 10:05 AM ET: Ethan stopped all M5 jobs (laptop too slow). Do not restart anything on the M5 until he says so.
- Gaming PC local worker (Strata): models first, then sr_* jobs when idle, see the next section.

## Gaming PC worker (Strata): models first, then sr_* jobs when idle (Ethan, Dec 13 2026; updated Dec 14 2026)

- Strata writes Blender Python scripts (godot/tools/blender/models/<name>.py), one asset per brief (briefs sm001 to sm048). When no model brief is waiting it takes sr_* briefs (non-model jobs written for Strata) so it never idles. All Blender runs only through run-blender.ps1 in the background, by the model runner task, which builds scripts into the git-ignored C:\Users\ethan\kinetic-refs\assets\models\<name>\ (GLB, LODs, json, preview). Never commit GLB, PNG, JPG or blend files.
- The model runner needs 14 GB free RAM to start a build and stops Blender if free RAM drops under 6 GB. Order: weapons, hub props, arena block kit (concrete pieces, catwalks, stairs, railings), then textures.
- Refill rule: Strata gets sm* model briefs (and sm000fix_ repair briefs) first, then sr_* briefs only when no model brief is waiting. Escalated or rerouted heavy non-model jobs still go to Astra.
- Strata routing rule (KINETIC Pipeline, Dec 14 2026 12:30 PM): Strata runs only sm* model jobs and small sr jobs. Test-fix and test-suite jobs (names with _tfix_, or a FILE: target under godot/tests/) never run on Strata: the driver moves them up front to the Claude lane (queued right after the job Claude is running, and also on the Astra queue while Claude is limited, first claim wins) and writes a .skip marker. A Strata run that hits the 45 minute hard timeout is not retried on Strata either: it moves to the Claude lane the same way. reroute.ps1 never routes a test-fix job to Strata.
- Duet branch hygiene (Dec 14 2026): godot-duet merges origin/godot-port (plain merge, no rebase, no force-push) before every job, so the review lane can cherry-pick Duet commits cleanly.


## RAM floor and optional heavy work (Dec 14, Ethan)
- Gaming PC free RAM floor is dynamic: 10 GB while Ethan is using the PC, 3.5 GB while he is away. Away means no keyboard or mouse input for 5 minutes and no fullscreen app.
- One shared detector: kinetic-refs\pipeline\presence-lib.ps1 (Get-UserIdleSeconds, Test-UserPresent, Get-RamFloorGB). Every PC script dot-sources it. gaming.flag counts as present. user-present.flag forces present.
- RAM guard order: below the floor sets heavy-pause.flag first (model-runner and other optional Blender batches and Kimodo must not start and should pause), logs the top consumers, and only on the third low check stops the Strata server. Strata restarts at floor + 28 GB free.
- hub-logs\memlog\mem-yyyymmdd.log: memory sampler every 30 s (free, available, standby, commit, top processes by working set and private bytes, SPIKE lines when near the floor).
- Blender sessions no longer restart the local models right away: the sweep waits 5 minutes after the last session (blender.last-end) so a burst of short Blender runs does not reload Strata (2 min load, about 28 GB RAM) every time.
- Limit text for Codex now includes "out of credits" and usage_limit_exceeded, so Astra with no credits is flagged as limited and its queue is handed to other workers instead of looping on "codex timeout".


- Presence helper path for every script and helper: C:\Users\ethan\kinetic-refs\pipeline\presence-lib.ps1 (pointers that dot-source it also sit at C:\Users\ethan\kinetic-refs\presence-lib.ps1 and C:\Users\ethan\kinetic-refs\hub-logs\presence-lib.ps1). Usage: . the file, then Get-RamFloorGB or Test-UserPresent.
- worker-disabled.flag is a lane lock, not a guard: the Strata Godot driver (hub-logs\godot\driver.ps1) creates it at start so the retired Ollama worker-loop.ps1 does not run on the same model, and removes it when it exits. The driver now waits at most 10 minutes for the Strata server, then uses Ollama, so the PC lane never idles.



## M5 dynamic mode (Dec 14, Ethan)
- The M5 Pro works only on AC power. On battery its worker unloads the LM Studio model, takes no jobs, writes ~/m5-on-battery.flag, and its refill exits while that flag (or ~/m5-paused.flag) exists. It resumes by itself when plugged in.
- While Ethan uses the M5 (input in the last 5 minutes) the worker and LM Studio run at background QoS (taskpolicy -b), full speed when idle. No windows, no focus.
- caffeinate now runs with -s only (prevents sleep on AC, lets the laptop sleep on battery and keeps the display free to sleep).
- Model: qwen/qwen2.5-coder-14b (MLX 4bit, about 8.3 GB) in ~/kinetic-m5-worker/model, context 8192. The 16 GB qwen3.8-27b hit Metal out of memory on the 24 GB Mac. The qwen3-coder-30b download and fetch30b.sh were stopped (coder30b.failed written).
- While the M5 is away: ~/m5-away.flag on the M1 makes M1 escalations skip the M5 and go to the PC chain (m1-to-astra, ingested into the Astra lane; Blender model jobs go to Strata; give-ups on the PC become a question for Duet). Do not load board jobs into the M5 queue while it is away.
- Dec 14 8:20 AM: all 80 open M5 jobs moved. Scripts to M1 (G901 to G919), 60 tests, the shader and two escalated scripts to Duet or Claude after the 11:30 reset (docs/kb/briefs/m5-moved-dec14.md). M5829 dropped as a duplicate of G509.
- Next plug-in checklist: (1) let LM Studio finish the qwen2.5-coder-14b download (lms get qwen/qwen2.5-coder-14b --mlx -y), (2) on the M1 run rm ~/m5-away.flag, (3) check ~/kinetic-m5-worker/logs/worker.log shows "on AC power, working" and one job DONE with no Metal out of memory. Qwen3-14B MLX 4bit also downloaded nearly fully as a fallback.

## Knowledge base ownership (Dec 14 2026, KINETIC lead)
- Each bot owns its kb sections. KINETIC Pipeline: 01-rules.md, machines, checks.md, gates/, escalation/, refill/. KINETIC Art: specs/, concept/, modeling-reference.md and the art briefs. KINETIC lead: 00-vision.md, 04-design-specs.md, 05-decisions.md, lore/ and releases.
- Anyone else sends changes to the owner instead of editing. Workers keep writing their own job board rows, escalation handoffs and question files as before.

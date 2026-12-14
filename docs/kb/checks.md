# KINETIC checks registry

Last updated: Dec 14, 2026 (America/Toronto). Owner: KINETIC (game dev bot).

Idea (Lauren Tan's talk, shared by Ethan Dec 14 at 7:37 AM): when an agent makes a mistake, do not add another paragraph to its prompt. Turn the mistake into an automatic check that fails the job, and make agents prove their work with tests and screenshots.

## The rule

**Every repeated worker failure becomes a new check in this file.**

"Repeated" means the same normalized error appears twice in any worker log (Mac `pitfalls.txt`, `progress.log` FAIL lines, probe fix jobs, merge lane failures), or Ethan reports the same problem twice.

When it happens:

1. Reproduce it from the real log or output (keep the failing sample).
2. Add the check, or a fix hint, to `kinetic_gates.py` (`HINTS`, a lint rule, or a threshold) and add a selftest case that uses the failing sample.
3. Add a row to the registry below: ID, what it catches, which past failure it came from, where it runs, how it was tested.
4. Deploy it: PC `C:\Users\ethan\kinetic-refs\pipeline\gates`, Macs `~/kinetic-gates/`. Copy of the source: `docs/kb/gates/` on this branch.
5. A line in `pitfalls.txt` or in a brief is only allowed as a stopgap. Any pitfall seen a second time must be promoted to step 2.

Checks are quiet and hidden: no windows, no mouse, no focus. Godot only ever runs headless (`--headless --check-only` and `--import`), never the editor.

## Registry

### Existing checks (before Dec 14)

| ID | Check | Where it runs | What it catches | Origin |
|---|---|---|---|---|
| C01 | Hygiene | `godot/tools/gate.ps1` | em dashes, the forbidden asset names, files over 5 MB, model files outside `assets/thirdparty`, third-party files tracked or staged | standing rules (no em dashes, third-party assets never in the repo, no SM-237 or DissonantVoid assets near AI tools) |
| C02 | Retired rendering words | `gate.ps1` | PSX look references (psx, dither, vertex_snap, low_res and so on) in code | Dec 13 move to the realistic look |
| C03 | Unsafe mouse access | `gate.ps1` | raw `Input.mouse_mode =`, `set_mouse_mode(`, `warp_mouse` outside `QuietMode` | Dec 13: automated launches stuck Ethan's mouse on his second monitor |
| C04 | Headless import | `gate.ps1` | import errors, parse errors found while importing | merge gate decision Dec 13 11:32 PM |
| C05 | Headless smoke test | `gate.ps1` (`tests/smoke.gd`) | script errors on boot, missing `SMOKE OK` | same |
| C06 | Playtest route and frame budget | `gate.ps1` | bot route failures, headless frame time over `perf_budget.gd` | Ethan wants a playtester and 240 fps |
| C07 | Extra gate | `pipeline\gate-extra.ps1` | headless boot of 600 frames, route, frame time after a review batch lands | batch revert logic in the Claude driver |
| C08 | Mac content checks | `check_code` in both Mac workers | Godot 3 syntax, em dash, stray code fences, unbalanced brackets, wrong path, too short | early Mac worker failures |
| C09 | Build probe | `pipeline\build-probe.ps1` and `probe-report.py` | crash or hang, new errors since the last build, frame time over 10 percent slower, playtest move failures | Dec 13 probe pipeline |

### New on Dec 14

| ID | Check | Where it runs | What it catches | Past failure it came from |
|---|---|---|---|---|
| C20 | Pre-commit parse gate | PC: `gate-pre.ps1` called by `driver.ps1` (Strata), `claude-driver.ps1`, `astra-driver.ps1` before `gate.ps1`. Mac: patched `parse_check` in `kinetic-godot-worker.py` (M1) and `worker.py` (M5) | Headless `godot --check-only` on every changed .gd file. The job fails, nothing is committed or pushed, and the retry prompt gets the exact error with file, line number, the source line and a fix hint. Refreshes the class cache first. A timeout counts as an error | G463 "Identifier InterpolationType not declared" (Dec 14 05:59 to 06:04, four tries), G502 playtest_overlay.gd ternary `?` (07:34), and a hidden cause: the Mac worktrees had no `.godot` class cache, so project class_name types such as QuietMode were reported as not declared, and those false errors were saved into `pitfalls.txt` and taught to the model |
| C21 | Neon lint | same call as C20 (`precommit`), plus `kinetic_gates.py neon` | neon, synthwave, vaporwave, retrowave, outrun and cyberpunk terms in added lines (fail). Saturated magenta, pink, purple, cyan or green colors (green added Dec 14 2026, hue 75 to 165 degrees, saturation and value at least 0.55 or 0.45, also Color.GREEN, LIME, CHARTREUSE and SPRING_GREEN): fail when used for emission or lights, warning elsewhere. Team red and team blue are exempt, as is anything near the words team, ally or enemy. Only added lines are judged (existing neon is cleanup work, new neon is a failure). Escape hatch: `# neon-ok` on the line | Ethan dropped all neon at 7:31 AM Dec 14. New direction: grim, hazy Blade Runner 2049, muted palette, red vs blue team lights are the only saturated color. Macs were still generating `neon_signs.gd` that morning |
| C22 | Probe brightness gate | `probe-report.py`, on every probe and playtest screenshot (boot and loading frames are skipped) | Mean luminance, near-black percent and readable percent. A build is flagged `too dark` in its probe report when at least half the gameplay shots fail. Report fields: `status`, `notes`, `brightness` | dev.545: Ethan said he could barely see anything |
| C23 | Godot 3 leftover lint | same call as C20 (precommit), the merge lane (merge-lane.ps1 runs it on every cherry-picked commit before gate.ps1, hard fail), and by hand: kinetic_gates.py g3 --repo DIR [--base REF or --all] | Added lines using Godot 3 names: rect_min_size, rect_size, rect_position and the other rect_ properties, margin_left (as a property), get_rotation_quat, Pool*Array, .instance(), and Label, RichTextLabel or Label3D .color, .align, .valign, .halign, .autowrap, Label .font_size (Label3D.font_size is valid). Existing lines are not judged (ratchet). Exempt a line with the token g3-ok. Why: the smoke step is only a soft merge gate, and the M1 lane's rect_min_size and Label.color lines parse fine, so six Auto Builds failed (dev.624 to 633, Dec 14). Fixes: Label color is add_theme_color_override("font_color", c) (Label3D: modulate), rect_min_size is custom_minimum_size, rect_position is position. |

### C22 thresholds and calibration

A shot fails when any of these is true: mean luminance under 0.16, more than 30 percent of pixels near black (luma under 15 of 255), or fewer than 25 percent readable pixels (luma 40 or more). Mean luminance over 0.80 also fails (blown out). A median of per-shot means under 0.22 is reported as "dim" (a note, not a flag).

**Look target (KINETIC lead decision, Dec 14 2026):** the median of per-shot mean luminance should sit between 0.30 and 0.40 on every build, the same number as the render spec and the look pass. The fail limits above stay as the safety floor and ceiling; a median outside 0.30 to 0.40 should be reported as off target. kinetic_gates.py has it as `median_target_lo` 0.30 and `median_target_hi` 0.40 in the BRIGHT dict (Dec 14 2026): a median outside the band adds a "WARN ... (off target)" line to the summary and a `warnings` list, never a fail on its own, and probe-report.py writes it as a note. Tune them in the `BRIGHT` dict in `kinetic_gates.py`.

Numbers for dev.545 (1280x720 probe PNGs) against those limits:

| Shot | Mean luma | Near black | Readable |
|---|---|---|---|
| arena_1 | 0.095 | 35.7% | 11.4% |
| arena_2 | 0.111 | 44.9% | 17.6% |
| hub_1 | 0.104 | 33.8% | 14.2% |
| hub_2 | 0.114 | 35.1% | 18.1% |
| hub_3 | 0.092 | 44.3% | 13.3% |
| hub_4 | 0.091 | 42.6% | 12.9% |

All six fail on all three tests, so dev.545 is flagged `too dark` (dev.540 and dev.546 are the same). For comparison, the concept bright reference "alt_B_white_clean" scores a mean of 0.606 and passes, a frame from Ethan's reference video scores 0.261 and passes, and the `locked_arena` concept scores 0.172 and is "dim". The old night concepts (mean 0.11 to 0.17) would not pass, which is intended: the game is now overcast daytime.

The gate also records `neon_px_pct` (share of strongly saturated magenta, purple, cyan or green pixels) per shot, and `green_px_pct` on its own (green signage used to read 0 percent, KINETIC Art a04, Dec 14 2026). Both are informational for now.

## How it is wired

- Source of truth: `docs/kb/gates/kinetic_gates.py` (Python standard library, Pillow only for brightness) and `docs/kb/gates/gate-pre.ps1` on the kb branch.
- PC install: `C:\Users\ethan\kinetic-refs\pipeline\gates` (`kinetic_gates.py`, `gate-pre.ps1`, `sandbox` scratch clone used for tests). Exit code 3 from `gate-pre.ps1` means the job failed the gate. Any tool error (python missing, crash) exits 0 and is logged to `gates\gate-tool-errors.log`, so a broken gate can never stall the workers.
- Failure feedback on the PC reuses the existing path: the gate writes `summary.txt` in the job's gate log folder and the drivers already paste its first 15 lines into the retry prompt.
- Mac install: `~/kinetic-gates/kinetic_gates.py`. The patched `parse_check` keeps its old name and call sites.
- The class cache (`.godot/global_script_class_cache.cfg`) is built from a scratch copy of the project, never by running `--import` in a live worktree. Godot 4.8 writes a `.uid` file next to every script it imports, which the Mac workers see as unexpected untracked changes and fail the job (this happened once on Dec 14 at 08:06 on M5 and was fixed the same hour). It is refreshed again when an error names a class_name that exists in the project but is missing from the cache.
- The merge lane is deliberately not patched. It gates commits that other workers already made, and C20 and C21 run before those commits exist.
- Backups (every patched file has one): `*.bak-dec14-gates` next to each driver and Mac worker, and `pipeline\probe-report.bak-dec14-gates.py`.
- Patched files are activated between jobs only (a watcher restarts a worker when it has no job in flight). Log: `gates\activate.log` on the PC and `~/kinetic-gates/activate.log` on each Mac.

## Run by hand

```
python kinetic_gates.py selftest
python kinetic_gates.py precommit --repo <repo> --godot <godot console exe> --log-dir <dir>
python kinetic_gates.py parse --godot <exe> --proj <repo>/godot --repo <repo>
python kinetic_gates.py neon --repo <repo> [--all]      (--all lists existing neon, the cleanup inventory)
python kinetic_gates.py bright shot1.png shot2.png
```

## Known gaps

- Only .gd files get the parse check. .tscn and .tres are only linted for neon.
- The neon lint is a text and color-literal heuristic. It cannot see colors built at runtime or baked into textures. The brightness gate's `neon_px_pct` is the backstop for that.
- Existing neon in the code base (30 fail-level lines and 42 warnings in godot-port at commit 0f4faa3) is not blocked, only new neon is. Clearing it is a cleanup job.
- The brightness gate cannot judge taste. It only proves the build is readable.
- No golden screenshot compare yet (`gate.ps1 -Screens` is opt-in and has no goldens).

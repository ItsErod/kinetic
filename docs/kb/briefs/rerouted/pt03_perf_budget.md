# Rerouted job pt03_perf_budget

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

Perf budget tooling for the 240 fps target on the RTX 5080 (Ethan, Dec 14, 2026). Add godot/scripts/debug/perf_budget.gd (class_name PerfBudget): a rolling frame time recorder (last 600 frames) with avg, p95, p99, low1_fps, a budget check (avg at most 4.17 ms, 1 percent low at least 144 fps) returning a dictionary with ok flags and the worst offender hint (draw calls, objects, primitives, texture memory from RenderingServer.get_rendering_info and Performance monitors), plus an optional on screen mini readout toggled in the debug menu (F3) that is hidden in the final HUD. Wire it so playtest_mode.gd and probe_mode.gd can call PerfBudget.snapshot(). Document the per system budget in docs (godot/README.md): total 4.17 ms, fog 0.5, reflections 0.6, bloom 0.2, lights 0.8, scripts 0.7, rest 1.3. Unit test the math. Commit message starts with pt03.
Rules for every job: GDScript for Godot 4.8 under godot/ only, one commit starting with the job id, keep the gate passing (headless script check and import), add a unit test under godot/tests/unit when it makes sense, never open the Godot editor or launch the game on the main desktop (headless commands only), automated runs must use QuietMode (no mouse capture, no focus, no warp). Never use the em dash character anywhere. Read docs/kb/05-decisions.md on the kb branch first for Ethan's decisions (Dec 13 and 14, 2026).


MERGED FROM THE LORE BOARD (Dec 14 2026, the lore job M5418 is dropped as duplicate of this one): Also store the targets as data in godot/scripts/data/perf_targets.gd (the M5418 file, that job is dropped as a duplicate of this one) and have PerfBudget read them.

--- M5418_perf_target_240 brief (from docs/kb/briefs/lore-movement-gunplay.md) ---
### M5418_perf_target_240: Perf budget target for 240 fps on the 5080

Ethan priority: P10 frame stats (lore)
Main file: `godot/scripts/data/perf_targets.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Pure data: consts TARGET_FPS_5080 := 240, FRAME_MS_5080 := 4.17, TARGET_FPS_MIN_SPEC_LOW := 90, FRAME_MS_MIN_SPEC_LOW := 11.1, and static func budget_for(preset: String) -> Dictionary returning the fps and ms per preset (ultra and high for the 5080 at 240 fps, medium about 150, low for the minimum spec at 90). Round 6 canon: 240 fps on the RTX 5080; round 20: 90 fps at minimum spec on low.


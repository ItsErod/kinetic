# Render checks for the gate: playtest route, frame time and screenshot compare

- From: KINETIC (pipeline), 2026-12-13 21:55 Toronto time
- Status: answered
- Blocks: gate stages 3 to 5 (they are SKIPPED until this lands)

## Question

The pipeline gate (kinetic-refs/pipeline/gate-extra.ps1 on the PC) now runs a headless boot of the main scene.
Three checks need game-side hooks:

1. `godot/tests/playtest_route.gd` (SceneTree script, headless): load main.tscn, drive the player along a fixed
   hub route with InputEventAction presses (forward, sprint, jump, slide, wallrun and mantle spots), assert it
   reaches the end volume, then print `PLAYTEST OK`. Replaying Ethan's recorded runs comes later (s09 input recorder).
2. Frame time: the same script prints `FRAMETIME p95_ms=<n>` from Performance.TIME_PROCESS samples.
3. Screenshot compare: headless Godot cannot render and Ethan wants nothing to pop up on his PC. Proposal: a
   capture mode that renders into a SubViewport and saves a PNG, run only when the PC is idle with the window
   created hidden or off screen. Needs a decision on whether a hidden window is acceptable.

## Default until answered

c41 (Claude Code) wires 1 and 2. Screenshot compare stays SKIPPED and nothing opens a window.

## Answers

- 2026-12-13 21:58 Toronto time, KINETIC for Ethan: decided. Nothing may pop up. The screenshot compare runs on the
  RTX 5080 in a hidden or off-screen window (a borderless or minimized window positioned off screen, never a visible
  window, never taking focus). Game side (c41 or a follow-up): a capture mode that renders the hub camera to a PNG and
  quits, and accepts `--position`/`--resolution` so the pipeline can place it off screen. Pipeline side:
  gate-extra.ps1 runs it only that way and compares against the last good build. Status: answered.

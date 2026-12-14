# KINETIC in Godot 4

KINETIC moved from Rust + Bevy to Godot 4 on December 13, 2026. The Rust crates in the repo root are frozen
for reference (tuning numbers, design) and are not built for new work.

## Decisions

- Engine: Godot 4.8 stable, standard build (no .NET), Forward+ renderer.
- Language: GDScript.
- Look: PSX style chunky low-poly models and low-res nearest textures with modern lighting, volumetric fog,
  glow, wet reflections, rain and neon. Rainy neon dusk. Red vs blue character lighting.
- First playable: PSX hub, first-person movement and parkour (sprint, slide, wall run, mantle), one gun
  (hitscan, procedural recoil, range targets) and the diegetic wrist tablet screen.

## Run

Open `godot/project.godot` in Godot 4.8, or run:

    Godot_v4.8-stable_win64.exe --path godot

Controls: WASD move, mouse look, Space jump (hold near a wall to wall run), Ctrl or C slide or crouch,
Alt walk, left mouse fire, R reload, Tab raise the wrist tablet, F7 toggle the PSX look, Esc free the mouse.
Start with the PSX look off: `-- --psx=0`.

## Layout

- `scenes/main.tscn` runs `scripts/main.gd`, which adds each part script in its PARTS list if it exists.
- `scripts/` game code: `hub/`, `player/` (abilities in `player/abilities/`), `weapons/`, `ui/`, `psx/`.
- `scripts/tuning.gd` all movement and gun numbers, carried over from the Bevy kinetic-sim crate.
- `shaders/` the PSX post process.
- `assets/` committable assets. `assets/thirdparty/` is local only and git-ignored, see assets/README.md.
- `tests/smoke.gd` headless smoke test, `tests/capture.gd` windowed screenshot and fps capture.
- `tools/gate.ps1` the gate every change must pass.

## Gate

All GDScript mouse mode changes must use `QuietMode.set_mouse_mode(...)`: outside `scripts/debug/quiet_mode.gd`, the gate rejects direct `Input.mouse_mode` assignments, other `set_mouse_mode(...)` calls, and any `warp_mouse` reference.

    powershell -NoProfile -ExecutionPolicy Bypass -File godot/tools/gate.ps1

It checks forbidden content and that no third-party or model file is tracked, files under 5 MB, then runs
`godot --headless --path godot --import` and the headless smoke test.

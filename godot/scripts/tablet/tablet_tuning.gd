extends RefCounted
## KINETIC tablet tuning numbers for the rerouted tablet jobs c50 to c57 (Duet). The briefs ask for a Tablet block in
## godot/scripts/tuning.gd; that file is shared by every branch, so the numbers live here to avoid merge conflicts
## (docs/kb/questions/20261213-2324-duet-rerouted-shared-files.md). The arm pose numbers stay in
## godot/scripts/game/anim_tuning.gd (TABLET_*), the tablet_arm part reads them there.

# --- Device (c50) ---
## Logical screen size of every tablet page (pixels).
const SCREEN_PX := Vector2i(1280, 800)
## Physical screen size of the device (metres) before the rig scales it, and the frame border around it.
const SCREEN_M := Vector2(0.16, 0.1)
const FRAME_BORDER_M := 0.012
const FRAME_DEPTH_M := 0.014
## Screen shader: emission energy (HDR boost so it reads under bloom), scanline strength and line count, and the glass
## reflection streak strength.
const SCREEN_EMISSION := 1.35
const SCREEN_SCANLINE := 0.035
const SCREEN_SCANLINES := 400.0
const SCREEN_STREAK := 0.06
## In screen cursor ring radius and line width (pixels).
const CURSOR_RADIUS := 11.0
const CURSOR_WIDTH := 2.5
## Swap point for the real model (a GLB when the Blender pipeline makes one).
const MODEL_PATH := "res://assets/models/tablet/tablet.glb"

# --- Idle motion (tablet_math curves) ---
## Breathing at 0.25 Hz and a slower two axis sway.
const BREATH_HZ := 0.25
const SWAY_HZ := 0.13

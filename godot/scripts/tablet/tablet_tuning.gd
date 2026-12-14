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

# --- Rig (c52) ---
## Raise and lower times (s), cubic ease.
const RAISE_TIME := 0.35
const LOWER_TIME := 0.25
## Camera dip while raised: pitch down (degrees), drop (metres) and a small fov pull (degrees narrower).
const DIP_PITCH_DEG := 6.0
const DIP_DROP_M := 0.02
const FOV_PULL_DEG := 3.0
## Share of the window width the raised screen fills at the default fov.
const SCREEN_WIDTH_FRACTION := 0.78
## Background blur strength while raised (0 to 1), blur radius in mips, darkening, and the CanvasLayer it draws on.
const BLUR_STRENGTH := 1.0
const BLUR_LOD := 2.5
const BLUR_DARKEN := 0.25
const BLUR_CANVAS_LAYER := 60
## Idle motion amplitudes (metres) for the placeholder arm (the Duet tablet_arm uses its own TABLET_* numbers), and the
## extra sway in the ready room.
const SWAY_AMP := 0.003
const BREATH_AMP := 0.004
const READY_ROOM_SWAY := 1.6
## Movement speed scale while the tablet is up (used by the in game tablet, c55).
const TABLET_MOVE_SCALE := 0.5

# --- Play transition (c54) ---
## Screen flash on the tablet when Play is pressed.
const PLAY_FLASH_TIME := 0.1
## Fade to black after the tablet is down, and back in once the hub is built.
const PLAY_WIPE_OUT := 0.35
const PLAY_WIPE_IN := 0.5
## Hub parts built per frame behind the LINKING bar.
const PLAY_PARTS_PER_FRAME := 4
## --autoplay waits this long in the ready room before pressing Play.
const AUTOPLAY_DELAY := 1.0

# --- Tablet tour (c56) ---
## Frames each page stays up during the --tablet-tour debug run.
const TOUR_FRAMES := 20

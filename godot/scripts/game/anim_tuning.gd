extends RefCounted
## KINETIC animation tuning: every number the Duet animation system uses (clips, blending, first-person body,
## viewmodel arms, parkour moves, third-person aim). Constants only, so it is safe to preload anywhere:
##   const AnimTuning = preload("res://scripts/game/anim_tuning.gd")
## Angles are in degrees, times in seconds, distances in meters, speeds in meters per second.
## Owner: Claude Duet (godot-duet). Logged in docs/kb/05-decisions.md (2026-12-14).

# --- State machine and blending (anim/anim_controller.gd) ---

## Every state the controller knows, in debug viewer order.
const STATES: Array[String] = ["idle", "walk", "sprint", "crouch", "slide", "jump", "fall", "land",
	"wallrun_left", "wallrun_right", "mantle", "vault", "ledge_hang", "roll", "slide_kick"]
## Cross fade into a state (seconds). States not listed use XFADE_DEFAULT.
const XFADE_DEFAULT := 0.18
const XFADE := {
	"idle": 0.25, "walk": 0.2, "sprint": 0.15, "crouch": 0.15, "slide": 0.08, "jump": 0.06, "fall": 0.2,
	"land": 0.05, "wallrun_left": 0.1, "wallrun_right": 0.1, "mantle": 0.06, "vault": 0.06, "ledge_hang": 0.1,
	"roll": 0.05, "slide_kick": 0.05,
}
## Horizontal speed that separates idle from walk, and walk from sprint.
const IDLE_SPEED := 0.4
const SPRINT_SPEED_MIN := 6.4
## Speed at which the walk, sprint and crouch cycles play at 1x (their play rate follows speed).
const WALK_CYCLE_SPEED := 4.6
const SPRINT_CYCLE_SPEED := 9.4
const CROUCH_CYCLE_SPEED := 2.6
## Play rate limits for speed driven cycles.
const CYCLE_RATE_MIN := 0.55
const CYCLE_RATE_MAX := 1.6
## Vertical speed above which an airborne body counts as still rising (jump), below which it falls.
const JUMP_RISE_SPEED := 0.5
## Time on the land clip before locomotion takes over.
const LAND_TIME := 0.22
## Fall speed (down, positive) that triggers a landing roll instead of a land (D25).
const ROLL_FALL_SPEED := 14.0
const ROLL_TIME := 0.55
## Ledge height above which a mantle plays instead of a vault (matches Tuning.MANTLE_LOW).
const VAULT_MAX_HEIGHT := 1.15

# --- Clip lengths (anim/anim_clips.gd) ---

const LEN := {
	"idle": 2.4, "walk": 1.0, "sprint": 0.66, "crouch": 1.1, "slide": 0.8, "jump": 0.35, "fall": 0.9,
	"land": 0.3, "wallrun_left": 0.56, "wallrun_right": 0.56, "mantle": 0.36, "vault": 0.36, "ledge_hang": 1.6,
	"roll": 0.55, "slide_kick": 0.45,
}
## Hips (pelvis bone) height per state at rest. Standing rest is 0.95.
const HIPS_STAND := 0.95
const HIPS_CROUCH := 0.53
const HIPS_SLIDE := 0.34
const HIPS_LAND := 0.78
## Walk and sprint leg swing (thigh forward and back) and knee bend.
const WALK_THIGH := 24.0
const WALK_KNEE := 38.0
const SPRINT_THIGH := 48.0
const SPRINT_KNEE := 92.0
const SPRINT_LEAN := 14.0
const WALK_BOB := 0.025
const SPRINT_BOB := 0.05
const IDLE_BREATH := 2.0
## Low ready carry pose for the carbine (upper arm forward, elbow bend, inward).
const CARRY_R_UPPER := Vector3(30, 0, -12)
const CARRY_R_LOWER := Vector3(78, 0, 0)
const CARRY_L_UPPER := Vector3(52, 0, 26)
const CARRY_L_LOWER := Vector3(44, 0, 0)
## Wallrun body lean toward the wall.
const WALLRUN_LEAN := 18.0

# --- First-person body (character/fp_body.gd) ---

## The local body sits this far behind the camera (meters, +Z), so looking down shows the chest, legs and feet
## out in front instead of the inside of the neck.
const FP_BODY_BACK := 0.16
## Eye point relative to the head bone (head bone space, meters).
const FP_EYE_OFFSET := Vector3(0, 0.09, -0.07)
## How far the body may move up or down to put its head at the camera. Past this the feet would leave the floor
## or sink into it, so the rest of the gap pushes the body back instead.
const FP_MAX_SHIFT_Y := 0.14
const FP_DROP_TO_BACK := 0.55
const FP_MAX_BACK := 0.6
## Sideways shift limit when the head leans (wallrun).
const FP_MAX_SHIFT_X := 0.3
## Smoothing rate for the body offset and the camera effects (per second).
const FP_SMOOTH := 14.0
## Bones that only cast shadows for the local player (head and neck hold the camera, the viewmodel arms
## replace the body's arms).
const FP_SHADOW_ONLY: Array[String] = ["Head", "Neck", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm",
	"RightLowerArm", "RightHand"]
## Camera bob amplitude per state (meters, vertical; sideways is half). Two vertical bobs per clip cycle.
const FP_BOB := {"walk": 0.022, "sprint": 0.042, "crouch": 0.012, "wallrun_left": 0.028, "wallrun_right": 0.028}
## Camera roll per state (degrees, positive rolls right), on top of the player's own wallrun roll.
const FP_TILT := {"slide": 4.0, "vault": 7.0, "mantle": -3.0, "roll": 0.0, "slide_kick": 6.0, "ledge_hang": 0.0}
## Landing dip (meters down) per m/s of fall speed, its limit and recovery rate.
const FP_LAND_DIP := 0.008
const FP_LAND_DIP_MAX := 0.12
const FP_LAND_RECOVER := 7.0

extends RefCounted
## KINETIC animation tuning: every number the Duet animation system uses (clips, blending, first-person body,
## viewmodel arms, parkour moves, third-person aim). Constants only, so it is safe to preload anywhere:
##   const AnimTuning = preload("res://scripts/game/anim_tuning.gd")
## Angles are in degrees, times in seconds, distances in meters, speeds in meters per second.
## Owner: Claude Duet (godot-duet). Logged in docs/kb/05-decisions.md (2026-12-13 9:45 PM ET).
## Values that tuning.gd already has are read from it, so the two never drift.

const Tuning = preload("res://scripts/tuning.gd")

# --- Body visual layers (docs/kb/05-decisions.md, body attach and layers) ---

## Layer numbers as in the Godot editor (1 based). Only the player camera sees the first person body; every camera
## except the player camera sees third person bodies.
const BODY_LAYER_FIRST_PERSON := 19
const BODY_LAYER_THIRD_PERSON := 20

# --- State machine and blending (game/anim_controller.gd) ---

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
const WALK_CYCLE_SPEED := Tuning.WALK_SPEED
const SPRINT_CYCLE_SPEED := Tuning.SPRINT_SPEED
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
## Ledge height above which a mantle plays instead of a vault.
const VAULT_MAX_HEIGHT := Tuning.MANTLE_LOW

# --- Clip lengths (game/anim_clips.gd) ---

const LEN := {
	"idle": 2.4, "walk": 1.0, "sprint": 0.66, "crouch": 1.1, "slide": 0.8, "jump": 0.35, "fall": 0.9,
	"land": 0.3, "wallrun_left": 0.56, "wallrun_right": 0.56, "mantle": 0.36, "vault": 0.36, "ledge_hang": 1.6,
	"roll": 0.55, "slide_kick": 0.45,
}
## Hips (pelvis bone) height per state at rest. Standing rest is 0.9 (eye at 1.6, like player.gd).
const HIPS_STAND := 0.9
const HIPS_CROUCH := 0.5
const HIPS_SLIDE := 0.32
const HIPS_LAND := 0.74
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

# --- First-person body (game/fp_body.gd) ---

## The local body sits this far behind the camera (meters, +Z), so looking down shows the chest, legs and feet
## out in front instead of the inside of the neck.
const FP_BODY_BACK := 0.16
## Eye point relative to the head bone (head bone space, meters).
const FP_EYE_OFFSET := Vector3(0, 0.06, -0.07)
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

# --- Viewmodel arms and carbine (game/viewmodel_arms.gd), camera space, meters and degrees ---

## Hip fire rig position and the distance from the eye to the sight when aiming down sights.
const VM_HIP_POS := Vector3(0.16, -0.17, -0.3)
const VM_ADS_EYE_DIST := 0.2
## Seconds to go fully in or out of ADS.
const VM_ADS_TIME := 0.14
## Shoulders (camera space) and arm bone lengths for the two-bone arm solve.
const VM_SHOULDER_R := Vector3(0.2, -0.3, 0.1)
const VM_SHOULDER_L := Vector3(-0.1, -0.28, -0.04)
const VM_UPPER_LEN := 0.38
const VM_FORE_LEN := 0.36
## Share of the carbine's move away from VM_HIP_POS that the shoulders follow, so the arms keep reaching when the
## gun (or the gun's socket) moves for aim or recoil. A target still out of reach pulls the shoulder along.
const VM_SHOULDER_FOLLOW := 0.6
## Elbow pole directions (camera space): elbows hang down and out.
const VM_POLE_R := Vector3(1.0, -1.4, 0.4)
const VM_POLE_L := Vector3(-1.0, -1.4, 0.1)
## Sprint pose: offset and rotation (muzzle down and in), blend time, and bob.
const VM_SPRINT_POS := Vector3(-0.05, -0.05, 0.05)
const VM_SPRINT_ROT := Vector3(-24.0, 32.0, 18.0)
const VM_SPRINT_BLEND := 0.18
const VM_SPRINT_BOB := Vector2(0.014, 0.01)
## Slide cant: roll and drop. The support hand stays on the handguard (it follows the gun).
const VM_SLIDE_ROLL := -22.0
const VM_SLIDE_DROP := 0.03
const VM_SLIDE_BLEND := 0.1
## Idle breathing sway (meters, per axis) and rate (radians per second).
const VM_BREATH := Vector2(0.0018, 0.0024)
const VM_BREATH_RATE := 1.4
## Walk bob (meters) per m/s of speed, capped.
const VM_WALK_BOB := 0.0016
const VM_WALK_BOB_MAX := 0.012
## Look sway: degrees of lag per radian of look change, limit and return rate.
const VM_LOOK_SWAY := 9.0
const VM_LOOK_SWAY_MAX := 4.0
const VM_LOOK_SWAY_RETURN := 10.0
## ADS keeps this share of sway, bob and recoil.
const VM_ADS_SWAY_SCALE := 0.15
const VM_ADS_RECOIL_SCALE := 0.55
## Recoil per shot (tight and snappy): peak push back (meters), peak pitch up, random roll and yaw (degrees), and a
## stiff spring that settles inside a few shots at 720 RPM.
const VM_KICK_BACK := 0.032
const VM_KICK_PITCH := 3.2
const VM_KICK_ROLL := 1.2
const VM_KICK_YAW := 0.6
const VM_RECOIL_STIFF := 900.0
const VM_RECOIL_DAMP := 52.0
const VM_FLASH_TIME := 0.05
const VM_FLASH_ENERGY := 6.0
## Reload (falls back to this when the gun does not report a reload time), equip and inspect.
const VM_RELOAD_TIME := Tuning.GUN_RELOAD
const VM_RELOAD_TILT := Vector3(10.0, 0.0, 26.0)
const VM_EQUIP_TIME := 0.42
const VM_EQUIP_DROP := 0.26
const VM_EQUIP_PITCH := -40.0
const VM_INSPECT_TIME := 2.6
const VM_INSPECT_ROT := Vector3(8.0, 48.0, 34.0)
const VM_INSPECT_POS := Vector3(-0.06, 0.03, 0.06)
## Empty reload: extra time and the bolt release slap near the end (normalized reload time).
const VM_EMPTY_RELOAD_EXTRA := 0.35
const VM_BOLT_SLAP_AT := 0.88
## Field of view change while aiming (degrees, negative zooms in). Only used when the gun does not report its own
## aim (aim_amount or ads), since a gun that aims also zooms.
const VM_ADS_FOV := -12.0

# --- Parkour clips and procedural layer (game/anim_clips_parkour.gd, game/anim_parkour.gd, D25) ---

## Landing impact scaling: fall speeds (m/s) at which the extra landing squash starts and is full.
const PK_LAND_SOFT := 6.0
const PK_LAND_HARD := 13.0
## Extra pelvis drop (m), knee bend and forward spine lean (deg) at a full impact, and how long it lasts (s).
const PK_LAND_DROP := 0.14
const PK_LAND_KNEE := 34.0
const PK_LAND_SPINE := 14.0
const PK_IMPACT_TIME := 0.32
## Wall run: extra lean toward the wall at full speed (deg), reached between these speeds (m/s).
const PK_WALLRUN_EXTRA_LEAN := 10.0
const PK_WALLRUN_SPEED_LO := Tuning.WALK_SPEED
const PK_WALLRUN_SPEED_HI := Tuning.SPRINT_SPEED
## Head counter roll on a wall run (fraction of the total lean), so the eyes stay closer to level.
const PK_WALLRUN_HEAD := 0.6
## Falling: arms lift out for balance (deg) as air_time reaches PK_AIR_ARMS_TIME (s).
const PK_AIR_ARMS := 34.0
const PK_AIR_ARMS_TIME := 0.8
## Hand plants: default ledge and obstacle heights (m above the feet) when the inputs carry no mantle_height,
## how far in front of the body the hands land (m), half the gap between the hands (m) and the IK blend in and out
## (fraction of mantle_t).
const PK_MANTLE_HEIGHT := (Tuning.MANTLE_LOW + Tuning.MANTLE_HIGH) * 0.5
const PK_VAULT_HEIGHT := Tuning.MANTLE_LOW * 0.8
const PK_PLANT_FORWARD := 0.34
const PK_PLANT_WIDTH := 0.2
const PK_PLANT_BLEND := 0.15
## Elbow pole direction for planted arms (body space, x is mirrored for the left arm): elbows point out and back.
const PK_ELBOW_POLE := Vector3(0.6, -0.2, 0.8)
## Roll clip: how far the pelvis drops (m) and the tuck angles (deg).
const PK_ROLL_HIPS := 0.36
const PK_ROLL_TUCK := 120.0
## Slide kick: lead leg extension (thigh deg relative to the reclined pelvis) and the chest crunch (deg).
const PK_KICK_THIGH := 78.0
const PK_KICK_CRUNCH := 18.0

# --- Third person upper body (game/anim_aim.gd, D26) ---

## How look pitch spreads over the spine chain (fractions add up to 1, so the head ends at the full pitch).
const AIM_PITCH_SPREAD := {"Spine": 0.2, "Chest": 0.35, "Neck": 0.15, "Head": 0.3}
## Pitch limits (degrees) the body follows; the rest is left to the eyes.
const AIM_PITCH_MAX := 70.0
## Raising the carbine from low ready to the shoulder while aiming (degrees added at aim_amount 1).
const AIM_RAISE_R_UPPER := Vector3(28.0, 0.0, 6.0)
const AIM_RAISE_R_LOWER := Vector3(-18.0, 0.0, 0.0)
const AIM_RAISE_L_UPPER := Vector3(22.0, 0.0, -4.0)
const AIM_HEAD_CANT := 6.0
## Fire kick on the chest (degrees back) and how fast it settles (1/s).
const AIM_FIRE_KICK := 2.6
const AIM_FIRE_RECOVER := 14.0
## Lean into turns: degrees of chest roll per radian per second of turn_rate, capped.
const AIM_TURN_LEAN := 3.0
const AIM_TURN_LEAN_MAX := 10.0
## Reload: the support arm drops toward the mag well (degrees on the left upper arm at the deepest point).
const AIM_RELOAD_L_UPPER := Vector3(-30.0, 0.0, 10.0)
## States where the parkour clip owns the upper body, so aiming fades out.
const AIM_SUPPRESS: Array[String] = ["slide", "mantle", "vault", "ledge_hang", "roll", "slide_kick", "wallrun_left",
	"wallrun_right"]
const AIM_FADE := 10.0

# --- Anim debug viewer (game/anim_debug_viewer.gd, D27) ---

## Key that opens the viewer (logged in docs/kb/02-architecture.md, function keys).
const VIEWER_KEY := KEY_F12
## Where the test soldier stands: this far in front of the player, or at VIEWER_FALLBACK_POS with no player.
const VIEWER_STAGE_DISTANCE := 3.0
const VIEWER_FALLBACK_POS := Vector3(0.0, 0.0, -3.0)
## Orbit camera: start distance, limits, aim height on the soldier, degrees per pixel of drag.
const VIEWER_CAM_DISTANCE := 3.2
const VIEWER_CAM_MIN := 1.0
const VIEWER_CAM_MAX := 8.0
const VIEWER_CAM_HEIGHT := 1.05
const VIEWER_CAM_DRAG := 0.3
const VIEWER_ZOOM_STEP := 0.25
## Skeleton overlay colours: bones, joints.
const VIEWER_BONE_COLOR := Color(0.2, 1.0, 0.6)
const VIEWER_JOINT_COLOR := Color(1.0, 0.85, 0.2)
const VIEWER_JOINT_SIZE := 0.025

# --- Wrist tablet arm (game/tablet_arm.gd, D37, inbox M2, docs/kb/briefs/tablet.md) ---

## Raise and lower times (s), cubic ease.
const TABLET_RAISE_TIME := 0.35
const TABLET_LOWER_TIME := 0.25
## Raised: the WristSocket (centre of the tablet back plate) sits on the camera forward axis this far away, screen facing
## the camera (camera space, +Z toward the viewer).
const TABLET_RAISED_DISTANCE := 0.4
## Target share of the window width the screen fills when raised, and the camera fov and aspect it is measured at.
const TABLET_SCREEN_FRACTION := 0.78
const TABLET_FRAME_FOV := 75.0
const TABLET_FRAME_ASPECT := 16.0 / 9.0
## How the tablet sits on the forearm: elbow to wrist direction in socket space (wrist to the right, a little away
## and a little up, so the elbow comes in low and near like a soldier checking a wrist computer), how far from the elbow the back plate
## centre sits along the forearm, and how far it stands off the forearm axis (over the forearm guard).
const TABLET_FOREARM_DIR := Vector3(0.82, 0.18, -0.56)
const TABLET_SOCKET_ALONG := 0.15
const TABLET_SOCKET_DEPTH := 0.052
## Hand at the wrist: slight bend down and a curl toward the thumb (degrees, hand bone local).
const TABLET_HAND_BEND := Vector3(-12.0, 0.0, 8.0)
## Upper arm length of the shared skeleton (LeftLowerArm offset); the shoulder anchor slides along the arm so the elbow
## always lands where the socket needs it (the rest of the body is hidden).
const TABLET_UPPER_ARM := 0.28
## Idle sway and breathing at strength 1: breathing 0.25 Hz, sway (m, degrees, Hz). Ready room sway is stronger.
const TABLET_BREATH_HZ := 0.25
const TABLET_BREATH_AMP := 0.004
const TABLET_SWAY_AMP := 0.003
const TABLET_SWAY_ROT := 0.6
const TABLET_SWAY_HZ := 0.13
const TABLET_READY_ROOM_SWAY := 1.6
## Below this raise the arm is hidden (it is at the hip, out of view).
const TABLET_HIDE_BELOW := 0.02
## Viewmodel segments (game/viewmodel_arms.gd segments keys) hidden while the tablet arm is up, so there are not two
## left arms. Change to the r_ keys to hide the right arm instead (see docs/kb/questions, tablet arm).
const TABLET_HIDE_VIEWMODEL: Array[String] = ["l_upper", "l_fore", "l_hand"]
## Raised wrist device (D97, bot answer Dec 13, 10:58 PM ET): the real size device sits low and left in camera space,
## screen turned toward the eye, so it never covers the hologram that settles on the camera axis.
const TABLET_WRIST_RAISED_POS := Vector3(-0.11, -0.17, -0.33)
## Extra roll of the raised wrist (degrees, about the screen normal), a natural forearm twist.
const TABLET_WRIST_ROLL := 10.0
## The hologram starts unfolding out of the wrist device at this raise and settles on the axis at 1.
const TABLET_HOLO_UNFOLD_START := 0.35
## Hologram aspect (the 1280 x 800 tablet viewport) and the most of the view height it may cover (ultrawide cap).
const TABLET_HOLO_ASPECT := 1280.0 / 800.0
const TABLET_HOLO_MAX_HEIGHT := 0.9


# --- Material shading (D39 fp_shading.gd, D40 soldier_shading.gd, presets in duet_materials.gd) ---

## Visual layer the first person viewmodel (arms and weapon) moves to; Claude renders it with a narrower fov.
const SHADE_VM_LAYER := 18
## Group of the camera that draws the viewmodel layer on top. While it exists the wall lowering below is off.
const SHADE_VM_CAMERA_GROUP := "viewmodel_camera"
## Faint team rim on the viewmodel sleeves, gloves and arm guards (0 turns it off).
const SHADE_VM_RIM := 0.12
## Without a viewmodel camera the weapon lowers near walls instead of clipping into them: full lowering when the
## wall is SHADE_WALL_NEAR metres ahead of the camera, none past SHADE_WALL_FAR.
const SHADE_WALL_NEAR := 0.35
const SHADE_WALL_FAR := 0.8
## Lowered weapon pose at full wall amount: pitch down (degrees) and pull back toward the camera (metres).
const SHADE_WALL_PITCH := 38.0
const SHADE_WALL_BACK := 0.06
## How fast the wall amount follows (per second, exponential).
const SHADE_WALL_SPEED := 10.0
## Faint team rim on third person soldiers (armor and fabric), so a matte black soldier still reads red or blue.
const SHADE_SOLDIER_RIM := 0.22
## Damage flash on third person soldiers: a short warm white glow on armor and fabric plus a brighter rim.
const SHADE_FLASH_TIME := 0.14
const SHADE_FLASH_ENERGY := 1.4
const SHADE_FLASH_COLOR := Color(1.0, 0.92, 0.88)
const SHADE_FLASH_RIM := 0.85
## Soldier body material keys that take the rim and the flash.
const SHADE_SOLDIER_RIM_KEYS: Array[String] = ["armor", "dark", "fabric"]

# --- Hit reactions and deaths (D29 anim_reactions.gd) ---

## Damage that makes a strength 1 flinch (strength = damage / this, clamped to REACT_STRENGTH_MAX).
const REACT_DAMAGE_FULL := 35.0
const REACT_STRENGTH_MAX := 2.0
## Flinch: degrees at strength 1, rise time and total time (it is back to zero after REACT_HIT_TIME).
const REACT_HIT_DEG := 16.0
const REACT_HIT_RISE := 0.04
const REACT_HIT_TIME := 0.25
## How a flinch spreads from the hit bone to its parents.
const REACT_SPREAD := {
	"Head": {"Head": 1.0, "Neck": 0.5, "Chest": 0.15},
	"Neck": {"Neck": 1.0, "Chest": 0.3},
	"Chest": {"Chest": 1.0, "Spine": 0.5, "Neck": -0.3},
	"Spine": {"Spine": 1.0, "Chest": 0.4},
	"Hips": {"Hips": 0.5, "Spine": 0.6},
	"LeftUpperArm": {"LeftUpperArm": 1.4, "LeftShoulder": 0.6, "Chest": 0.2},
	"LeftLowerArm": {"LeftLowerArm": 1.4, "LeftUpperArm": 0.6},
	"RightUpperArm": {"RightUpperArm": 1.4, "RightShoulder": 0.6, "Chest": 0.2},
	"RightLowerArm": {"RightLowerArm": 1.4, "RightUpperArm": 0.6},
	"LeftUpperLeg": {"LeftUpperLeg": 0.9, "Hips": 0.3},
	"LeftLowerLeg": {"LeftLowerLeg": 1.2, "LeftUpperLeg": 0.4},
	"RightUpperLeg": {"RightUpperLeg": 0.9, "Hips": 0.3},
	"RightLowerLeg": {"RightLowerLeg": 1.2, "RightUpperLeg": 0.4},
}
## A hit this strong or stronger also staggers: the hips step back and the spine folds, for REACT_STAGGER_TIME.
const REACT_STAGGER_MIN := 1.2
const REACT_STAGGER_TIME := 0.45
const REACT_STAGGER_BACK := 0.12
const REACT_STAGGER_DEG := 14.0
## Deaths: time to reach the rest pose, then how long the body lies before the nanobot disassembly (D32) takes it.
const REACT_DEATH_TIME := 0.9
const REACT_FADE_DELAY := 2.0
## Speed above which a death while sliding is a slide to stop instead of a fall.
const REACT_SLIDE_SPEED := 3.0
## Rest poses: hips height and travel (body space, metres) and bone rotations (degrees, euler XYZ).
const REACT_DEATH_POSES := {
	"fall_back": {"hips": Vector3(0, 0.16, 0.55), "Hips": Vector3(84, 0, 0), "Spine": Vector3(4, 0, 0),
		"Head": Vector3(-10, 25, 0), "LeftUpperArm": Vector3(10, 0, -55), "RightUpperArm": Vector3(10, 0, 60),
		"LeftLowerArm": Vector3(-20, 0, 0), "RightLowerArm": Vector3(-35, 0, 0),
		"LeftUpperLeg": Vector3(-12, 0, -6), "RightUpperLeg": Vector3(-30, 0, 8),
		"LeftLowerLeg": Vector3(10, 0, 0), "RightLowerLeg": Vector3(45, 0, 0)},
	"fall_forward": {"hips": Vector3(0, 0.17, -0.6), "Hips": Vector3(-86, 0, 0), "Spine": Vector3(-4, 0, 0),
		"Head": Vector3(15, -30, 0), "LeftUpperArm": Vector3(-30, 0, -35), "RightUpperArm": Vector3(-70, 0, 25),
		"LeftLowerArm": Vector3(-40, 0, 0), "RightLowerArm": Vector3(-20, 0, 0),
		"LeftUpperLeg": Vector3(8, 0, -5), "RightUpperLeg": Vector3(20, 0, 6),
		"LeftLowerLeg": Vector3(25, 0, 0), "RightLowerLeg": Vector3(5, 0, 0)},
	"side_left": {"hips": Vector3(-0.5, 0.2, 0), "Hips": Vector3(0, 0, 82), "Spine": Vector3(0, 0, 6),
		"Head": Vector3(0, 0, 15), "LeftUpperArm": Vector3(-60, 0, -20), "RightUpperArm": Vector3(30, 0, 35),
		"LeftLowerArm": Vector3(-30, 0, 0), "RightLowerArm": Vector3(-50, 0, 0),
		"LeftUpperLeg": Vector3(-30, 0, 0), "RightUpperLeg": Vector3(-55, 0, 0),
		"LeftLowerLeg": Vector3(40, 0, 0), "RightLowerLeg": Vector3(70, 0, 0)},
	"side_right": {"hips": Vector3(0.5, 0.2, 0), "Hips": Vector3(0, 0, -82), "Spine": Vector3(0, 0, -6),
		"Head": Vector3(0, 0, -15), "LeftUpperArm": Vector3(30, 0, -35), "RightUpperArm": Vector3(-60, 0, 20),
		"LeftLowerArm": Vector3(-50, 0, 0), "RightLowerArm": Vector3(-30, 0, 0),
		"LeftUpperLeg": Vector3(-55, 0, 0), "RightUpperLeg": Vector3(-30, 0, 0),
		"LeftLowerLeg": Vector3(70, 0, 0), "RightLowerLeg": Vector3(40, 0, 0)},
	"slide_stop": {"hips": Vector3(0, 0.2, 0.35), "Hips": Vector3(70, 0, 0), "Spine": Vector3(10, 0, 0),
		"Head": Vector3(-20, 10, 0), "LeftUpperArm": Vector3(20, 0, -40), "RightUpperArm": Vector3(20, 0, 45),
		"LeftUpperLeg": Vector3(-70, 0, -4), "RightUpperLeg": Vector3(-60, 0, 4),
		"LeftLowerLeg": Vector3(15, 0, 0), "RightLowerLeg": Vector3(40, 0, 0)},
}

# --- Animation events (D30 anim_events.gd) ---

## Clip markers: state -> [[normalized time, event]]. Footsteps land where the clips plant each foot.
const EVENT_MARKERS := {
	"walk": [[0.0, "footstep_l"], [0.5, "footstep_r"]],
	"sprint": [[0.0, "footstep_l"], [0.5, "footstep_r"]],
	"crouch": [[0.0, "footstep_l"], [0.5, "footstep_r"]],
	"wallrun_left": [[0.0, "footstep_l"], [0.5, "footstep_r"]],
	"wallrun_right": [[0.0, "footstep_l"], [0.5, "footstep_r"]],
}
## Footstep strength: speed / EVENT_STEP_FULL_SPEED, clamped, times the state factor.
const EVENT_STEP_FULL_SPEED := 7.0
const EVENT_STEP_MIN := 0.25
const EVENT_STEP_STATE := {"crouch": 0.4, "walk": 0.8, "sprint": 1.15, "wallrun_left": 1.0, "wallrun_right": 1.0}
## Landing: strength = fall speed / this (clamped 0.2 to 1.5). States counted as airborne.
const EVENT_LAND_FULL_SPEED := 9.0
const EVENT_AIR_STATES: Array[String] = ["jump", "fall"]
## Third person reloads (no clip markers yet): times as fractions of the reload length.
const EVENT_RELOAD_TIME := 2.1
const EVENT_RELOAD_MARKS := {"reload_mag_out": 0.28, "reload_mag_in": 0.68, "reload_bolt": 0.88}
## Surface: downward ray length, the default, and the groups or meta values a floor can carry.
const EVENT_SURFACE_RAY := 1.5
const EVENT_SURFACE_DEFAULT := "concrete"
const EVENT_SURFACES: Array[String] = ["concrete", "metal", "grate", "glass", "wood", "water", "dirt", "rubber"]
## Shell eject point in the viewmodel rig (metres) and the side it flies to.
const EVENT_EJECT_OFFSET := Vector3(0.035, 0.045, -0.08)

# --- Third person weapons (D31 weapon_models.gd) ---

## Weapon in the right hand bone (RightHandPart): weapon -Z (barrel) along the fingers (hand -Y), weapon +Y (top)
## toward the thumb (hand +X), and the weapon's GripRight marker at this point in hand space (palm centre).
const WEAPON_HAND_BASIS := Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))
const WEAPON_HAND_GRIP := Vector3(0.0, -0.07, -0.012)
## Most triangles any one third person weapon may have (docs/kb/modeling-reference.md: under 5k unless hero).
const WEAPON_TRI_MAX := 5000

# Viewmodel render pass (rerouted job c95, game/viewmodel_camera.gd).
## Canvas layer of the viewmodel overlay: below the HUD (0 and up), above the 3D world.
const VM_OVERLAY_CANVAS_LAYER := -1
## Overlay camera fov (degrees), near and far planes (metres). The near plane is small so nothing clips at the barrel.
const VM_OVERLAY_FOV := 55.0
const VM_OVERLAY_NEAR := 0.01
const VM_OVERLAY_FAR := 10.0
## Range of the viewmodel muzzle flash light (metres). Its time and energy are VM_FLASH_TIME and VM_FLASH_ENERGY.
const VM_FLASH_RANGE := 6.0

# --- Body assembly (D32 body_assembly.gd) ---
## Seconds: assemble (wire outline fills to solid), disassemble, bot spawn in, and the two halves of a loadout swap.
const ASSEMBLY_TIME := 1.5
const DISASSEMBLY_TIME := 1.0
const ASSEMBLY_SPAWN_TIME := 1.2
const ASSEMBLY_SWAP_OUT := 0.4
const ASSEMBLY_SWAP_IN := 0.6
## Wire lines per metre, their width as a fraction of a cell, the bright band at the fill line (metres) and the glow.
const ASSEMBLY_WIRE_DENSITY := 18.0
const ASSEMBLY_WIRE_WIDTH := 0.06
const ASSEMBLY_BAND := 0.04
const ASSEMBLY_GLOW := 3.0
const ASSEMBLY_COLOR := Color(0.35, 0.95, 1.0)
## Play the D15 nanobot particles alongside (particles only, the material does the reveal).
const ASSEMBLY_PARTICLES := true

# --- Ledge hang layer (D33 anim_ledge.gd) ---
## Hands on the ledge in skeleton space (origin at the feet, facing -Z): height, half spread and distance ahead.
const LEDGE_HAND_Y := 1.88
const LEDGE_HAND_SPREAD := 0.24
const LEDGE_HAND_Z := -0.22
## Hanging swing: hips pitch (degrees) and its period (seconds).
const LEDGE_SWING_DEG := 4.0
const LEDGE_SWING_PERIOD := 2.4
## Shimmy: metres per hand over hand cycle, cycles per second at full ledge_dir, hand lift, hips sway (degrees).
const LEDGE_SHIMMY_STEP := 0.3
const LEDGE_SHIMMY_RATE := 1.6
const LEDGE_SHIMMY_LIFT := 0.06
const LEDGE_SHIMMY_SWAY_DEG := 5.0
## Pull up: hips rise and move toward the wall by ledge_pull; knees come up past LEDGE_PULL_KNEES.
const LEDGE_PULL_RISE := 0.6
const LEDGE_PULL_FORWARD := 0.18
const LEDGE_PULL_KNEES := 0.5
const LEDGE_PULL_KNEE_DEG := 70.0
## Seconds for the hang to blend in, and for the drop (letting go) to blend out.
const LEDGE_BLEND_IN := 0.12
const LEDGE_DROP_TIME := 0.25
## One handed shooting: the right hand leaves the ledge and points here (skeleton space, added to the pull rise).
const LEDGE_AIM_TARGET := Vector3(0.12, 1.5, -0.7)

# --- Animation level of detail (D34 anim_lod.gd) ---
## Distances (metres from the player camera) at full LOD scale: full rate with IK inside LOD_NEAR, half rate without
## IK up to LOD_FAR, a quarter rate and the plain clip pose (no procedural layers) beyond.
const LOD_NEAR := 15.0
const LOD_FAR := 40.0
const LOD_MID_DIVISOR := 2
const LOD_FAR_DIVISOR := 4
## Soldiers outside the camera view update at this rate (Hz).
const LOD_HIDDEN_HZ := 5.0
## Frame budget for all soldier animation updates (ms), the frames averaged, and how the distances shrink when over
## budget (times LOD_SCALE_STEP per check, down to LOD_SCALE_MIN) and grow back when under 70 percent of it.
const LOD_BUDGET_MS := 1.5
const LOD_COST_WINDOW := 30
const LOD_SCALE_STEP := 0.9
const LOD_SCALE_MIN := 0.4

# D35 soldier team effects (game/soldier_team_fx.gd).
## Team colours used when no team_manager node is running (same hex as team_manager.gd).
const FX_RED := Color("#ff2a3a")
const FX_BLUE := Color("#2a7bff")
const FX_NONE := Color(0.75, 0.82, 0.9)
## Hit flash: white fading to the team colour over FX_FLASH_TIME, with this much extra emission energy at the start.
const FX_FLASH_TIME := 0.12
const FX_FLASH_BOOST := 4.0
## Team fresnel rim on the strips and visor (soldier_shading puts 0.22 on the armor; this reads stronger at speed).
const FX_RIM := 0.6
## Faint team light on the nearest soldiers only.
const FX_LIGHT_MAX := 6
const FX_LIGHT_RANGE := 3.0
const FX_LIGHT_ENERGY := 0.35
const FX_LIGHT_HEIGHT := 1.2
const FX_LIGHT_INTERVAL := 0.2
## Death: glow goes grey over FX_DEAD_DIM, then after FX_FADE_DELAY (the death animation) the body fades over FX_FADE_TIME.
const FX_DEAD_COLOR := Color(0.32, 0.33, 0.34)
const FX_DEAD_ENERGY := 0.15
const FX_DEAD_DIM := 0.4
const FX_FADE_DELAY := 0.9
const FX_FADE_TIME := 0.6
## How often the effect checks whether soldier_shading rewrote the strip or visor (then it puts its rim back).
const FX_RECHECK := 0.25

# D36 killer follow camera (game/spectator_cam.gd).
## How long the camera follows the killer before handing back (it also hands back early when the player respawns).
const SPECT_TIME := 3.0
## Over the shoulder offset in the killer's space: +X is its right, +Y up, +Z behind it (soldiers face -Z).
const SPECT_OFFSET := Vector3(0.65, 1.95, 2.8)
## Where the camera looks: this high on the killer, this far ahead of it.
const SPECT_LOOK_HEIGHT := 1.45
const SPECT_LOOK_AHEAD := 4.0
## Spring stiffness (critically damped). Higher follows tighter: the lag behind a runner is about speed x 2 / sqrt(k),
## so 120 trails a 3 m/s jog by 0.55 m and an 8 m/s sprint by 1.5 m.
const SPECT_SPRING := 120.0
const SPECT_FOV := 70.0
## Callsign label above the killer.
const SPECT_LABEL_HEIGHT := 2.25
const SPECT_LABEL_SIZE := 48
const SPECT_LABEL_PIXEL := 0.0035
## How often new game_events emitters are looked for.
const SPECT_HOOK_INTERVAL := 0.5

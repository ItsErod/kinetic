extends RefCounted
## KINETIC code-built animation clips for the soldier body (character/soldier_body.gd).
## Every clip keys all 19 humanoid bones (rotation tracks) plus the Hips position, on track paths
## "Skeleton3D:<Bone>" relative to the body node, so any clip blends cleanly with any other.
## Usage: const AnimClips = preload("res://scripts/anim/anim_clips.gd"); var lib := AnimClips.build_library()
## Poses are Dictionaries: bone name -> Vector3 rotation in degrees (Godot YXZ euler), plus optional "hips_y"
## (pelvis height) and "hips_off" (pelvis offset Vector3). Conventions: the body faces -Z, +X rotation swings a
## hanging limb forward, a negative X rotation on a lower leg bends the knee, a negative X on the spine leans forward.
## Numbers live in game/anim_tuning.gd.

const AnimTuning = preload("res://scripts/game/anim_tuning.gd")
const SoldierBody = preload("res://scripts/character/soldier_body.gd")

## States whose clips loop.
const LOOPING: Array[String] = ["idle", "walk", "sprint", "crouch", "slide", "fall", "wallrun_left", "wallrun_right",
	"ledge_hang"]


static func track_path(bone: String) -> NodePath:
	return NodePath("Skeleton3D:" + bone)


## Builds one clip. keys is an Array of [time, pose]. Missing bones in a pose sit at rest.
static func make_clip(length: float, loop: bool, keys: Array) -> Animation:
	var anim := Animation.new()
	anim.length = length
	anim.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var interp := Animation.INTERPOLATION_CUBIC if loop else Animation.INTERPOLATION_LINEAR
	for bone in SoldierBody.bone_names():
		var tr := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(tr, track_path(bone))
		anim.track_set_interpolation_type(tr, interp)
		for k in keys:
			var pose: Dictionary = k[1]
			var deg: Vector3 = pose.get(bone, Vector3.ZERO)
			anim.rotation_track_insert_key(tr, float(k[0]), Quaternion.from_euler(deg * (PI / 180.0)))
	var hp := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(hp, track_path("Hips"))
	anim.track_set_interpolation_type(hp, interp)
	for k in keys:
		var pose: Dictionary = k[1]
		var off: Vector3 = pose.get("hips_off", Vector3.ZERO)
		anim.position_track_insert_key(hp, float(k[0]), Vector3(off.x, float(pose.get("hips_y", AnimTuning.HIPS_STAND)), off.z))
	return anim


## Swaps Left and Right bones and mirrors rotations across the body's YZ plane.
static func mirror(pose: Dictionary) -> Dictionary:
	var out := {}
	for key in pose:
		var k := str(key)
		var v = pose[key]
		var mk := k
		if k.begins_with("Left"):
			mk = "Right" + k.substr(4)
		elif k.begins_with("Right"):
			mk = "Left" + k.substr(5)
		if v is Vector3:
			var r: Vector3 = v
			out[mk] = Vector3(r.x, -r.y, -r.z) if k != "hips_off" else Vector3(-r.x, r.y, r.z)
		else:
			out[mk] = v
	return out


## Merges poses left to right; later values win, Vector3 rotations listed in add are summed onto base.
static func merge(base: Dictionary, over: Dictionary, add: Dictionary = {}) -> Dictionary:
	var out := base.duplicate()
	for k in over:
		out[k] = over[k]
	for k in add:
		var cur = out.get(k, Vector3.ZERO)
		if cur is Vector3 and add[k] is Vector3:
			out[k] = (cur as Vector3) + (add[k] as Vector3)
		else:
			out[k] = add[k]
	return out


## Low ready carbine carry for the arms.
static func carry() -> Dictionary:
	return {
		"RightUpperArm": AnimTuning.CARRY_R_UPPER, "RightLowerArm": AnimTuning.CARRY_R_LOWER,
		"LeftUpperArm": AnimTuning.CARRY_L_UPPER, "LeftLowerArm": AnimTuning.CARRY_L_LOWER,
		"RightHand": Vector3(-10, 0, 0), "LeftHand": Vector3(-20, 0, 0),
	}


## A leg pose: thigh swing (deg, + forward) and knee bend (deg, positive bends). The foot stays roughly flat.
static func leg(side: String, thigh: float, knee: float) -> Dictionary:
	return {
		side + "UpperLeg": Vector3(thigh, 0, 0),
		side + "LowerLeg": Vector3(-knee, 0, 0),
		side + "Foot": Vector3(-(thigh - knee) * 0.85, 0, 0),
	}


## A four key run or walk cycle: right contact, passing, left contact, passing.
static func cycle_keys(length: float, thigh: float, knee: float, lean: float, bob: float, hips_y: float,
		upper: Dictionary) -> Array:
	var contact := merge(upper, merge(leg("Right", thigh, knee * 0.15), leg("Left", -thigh * 0.75, knee * 0.55)))
	contact["Spine"] = Vector3(-lean, 4.0, 0)
	contact["Chest"] = Vector3(0, -6.0, 0)
	contact["hips_y"] = hips_y - bob
	var passing := merge(upper, merge(leg("Right", -thigh * 0.1, knee * 0.2), leg("Left", thigh * 0.45, knee)))
	passing["Spine"] = Vector3(-lean, 0, 0)
	passing["hips_y"] = hips_y + bob
	return [[0.0, contact], [length * 0.25, passing], [length * 0.5, mirror(contact)], [length * 0.75, mirror(passing)]]


static func stand() -> Dictionary:
	return merge(carry(), {"hips_y": AnimTuning.HIPS_STAND})


static func clip_idle() -> Animation:
	var l: float = AnimTuning.LEN["idle"]
	var a := merge(stand(), {"Chest": Vector3(0, 0, 0), "LeftUpperLeg": Vector3(0, 0, -3), "RightUpperLeg": Vector3(0, 0, 3)})
	var b := merge(a, {"Chest": Vector3(-AnimTuning.IDLE_BREATH, 0, 0), "Head": Vector3(AnimTuning.IDLE_BREATH * 0.5, 0, 0),
		"hips_y": AnimTuning.HIPS_STAND - 0.006})
	return make_clip(l, true, [[0.0, a], [l * 0.5, b]])


static func clip_walk() -> Animation:
	var l: float = AnimTuning.LEN["walk"]
	return make_clip(l, true, cycle_keys(l, AnimTuning.WALK_THIGH, AnimTuning.WALK_KNEE, 4.0, AnimTuning.WALK_BOB,
		AnimTuning.HIPS_STAND - 0.02, carry()))


static func sprint_arms() -> Dictionary:
	return {
		"RightUpperArm": Vector3(18, 0, -6), "RightLowerArm": Vector3(96, 0, 0),
		"LeftUpperArm": Vector3(64, 0, 34), "LeftLowerArm": Vector3(70, 0, 0),
		"RightHand": Vector3(-25, 0, 0), "LeftHand": Vector3(-10, 0, 0), "Head": Vector3(8, 0, 0),
	}


static func clip_sprint() -> Animation:
	var l: float = AnimTuning.LEN["sprint"]
	return make_clip(l, true, cycle_keys(l, AnimTuning.SPRINT_THIGH, AnimTuning.SPRINT_KNEE, AnimTuning.SPRINT_LEAN,
		AnimTuning.SPRINT_BOB, AnimTuning.HIPS_STAND - 0.04, sprint_arms()))


static func crouch_base() -> Dictionary:
	var p := merge(carry(), merge(leg("Left", 80, 125), leg("Right", 80, 125)))
	p["Spine"] = Vector3(-24, 0, 0)
	p["Chest"] = Vector3(-10, 0, 0)
	p["Head"] = Vector3(30, 0, 0)
	p["hips_y"] = AnimTuning.HIPS_CROUCH
	return p


static func clip_crouch() -> Animation:
	var l: float = AnimTuning.LEN["crouch"]
	var base := crouch_base()
	var a := merge(base, merge(leg("Right", 90, 118), leg("Left", 66, 132)))
	var b := merge(base, merge(leg("Right", 76, 130), leg("Left", 84, 118)))
	b["hips_y"] = AnimTuning.HIPS_CROUCH + 0.015
	return make_clip(l, true, [[0.0, a], [l * 0.25, b], [l * 0.5, mirror(a)], [l * 0.75, mirror(b)]])


static func slide_pose() -> Dictionary:
	# Leg angles are relative to the reclined pelvis (Hips X below), so the lead leg ends up near level.
	var p := merge(carry(), merge(leg("Right", 50, 8), leg("Left", -2, 140)))
	p["Hips"] = Vector3(34, 0, 0)
	p["Spine"] = Vector3(12, 0, 0)
	p["Chest"] = Vector3(6, 0, 0)
	p["Head"] = Vector3(-46, 0, 0)
	p["LeftFoot"] = Vector3(40, 0, 0)
	p["hips_y"] = AnimTuning.HIPS_SLIDE
	return p


static func clip_slide() -> Animation:
	var l: float = AnimTuning.LEN["slide"]
	var a := slide_pose()
	var b := merge(a, {}, {"Chest": Vector3(-2, 2, 0), "RightUpperLeg": Vector3(-3, 0, 0)})
	return make_clip(l, true, [[0.0, a], [l * 0.5, b]])


static func clip_jump() -> Animation:
	var l: float = AnimTuning.LEN["jump"]
	var takeoff := merge(stand(), merge(leg("Right", 10, 10), leg("Left", -12, 20)))
	takeoff["Spine"] = Vector3(-6, 0, 0)
	var tuck := merge(stand(), merge(leg("Right", 58, 74), leg("Left", 14, 46)))
	tuck["Spine"] = Vector3(-4, 0, 0)
	tuck["Head"] = Vector3(6, 0, 0)
	return make_clip(l, false, [[0.0, takeoff], [l, tuck]])


static func clip_fall() -> Animation:
	var l: float = AnimTuning.LEN["fall"]
	var a := merge(stand(), merge(leg("Right", 26, 36), leg("Left", 6, 58)))
	a["Spine"] = Vector3(2, 0, 0)
	var b := merge(stand(), merge(leg("Right", 18, 46), leg("Left", 12, 50)), {"LeftUpperArm": Vector3(6, 0, -4)})
	return make_clip(l, true, [[0.0, a], [l * 0.5, b]])


static func clip_land() -> Animation:
	var l: float = AnimTuning.LEN["land"]
	var dip := merge(carry(), merge(leg("Left", 46, 84), leg("Right", 46, 84)))
	dip["Spine"] = Vector3(-16, 0, 0)
	dip["Head"] = Vector3(12, 0, 0)
	dip["hips_y"] = AnimTuning.HIPS_LAND
	return make_clip(l, false, [[0.0, dip], [l * 0.35, dip], [l, stand()]])


static func clip_wallrun(left: bool) -> Animation:
	var l: float = AnimTuning.LEN["wallrun_left"]
	var keys := cycle_keys(l, AnimTuning.SPRINT_THIGH * 0.9, AnimTuning.SPRINT_KNEE * 0.9, 6.0,
		AnimTuning.SPRINT_BOB * 0.6, AnimTuning.HIPS_STAND - 0.03, sprint_arms())
	# Wall on the left (-X): a positive Z roll leans the body toward -X. The head stays closer to upright.
	var lean := AnimTuning.WALLRUN_LEAN if left else -AnimTuning.WALLRUN_LEAN
	for k in keys:
		var pose: Dictionary = k[1]
		pose["Hips"] = Vector3(0, 0, lean)
		pose["Head"] = Vector3(8, 0, -lean * 0.6)
		# The arm on the wall side opens toward the wall.
		var wall_arm := "LeftUpperArm" if left else "RightUpperArm"
		pose[wall_arm] = (pose.get(wall_arm, Vector3.ZERO) as Vector3) + Vector3(0, 0, -10.0 if left else 10.0)
	return make_clip(l, true, keys)


static func clip_mantle() -> Animation:
	var l: float = AnimTuning.LEN["mantle"]
	var reach := merge(stand(), {"LeftUpperArm": Vector3(150, 0, 12), "LeftLowerArm": Vector3(15, 0, 0),
		"RightUpperArm": Vector3(140, 0, -12), "RightLowerArm": Vector3(20, 0, 0), "Spine": Vector3(-10, 0, 0),
		"Head": Vector3(-10, 0, 0)})
	reach = merge(reach, merge(leg("Right", 20, 30), leg("Left", -10, 20)))
	var pull := merge(stand(), {"LeftUpperArm": Vector3(40, 0, 18), "LeftLowerArm": Vector3(30, 0, 0),
		"RightUpperArm": Vector3(34, 0, -18), "RightLowerArm": Vector3(36, 0, 0), "Spine": Vector3(-32, 0, 0),
		"Chest": Vector3(-8, 0, 0), "Head": Vector3(20, 0, 0)})
	pull = merge(pull, merge(leg("Right", 84, 110), leg("Left", 62, 120)))
	pull["hips_y"] = AnimTuning.HIPS_STAND - 0.12
	var up := merge(stand(), merge(leg("Right", 40, 60), leg("Left", 10, 30)))
	up["Spine"] = Vector3(-10, 0, 0)
	return make_clip(l, false, [[0.0, reach], [l * 0.45, pull], [l, up]])


static func clip_vault() -> Animation:
	var l: float = AnimTuning.LEN["vault"]
	var plant := merge(carry(), {"LeftUpperArm": Vector3(58, 0, 22), "LeftLowerArm": Vector3(8, 0, 0),
		"LeftHand": Vector3(-60, 0, 0), "Spine": Vector3(-24, 0, 0), "Head": Vector3(16, 0, 0)})
	plant = merge(plant, merge(leg("Right", 70, 92), leg("Left", 64, 100)))
	plant["Hips"] = Vector3(0, 0, 18)
	plant["hips_y"] = AnimTuning.HIPS_STAND - 0.06
	var over := merge(plant, {"Hips": Vector3(0, 0, 32), "LeftUpperArm": Vector3(30, 0, 30)})
	over = merge(over, merge(leg("Right", 80, 40), leg("Left", 76, 60)))
	var down := merge(stand(), merge(leg("Right", 30, 50), leg("Left", -6, 24)))
	return make_clip(l, false, [[0.0, plant], [l * 0.5, over], [l, down]])


static func clip_ledge_hang() -> Animation:
	var l: float = AnimTuning.LEN["ledge_hang"]
	var a := {"LeftUpperArm": Vector3(172, 0, 10), "RightUpperArm": Vector3(172, 0, -10),
		"LeftLowerArm": Vector3(6, 0, 0), "RightLowerArm": Vector3(6, 0, 0), "Head": Vector3(-14, 0, 0),
		"Hips": Vector3(4, 0, 0), "hips_y": AnimTuning.HIPS_STAND}
	a = merge(a, merge(leg("Right", 12, 18), leg("Left", 4, 26)))
	var b := merge(a, {"Hips": Vector3(-4, 0, 0)})
	b = merge(b, merge(leg("Right", 6, 24), leg("Left", 10, 16)))
	return make_clip(l, true, [[0.0, a], [l * 0.5, b]])


## The base library, one clip per state (roll and slide_kick come from anim/anim_clips_parkour.gd).
static func build_library() -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	lib.add_animation("idle", clip_idle())
	lib.add_animation("walk", clip_walk())
	lib.add_animation("sprint", clip_sprint())
	lib.add_animation("crouch", clip_crouch())
	lib.add_animation("slide", clip_slide())
	lib.add_animation("jump", clip_jump())
	lib.add_animation("fall", clip_fall())
	lib.add_animation("land", clip_land())
	lib.add_animation("wallrun_left", clip_wallrun(true))
	lib.add_animation("wallrun_right", clip_wallrun(false))
	lib.add_animation("mantle", clip_mantle())
	lib.add_animation("vault", clip_vault())
	lib.add_animation("ledge_hang", clip_ledge_hang())
	return lib

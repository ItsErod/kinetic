extends RefCounted
## KINETIC parkour clips (D25): the roll after a big fall and the slide kick, built in code like game/anim_clips.gd
## (same 19 bone rotation tracks plus the Hips position, so they blend with every other clip).
## Usage: const AnimClipsParkour = preload("res://scripts/game/anim_clips_parkour.gd")
##   AnimClipsParkour.add_to(library)   # adds "roll" and "slide_kick"
## game/anim_controller.gd does this for its own library. The procedural side (landing impact scaling, wall run
## lean by speed, falling arms by air_time, hand plants on mantle and vault) is game/anim_parkour.gd.
## Numbers live in game/anim_tuning.gd (PK_*).

const AnimTuning = preload("res://scripts/game/anim_tuning.gd")
const AnimClips = preload("res://scripts/game/anim_clips.gd")

const CLIPS: Array[String] = ["roll", "slide_kick"]


## Forward shoulder roll out of a hard landing: crouch tuck, over the right shoulder, back up to a run.
static func clip_roll() -> Animation:
	var l: float = AnimTuning.LEN["roll"]
	var touch := AnimClips.merge(AnimClips.carry(), AnimClips.merge(AnimClips.leg("Left", 70, 110),
		AnimClips.leg("Right", 60, 100)))
	touch["Spine"] = Vector3(-40, 0, 0)
	touch["Chest"] = Vector3(-20, 0, 0)
	touch["Head"] = Vector3(-30, 0, 0)
	touch["hips_y"] = AnimTuning.HIPS_CROUCH
	var tuck_angle := AnimTuning.PK_ROLL_TUCK
	var tuck := AnimClips.merge(AnimClips.carry(), AnimClips.merge(AnimClips.leg("Left", 110, 140),
		AnimClips.leg("Right", 100, 140)))
	tuck["Hips"] = Vector3(-tuck_angle * 0.5, 0, -8)
	tuck["Spine"] = Vector3(-tuck_angle * 0.3, 0, 0)
	tuck["Chest"] = Vector3(-tuck_angle * 0.2, 0, 0)
	tuck["Head"] = Vector3(-30, 0, 0)
	tuck["hips_y"] = AnimTuning.PK_ROLL_HIPS
	var over := AnimClips.merge(tuck, {"Hips": Vector3(-tuck_angle, 0, -6)})
	over["hips_y"] = AnimTuning.PK_ROLL_HIPS + 0.04
	var rise := AnimClips.merge(AnimClips.carry(), AnimClips.merge(AnimClips.leg("Right", 64, 100),
		AnimClips.leg("Left", 20, 70)))
	rise["Spine"] = Vector3(-26, 0, 0)
	rise["hips_y"] = AnimTuning.HIPS_CROUCH + 0.12
	var out := AnimClips.merge(AnimClips.stand(), AnimClips.merge(AnimClips.leg("Right", 30, 40),
		AnimClips.leg("Left", -14, 30)))
	out["Spine"] = Vector3(-AnimTuning.SPRINT_LEAN, 0, 0)
	return AnimClips.make_clip(l, false, [[0.0, touch], [l * 0.25, tuck], [l * 0.5, over], [l * 0.75, rise],
		[l, out]])


## Slide kick: from the slide pose the lead leg snaps out straight and the chest crunches, then it recovers.
static func clip_slide_kick() -> Animation:
	var l: float = AnimTuning.LEN["slide_kick"]
	var base := AnimClips.slide_pose()
	var kick := AnimClips.merge(base, AnimClips.leg("Right", AnimTuning.PK_KICK_THIGH, 0))
	kick["RightFoot"] = Vector3(-30, 0, 0)
	kick["Chest"] = Vector3(-AnimTuning.PK_KICK_CRUNCH, 0, 0)
	kick["Head"] = Vector3(-46 + AnimTuning.PK_KICK_CRUNCH, 0, 0)
	kick["LeftUpperArm"] = Vector3(-20, 0, 30)
	kick["RightUpperArm"] = Vector3(-10, 0, -20)
	return AnimClips.make_clip(l, false, [[0.0, base], [l * 0.3, kick], [l * 0.55, kick], [l, base]])


## Adds the parkour clips to a library (replacing clips of the same name only when replace is true, so real clips
## loaded from assets/local/anims win).
static func add_to(lib: AnimationLibrary, replace: bool = false) -> Array[String]:
	var added: Array[String] = []
	var built := {"roll": clip_roll(), "slide_kick": clip_slide_kick()}
	for n in CLIPS:
		if lib.has_animation(n):
			if not replace:
				continue
			lib.remove_animation(n)
		lib.add_animation(n, built[n])
		added.append(n)
	return added

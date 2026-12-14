## Autoload or child node: BotParkourPlannerTuning
extends RefCounted

@export var jump_height: float = 2.5
@export var wall_run_speed: float = 4.0
@export var ledge_grab_chance: float = 0.7

@export var agile_jump_height: float = 3.5
@export var agile_wall_run_speed: float = 6.0
@export var agile_ledge_grab_chance: float = 0.9

@export var average_jump_height: float = 2.5
@export var average_wall_run_speed: float = 4.0
@export var average_ledge_grab_chance: float = 0.7

@export var slow_jump_height: float = 1.5
@export var slow_wall_run_speed: float = 2.5
@export var slow_ledge_grab_chance: float = 0.4

## Returns a dictionary with planned route segments for the given bot agility.
func plan_route(start_pos: Vector3, end_pos: Vector3, agility: String) -> Dictionary:
	var segments: Array = []
	var current_pos := start_pos
	var target := end_pos
	var max_segments: int = 10

	var jh: float = jump_height
	var wrs: float = wall_run_speed
	var lgc: float = ledge_grab_chance

	match agility:
		"agile":
			jh = agile_jump_height
			wrs = agile_wall_run_speed
			lgc = agile_ledge_grab_chance
		"average":
			jh = average_jump_height
			wrs = average_wall_run_speed
			lgc = average_ledge_grab_chance
		"slow":
			jh = slow_jump_height
			wrs = slow_wall_run_speed
			lgc = slow_ledge_grab_chance

	var dist: float = current_pos.distance_to(target)
	var steps: int = clampi(int(ceil(dist / jh)), 1, max_segments)
	var step_len: float = dist / float(steps)

	for i in range(steps):
		var t: float = float(i) / float(steps)
		var next_t: float = float(i + 1) / float(steps)
		var seg_start := current_pos.lerp(target, t)
		var seg_end := current_pos.lerp(target, next_t)
		var seg_type: String = "run"
		if i % 3 == 2:
			seg_type = "jump"
		elif i % 3 == 1:
			seg_type = "wall_run"
		segments.append({
			"from": seg_start,
			"to": seg_end,
			"type": seg_type,
			"speed": wrs if seg_type == "wall_run" else 3.0,
			"grab_chance": lgc if seg_type == "jump" else 1.0,
		})

	return {
		"start": start_pos,
		"end": end_pos,
		"agility": agility,
		"segments": segments,
		"total_distance": dist,
	}

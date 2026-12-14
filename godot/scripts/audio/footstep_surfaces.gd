## Autoload or child node; group footstep_surfaces.
class_name FootstepSurfaces
extends Node

const GROUP := "footstep_surfaces"

var _profiles: Dictionary = {
	"concrete": {"volume_db": -8.0, "pitch_range": [0.9, 1.1], "interval_walk": 0.6, "interval_sprint": 0.35},
	"metal": {"volume_db": -6.0, "pitch_range": [1.0, 1.3], "interval_walk": 0.55, "interval_sprint": 0.3},
	"wet": {"volume_db": -10.0, "pitch_range": [0.8, 1.0], "interval_walk": 0.65, "interval_sprint": 0.4},
	"grating": {"volume_db": -7.0, "pitch_range": [1.1, 1.4], "interval_walk": 0.5, "interval_sprint": 0.28},
	"dirt": {"volume_db": -12.0, "pitch_range": [0.7, 0.95], "interval_walk": 0.7, "interval_sprint": 0.45},
}

func _ready() -> void:
	add_to_group(GROUP)

static func surface_for(collider: Object) -> String:
	if collider == null:
		return "concrete"
	if collider is Node:
		var n: Node = collider
		if n.is_in_group("surf_concrete"):
			return "concrete"
		if n.is_in_group("surf_metal"):
			return "metal"
		if n.is_in_group("surf_wet"):
			return "wet"
		if n.is_in_group("surf_grating"):
			return "grating"
		if n.is_in_group("surf_dirt"):
			return "dirt"
		if n.has_meta("surface"):
			var s: Variant = n.get_meta("surface")
			if typeof(s) == TYPE_STRING and s != "":
				return s
	return "concrete"

func get_profile(surface: String) -> Dictionary:
	if _profiles.has(surface):
		return _profiles[surface]
	return _profiles["concrete"]

func register_surface(name: String, profile: Dictionary) -> void:
	_profiles[name] = profile

func sample_under(player: Node3D) -> String:
	if player == null:
		return "concrete"
	var space: Node = get_tree().root
	var from: Vector3 = player.global_position + Vector3(0.0, -0.1, 0.0)
	var to: Vector3 = from + Vector3(0.0, -1.0, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [player]
	var result: Dictionary = space.world_space.direct_space_state.intersect_ray(query)
	if result.is_empty():
		return "concrete"
	var collider: Object = result.get("collider")
	return surface_for(collider)

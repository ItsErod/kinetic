extends Node3D
## Register room footprints before dressing the hub, then populate the marker slots.

signal rooms_ready(count: int)

const FIRST_AMBIENT := "res://scripts/hub/ambient_npcs.gd"
const ROOM_SCRIPTS := [
	"res://scripts/hub/room_social.gd",
	"res://scripts/hub/room_range.gd",
	"res://scripts/hub/room_armory.gd",
	"res://scripts/hub/room_briefing.gd",
	"res://scripts/hub/room_team_locker.gd",
	"res://scripts/hub/hub_yard.gd",
	FIRST_AMBIENT,
	"res://scripts/hub/ambient_drones.gd",
	"res://scripts/hub/parkour_demo_runners.gd",
	"res://scripts/audio/hub_ambient_sound.gd",
]

const WALL_HEIGHT := 8.0
# Floor plan in XZ, from the minimum corner to the opposite corner.
const KEEP_CLEAR := {
	"Lounge": Rect2(-58, 4, 18, 18),
	"Armory": Rect2(40, 4, 18, 18),
	"Briefing": Rect2(-58, -26, 18, 20),
	"TeamLocker": Rect2(-58, -50, 18, 18),
	"RangeLane": Rect2(-10, 30, 20, 28),
	"ParkourLane": Rect2(-8, -55, 16, 50),
}

var _loaded: Array[String] = []
var _skipped := 0
var _missing := 0


func _ready() -> void:
	add_to_group("hub_rooms")
	_register_zones()
	# Main may own a later part that has not entered the tree yet.
	var main_parts := _parent_parts()
	for path: String in ROOM_SCRIPTS:
		if path == FIRST_AMBIENT and is_inside_tree():
			var tree := get_tree()
			await tree.process_frame
			await tree.process_frame
			if not is_inside_tree() or is_queued_for_deletion():
				return
		_load_part(path, main_parts)
	print("HUB_ROOMS loaded=%d skipped=%d missing=%d" % [_loaded.size(), _skipped, _missing])
	rooms_ready.emit(_loaded.size())


static func get_room_scripts() -> Array:
	return ROOM_SCRIPTS


func loaded() -> Array:
	return _loaded.duplicate()


func _parent_parts() -> Array:
	var parent := get_parent()
	if parent == null:
		return []
	var main := parent.get_script() as Script
	if main == null:
		return []
	return main.get_script_constant_map().get("PARTS", [])


func _load_part(path: String, main_parts: Array) -> void:
	var part_name := path.get_file().get_basename().to_pascal_case()
	if path in main_parts or part_name in _loaded:
		_skipped += 1
		return
	if not ResourceLoader.exists(path):
		_missing += 1
		print("HUB_ROOMS missing ", path)
		return
	var script := load(path) as GDScript
	if script == null or not script.can_instantiate():
		_skipped += 1
		return
	if not ClassDB.is_parent_class(script.get_instance_base_type(), &"Node"):
		_skipped += 1
		return
	var part := script.new() as Node
	if part == null:
		_skipped += 1
		return
	part.name = part_name
	add_child(part)
	_loaded.append(part_name)


func _register_zones() -> void:
	for zone_name: String in KEEP_CLEAR:
		var footprint: Rect2 = KEEP_CLEAR[zone_name]
		var center := footprint.get_center()
		var area := Area3D.new()
		area.name = "KeepClear" + zone_name
		area.position = Vector3(center.x, WALL_HEIGHT * 0.5, center.y)
		area.monitoring = false
		area.monitorable = false
		area.collision_layer = 0
		area.collision_mask = 0
		area.add_to_group("keep_clear")

		var box := BoxShape3D.new()
		box.size = Vector3(footprint.size.x, WALL_HEIGHT, footprint.size.y)
		var collision := CollisionShape3D.new()
		collision.shape = box
		area.add_child(collision)
		add_child(area)


static func self_test() -> bool:
	if ROOM_SCRIPTS.is_empty():
		return false
	for path in ROOM_SCRIPTS:
		if not (path is String) or not path.ends_with(".gd"):
			return false
	var root := Node3D.new()
	var rooms = new()
	root.add_child(rooms)
	rooms._ready()
	var ok: bool = rooms.is_in_group("hub_rooms")
	ok = ok and rooms.loaded().size() + rooms._skipped + rooms._missing == ROOM_SCRIPTS.size()
	ok = ok and rooms.get_child_count() == KEEP_CLEAR.size() + rooms.loaded().size()
	root.free()
	return ok

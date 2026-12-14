extends "res://scripts/props/hub_banner.gd"
## Hang above the team lockers unless the caller supplies a mount transform.

const Tuning = preload("res://scripts/tuning.gd")
const LOCKER_MOUNT := Vector3(-53, 4.6, -49.72)


func _ready() -> void:
	add_to_group("banner_red")
	super._ready()
	for child in get_children():
		var panel := child as MeshInstance3D
		if panel != null and panel.mesh is QuadMesh:
			var cloth := StandardMaterial3D.new()
			cloth.albedo_color = Tuning.SKYLINE_RED
			cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
			panel.material_override = cloth
			break

	if transform == Transform3D.IDENTITY:
		_mount_in_hub.call_deferred()


func _mount_in_hub() -> void:
	if not is_inside_tree() or transform != Transform3D.IDENTITY:
		return
	var rooms := get_tree().get_first_node_in_group("hub_rooms")
	if rooms == null:
		return
	for room in rooms.get_children():
		if room is Node3D and room.name == &"RoomTeamLocker":
			global_transform = room.global_transform.translated_local(LOCKER_MOUNT)
			return

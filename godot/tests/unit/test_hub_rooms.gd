extends RefCounted

const HubRooms = preload("res://scripts/hub/hub_rooms.gd")

# Simulate main owning a room later in PARTS, before it has added that child.
class TestMain extends Node3D:
	const PARTS := ["res://scripts/hub/room_range.gd"]


func test_standalone() -> bool:
	return HubRooms.self_test()


func test_part_order_and_signal() -> bool:
	var root := TestMain.new()
	var rooms := HubRooms.new()
	root.add_child(rooms)
	var counts: Array[int] = []
	rooms.rooms_ready.connect(func(count: int) -> void: counts.append(count))
	rooms._ready()
	var expected: Array[String] = []
	for path: String in HubRooms.ROOM_SCRIPTS:
		if path not in TestMain.PARTS and ResourceLoader.exists(path):
			expected.append(path.get_file().get_basename().to_pascal_case())
	var actual: Array[String] = []
	for child in rooms.get_children():
		if not child.is_in_group("keep_clear"):
			actual.append(str(child.name))
	var ok := counts == [expected.size()] and actual == expected and rooms.loaded() == expected
	rooms.loaded().clear()
	ok = ok and rooms.loaded() == expected
	root.free()
	return ok


func test_keep_clear_bounds() -> bool:
	var rooms := HubRooms.new()
	rooms._register_zones()
	var bounds := [
		Vector4(-58, -40, 4, 22),
		Vector4(40, 58, 4, 22),
		Vector4(-58, -40, -26, -6),
		Vector4(-58, -40, -50, -32),
		Vector4(-10, 10, 30, 58),
		Vector4(-8, 8, -55, -5),
	]
	var ok := true
	for child in rooms.get_children():
		var area := child as Area3D
		if area == null or not area.is_in_group("keep_clear") or area.get_child_count() != 1:
			ok = false
			break
		var collision := area.get_child(0) as CollisionShape3D
		if collision == null or not (collision.shape is BoxShape3D):
			ok = false
			break
		var box := collision.shape as BoxShape3D
		var low := area.position + collision.position - box.size * 0.5
		var high := low + box.size
		var footprint := Vector4(low.x, high.x, low.z, high.z)
		ok = ok and footprint in bounds and not area.monitoring and area.collision_layer == 0
		bounds.erase(footprint)
	rooms.free()
	return ok and bounds.is_empty()

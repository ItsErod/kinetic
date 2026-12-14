extends RefCounted

const Ridge = preload("res://scripts/world/ridge_silhouette.gd")


func test_standalone() -> bool:
	return Ridge.self_test()


func test_rebuild() -> bool:
	var ridge := Ridge.new()
	ridge.auto_build = false
	ridge._ready()
	var ok := ridge.is_in_group("ridge_silhouette") and ridge.get_child_count() == 0
	ridge.rings = 1
	ridge.build()
	var first := _top_strip(ridge)
	ridge.build()
	ok = ok and ridge.get_child_count() == 1 and first == _top_strip(ridge)
	ridge.seed += 1
	ridge.build()
	ok = ok and first != _top_strip(ridge)
	ridge.free()
	return ok


func test_yard_and_range_sightlines() -> bool:
	var ridge := Ridge.new()
	ridge.build()
	var strip := _top_strip(ridge)
	var yard := Vector3(-40, 6.5, 22)
	var target := Vector3(10, 1.5, -6)
	var south := Vector3(0, 2, 0)
	var ok := _above_wall(strip, yard, target - yard)
	ok = ok and _above_wall(strip, south, Vector3.BACK)
	ridge.free()
	return ok


func _top_strip(ridge: Node3D) -> PackedVector3Array:
	var layer := ridge.get_child(0) as MeshInstance3D
	return layer.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]


# Project the closest crest sample on each side of the sightline onto
# the wall. Both must clear the parapet, even between tree tips.
func _above_wall(strip: PackedVector3Array, eye: Vector3, direction: Vector3) -> bool:
	var forward := Vector2(direction.x, direction.z).normalized()
	for i in range(1, strip.size() - 2, 2):
		var a := strip[i] - eye
		var b := strip[i + 2] - eye
		var left := Vector2(a.x, a.z)
		var right := Vector2(b.x, b.z)
		if forward.dot(left) <= 0.0:
			continue
		if forward.cross(left) * forward.cross(right) > 0.0:
			continue
		for delta: Vector3 in [a, b]:
			var tx := (signf(delta.x) * 60.0 - eye.x) / delta.x if delta.x != 0.0 else INF
			var tz := (signf(delta.z) * 60.0 - eye.z) / delta.z if delta.z != 0.0 else INF
			if eye.y + minf(tx, tz) * delta.y <= 8.0:
				return false
		return true
	return false

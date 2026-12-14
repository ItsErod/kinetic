class_name PingMarker
extends Node3D
## Displays up to three world-space pings per team, then fades them away.

const HOLD_SECONDS: float = 6.0
const FADE_SECONDS: float = 0.75
const MAX_PER_TEAM: int = 3
const RED: Color = Color(1.0, 0.25, 0.2)
const BLUE: Color = Color(0.25, 0.55, 1.0)

var _markers: Array[Dictionary] = []


func ping(at: Vector3, team: String) -> void:
	var team_key: String = team.to_lower()
	if team_key != "red" and team_key != "blue":
		return
	if not at.is_finite() or is_queued_for_deletion():
		return
	for index in range(_markers.size() - 1, -1, -1):
		var existing: Node3D = _markers[index]["node"]
		if not is_instance_valid(existing):
			_markers.remove_at(index)
		elif existing.is_queued_for_deletion():
			_remove_marker(index)
	var team_count: int = 0
	var oldest_index: int = -1
	for index in range(_markers.size()):
		if _markers[index]["team"] == team_key:
			team_count += 1
			if oldest_index == -1:
				oldest_index = index
	if team_count >= MAX_PER_TEAM and oldest_index >= 0:
		_remove_marker(oldest_index)

	var color: Color = RED if team_key == "red" else BLUE
	var marker := Node3D.new()
	marker.top_level = true
	marker.position = at
	marker.set_meta("team", team_key)
	add_child(marker)
	marker.add_to_group("pings")

	var label := Label3D.new()
	label.text = "!"
	label.position = Vector3(0.0, 2.3, 0.0)
	label.font_size = 96
	label.pixel_size = 0.01
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = color
	marker.add_child(label)

	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.025
	mesh.bottom_radius = 0.025
	mesh.height = 2.0
	mesh.radial_segments = 8
	var beam := MeshInstance3D.new()
	beam.mesh = mesh
	beam.material_override = material
	beam.position = Vector3(0.0, 1.0, 0.0)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.add_child(beam)
	_markers.append({
		"node": marker, "team": team_key, "age": 0.0,
		"label": label, "material": material, "color": color,
	})


func _process(delta: float) -> void:
	for index in range(_markers.size() - 1, -1, -1):
		var entry: Dictionary = _markers[index]
		var marker: Node3D = entry["node"]
		if not is_instance_valid(marker):
			_markers.remove_at(index)
			continue
		var age: float = float(entry["age"]) + delta
		entry["age"] = age
		if marker.is_queued_for_deletion() or age >= HOLD_SECONDS + FADE_SECONDS:
			_remove_marker(index)
			continue
		var color: Color = entry["color"]
		color.a = 1.0 - clampf((age - HOLD_SECONDS) / FADE_SECONDS, 0.0, 1.0)
		var label: Label3D = entry["label"]
		if is_instance_valid(label):
			label.modulate = color
			label.outline_modulate = Color(0.0, 0.0, 0.0, color.a)
		var material: StandardMaterial3D = entry["material"]
		if is_instance_valid(material):
			material.albedo_color = color


func _remove_marker(index: int) -> void:
	var marker: Node3D = _markers[index]["node"]
	_markers.remove_at(index)
	if is_instance_valid(marker):
		marker.remove_from_group("pings")
		marker.hide()
		marker.queue_free()

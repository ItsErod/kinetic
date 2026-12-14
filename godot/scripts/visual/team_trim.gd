extends Node3D

@export var thickness: float = 0.04
@export var emission_energy: float = 4.0

static func attach_to(target: Node3D, team: String, thickness: float = 0.04) -> void:
	if not target.has_node("MeshInstance3D"):
		return
	
	var mesh_instance = target.get_node("MeshInstance3D") as MeshInstance3D
	var aabb = mesh_instance.mesh.calculate_aabb()
	
	for i in range(4):
		var strip = trim_rect(Vector3(aabb.size.x, aabb.size.y, thickness), team)
		strip.transform.origin = Vector3(
			aabb.position.x + (i % 2) * aabb.size.x,
			aabb.position.y + aabb.size.y - thickness,
			aabb.position.z + int(i / 2) * aabb.size.z
		)
		target.add_child(strip)

static func trim_rect(size: Vector3, team: String) -> Node3D:
	var frame = Node3D.new()
	frame.name = "TeamTrimFrame"
	
	var colors = {
		"red": Color(1.0, 0.18, 0.12),
		"blue": Color(0.12, 0.36, 1.0),
		"default": Color(1.0, 1.0, 1.0)
	}
	var color = colors[team] if team in colors else colors["default"]
	
	var mesh_instance := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh_instance.mesh = box_mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 4.0
	mesh_instance.material_override = material
	frame.add_child(mesh_instance)
	
	return frame

static func team_color(team: String) -> Color:
	var colors = {
		"red": Color(1.0, 0.18, 0.12),
		"blue": Color(0.12, 0.36, 1.0),
		"default": Color(1.0, 1.0, 1.0)
	}
	return colors[team] if team in colors else colors["default"]

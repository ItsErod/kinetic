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
			aabb.position.z + (i // 2) * aabb.size.z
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
	
	for i in range(4):
		var box = StaticBody3D.new()
		box.collision_shape.shape = BoxShape.new()
		box.collision_shape.shape.extents = size / 2
		
		var mesh_instance = MeshInstance3D.new()
		mesh_instance.mesh = box.collision_shape.shape.visualize_mesh
		box.add_child(mesh_instance)
		
		var material = StandardMaterial3D.new()
		material.emission_energy = emission_energy
		material.emission_color = color
		material.features |= Material.FEATURE_EMISSION
		material.albedo_color = Color(0, 0, 0, 0)
		material.render_priority = Material.RENDER_PRIORITY_EDITOR
		material.shading_model = StandardMaterial3D.SHADING_MODEL_UNSHADED
		material.use_alpha_scissor = true
		material.alpha_scissor_threshold = 0.5
		mesh_instance.material_override = material
		
		box.transform.basis.rotated(Vector3.UP, deg2rad(-90 * i))
		frame.add_child(box)
	
	return frame

static func team_color(team: String) -> Color:
	var colors = {
		"red": Color(1.0, 0.18, 0.12),
		"blue": Color(0.12, 0.36, 1.0),
		"default": Color(1.0, 1.0, 1.0)
	}
	return colors[team] if team in colors else colors["default"]

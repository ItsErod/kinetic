extends Node3D

@onready var player := get_tree().get_first_node_in_group("player")
@onready var particles := GPUParticles3D.new()

func _ready() -> void:
	if player == null:
		return
	
	particles.amount = 400
	particles.lifetime = 0.35
	
	var emitter := particles.emission_space
	emitter.shape = ParticlesMaterial.EMISSION_SHAPE_BOX
	emitter.box_extents = Vector3(25, 0.05, 25)
	
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.12, 0.12)
	
	var material := StandardMaterial3D.new()
	material.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.0, 0.6, 1.0, 0.8)  # Light blue translucent
	material.render_priority = Material.RENDER_PRIORITY_EDITOR
	
	particles.mesh = mesh
	particles.material_override = material
	
	var scale_curve := Curve.new()
	scale_curve.add_point(Vector2(0, 1))
	scale_curve.add_point(Vector2(1, 0.1))
	particles.scale_curve = scale_curve
	
	particles.transform.basis.rotated(Vector3.UP, deg2rad(-90))
	particles.transform.origin.y = 0.02
	
	add_child(particles)

func _process(delta: float) -> void:
	if player == null:
		return
	
	particles.transform.origin.x = player.global_transform.origin.x
	particles.transform.origin.z = player.global_transform.origin.z

public func set_intensity(v: float) -> void:
	if v < 0 or v > 1:
		return
	
	particles.amount_ratio = v

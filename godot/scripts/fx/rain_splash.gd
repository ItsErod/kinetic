extends Node3D

var player: Node3D = null
var particles := GPUParticles3D.new()

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return

	particles.amount = 400
	particles.lifetime = 0.35

	var emitter := ParticleProcessMaterial.new()
	emitter.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	emitter.emission_box_extents = Vector3(25, 0.05, 25)
	emitter.gravity = Vector3.ZERO

	var scale_curve := Curve.new()
	scale_curve.add_point(Vector2(0, 1))
	scale_curve.add_point(Vector2(1, 0.1))
	var scale_tex := CurveTexture.new()
	scale_tex.curve = scale_curve
	emitter.scale_curve = scale_tex
	particles.process_material = emitter

	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.12, 0.12)
	mesh.orientation = PlaneMesh.FACE_Y

	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.0, 0.6, 1.0, 0.8)  # Light blue translucent
	mesh.material = material

	particles.draw_pass_1 = mesh
	particles.position.y = 0.02

	add_child(particles)

func _process(_delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return

	particles.global_position.x = player.global_position.x
	particles.global_position.z = player.global_position.z

func set_intensity(v: float) -> void:
	if v < 0 or v > 1:
		return

	particles.amount_ratio = v

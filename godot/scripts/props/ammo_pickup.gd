extends Area3D

@export var amount: int = 30
@export var respawn_time: float = 20.0

const MAX_AMMO: int = 90
const BASE_HEIGHT: float = 0.6

signal picked_up(amount: int)

var mesh_instance: MeshInstance3D
var respawn_timer: Timer
var available: bool = true
var anim_time: float = 0.0

func _ready() -> void:
	# Create the mesh
	mesh_instance = MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(0.35, 0.2, 0.25)
	mesh_instance.mesh = box_mesh
	mesh_instance.position = Vector3(0.0, BASE_HEIGHT, 0.0)

	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.5, 0.0)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.5, 0.0)
	material.emission_energy_multiplier = 1.0
	material.roughness = 0.8
	material.metallic = 0.0
	mesh_instance.material_override = material

	add_child(mesh_instance)

	# Create the collision shape
	var collision_shape := CollisionShape3D.new()
	var sphere_shape := SphereShape3D.new()
	sphere_shape.radius = 1.0
	collision_shape.shape = sphere_shape
	collision_shape.position = Vector3(0.0, BASE_HEIGHT, 0.0)
	add_child(collision_shape)

	# Create the light
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.5, 0.0)
	light.light_energy = 1.0
	light.omni_range = 2.0
	light.position = Vector3(0.0, BASE_HEIGHT, 0.0)
	add_child(light)

	# Connect signals
	body_entered.connect(_on_body_entered)

	# Respawn timer
	respawn_timer = Timer.new()
	respawn_timer.wait_time = respawn_time
	respawn_timer.one_shot = true
	respawn_timer.timeout.connect(_on_timer_timeout)
	add_child(respawn_timer)

func _process(delta: float) -> void:
	if mesh_instance == null or not available:
		return
	# Bobbing and spinning
	anim_time += delta
	mesh_instance.position.y = BASE_HEIGHT + 0.05 + sin(anim_time * TAU) * 0.05
	mesh_instance.rotation.y = fmod(anim_time * TAU, TAU)

func _on_body_entered(body: Node3D) -> void:
	if not available or not body.is_in_group("player"):
		return
	var gun = get_tree().get_first_node_in_group("gun")
	if gun and "ammo" in gun:
		var current_ammo: int = gun.ammo
		gun.ammo = mini(current_ammo + amount, MAX_AMMO)

		available = false

		# Play pick-up animation, then hide
		var tween := create_tween()
		tween.tween_property(mesh_instance, "scale", Vector3(0.01, 0.01, 0.01), 0.5).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_IN)
		tween.tween_callback(func() -> void: visible = false)

		# Emit signal
		picked_up.emit(amount)

		# Respawn later
		respawn_timer.start()

func _on_timer_timeout() -> void:
	available = true
	anim_time = 0.0
	if mesh_instance:
		mesh_instance.scale = Vector3.ONE
	visible = true

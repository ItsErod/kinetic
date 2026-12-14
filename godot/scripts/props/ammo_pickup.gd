extends Area3D

@export var amount: int = 30
@export var respawn_time: float = 20.0

const MAX_AMMO: int = 90

signal picked_up(amount: int)

func _ready() -> void:
	# Create the mesh
	var mesh_instance = MeshInstance3D.new()
	var box_mesh = BoxMesh.new()
	box_mesh.size = Vector3(0.35, 0.2, 0.25)
	mesh_instance.mesh = box_mesh
	
	var material = StandardMaterial3D.new()
	material.emission_color = Color(1.0, 0.5, 0.0)
	material.emission_strength = 1.0
	material.roughness = 0.8
	material.metallic = 0.0
	mesh_instance.material_override = material
	
	add_child(mesh_instance)
	
	# Create the collision shape
	var collision_shape = CollisionShape3D.new()
	var sphere_shape = SphereShape3D.new()
	sphere_shape.radius = 1.0
	collision_shape.shape = sphere_shape
	add_child(collision_shape)
	
	# Create the light
	var light = OmniLight3D.new()
	light.energy = 100.0
	light.range = 2.0
	add_child(light)
	
	# Animation
	var animation_player = AnimationPlayer.new()
	add_child(animation_player)
	
	var animation = Animation.new()
	
	# Bobbing
	animation.add_track(AnimationNodeTrack.new())
	animation.track_set_path(0, ".translation")
	animation.track_insert_key(0, 0.0, Vector3.ZERO)
	animation.track_insert_key(0, 0.5, Vector3(0.0, 0.1, 0.0))
	animation.track_insert_key(0, 1.0, Vector3.ZERO)
	
	# Spinning
	animation.add_track(AnimationNodeTrack.new())
	animation.track_set_path(1, ".rotation_degrees")
	animation.track_insert_key(1, 0.0, Vector3.ZERO)
	animation.track_insert_key(1, 1.0, Vector3(0.0, 360.0, 0.0))
	
	animation.loop = true
	animation_player.add_animation("bob_and_spin", animation)
	animation_player.play("bob_and_spin")
	
	# Connect signals
	body_entered.connect(_on_body_entered)
	
	# Respawn timer
	var timer = Timer.new()
	timer.wait_time = respawn_time
	timer.one_shot = true
	timer.timeout.connect(_on_timer_timeout)
	add_child(timer)
	
	# Hide initially
	visible = false

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		var gun = get_tree().get_first_node_in_group("gun")
		if gun and "ammo" in gun:
			var current_ammo = gun.ammo
			var new_ammo = min(current_ammo + amount, MAX_AMMO)
			gun.ammo = new_ammo
			
			# Play pick-up animation
			var tween = get_node_or_null("Tween")
			if tween:
				tween.interpolate_property(mesh_instance, "scale", Vector3.ONE, Vector3(0.0, 0.0, 0.0), 0.5, Tween.TRANS_QUINT, Tween.EASE_IN)
				tween.start()
			
			# Emit signal
			emit_signal("picked_up", amount)
			
			# Hide and respawn
			visible = false
			get_node("Timer").start()

func _on_timer_timeout() -> void:
	visible = true

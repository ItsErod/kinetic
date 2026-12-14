extends Node3D
## Shooting range: spawns a holo target at every "target_spawn" marker and tracks hits and kills.

const Tuning = preload("res://scripts/tuning.gd")

const TARGET_SIZE := Vector3(0.8, 1.8, 0.12)
const HOLO_ORANGE := Color(1.0, 0.45, 0.1)

var hits := 0
var kills := 0


func _ready() -> void:
	add_to_group("range")
	for marker in get_tree().get_nodes_in_group("target_spawn"):
		if marker is Node3D:
			_spawn_target((marker as Node3D).global_position)


func _spawn_target(pos: Vector3) -> void:
	var t := Target.new()
	t.owner_range = self
	add_child(t)
	# Centered on the marker, so the bottom sits at marker height minus 0.9.
	t.global_position = pos


class Target extends StaticBody3D:
	var health: float = Tuning.TARGET_HEALTH
	var owner_range = null
	var mesh_instance: MeshInstance3D
	var material: StandardMaterial3D
	var collision: CollisionShape3D

	func _init() -> void:
		var box := BoxMesh.new()
		box.size = Vector3(0.8, 1.8, 0.12)
		material = StandardMaterial3D.new()
		material.albedo_color = Color(0.85, 0.87, 0.9)
		material.emission_enabled = true
		material.emission = Color(1.0, 0.45, 0.1)
		material.emission_energy_multiplier = 2.5
		box.material = material
		mesh_instance = MeshInstance3D.new()
		mesh_instance.mesh = box
		add_child(mesh_instance)

		var shape := BoxShape3D.new()
		shape.size = Vector3(0.8, 1.8, 0.12)
		collision = CollisionShape3D.new()
		collision.shape = shape
		add_child(collision)
		collision_layer = 1

	func _ready() -> void:
		add_to_group("target")

	func hit(damage: float, point: Vector3) -> void:
		if health <= 0.0:
			return
		if owner_range != null:
			owner_range.hits += 1
		health -= damage
		material.emission = Color(1.0, 1.0, 1.0)
		get_tree().create_timer(0.06).timeout.connect(_end_flash)
		if health <= 0.0:
			if owner_range != null:
				owner_range.kills += 1
			mesh_instance.hide()
			collision_layer = 0
			print("target down")
			get_tree().create_timer(Tuning.TARGET_RESPAWN).timeout.connect(_respawn)

	func _end_flash() -> void:
		if material != null:
			material.emission = Color(1.0, 0.45, 0.1)

	func _respawn() -> void:
		health = Tuning.TARGET_HEALTH
		mesh_instance.show()
		collision_layer = 1

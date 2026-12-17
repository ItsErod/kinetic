## Autoloaded script for the Dripping Pipe in the hub demo area.

extends Node3D

@export var droplet_count: int = 10
@export var drop_speed: float = 2.0

var droplets: Array = []

func _ready() -> void:
	_add_droplets()

func _add_droplets() -> void:
	for i in range(droplet_count):
		var droplet = SphereMesh.new()
		droplet.radius = 0.1
		var mesh_instance = MeshInstance3D.new()
		mesh_instance.mesh = droplet
		add_child(mesh_instance)
		droplets.append(mesh_instance)

func _process(delta: float) -> void:
	for droplet in droplets:
		droplet.transform.origin.y -= drop_speed * delta
		if droplet.transform.origin.y < -5.0:
			droplet.transform.origin = Vector3(randf() * 2.0 - 1.0, 5.0, randf() * 2.0 - 1.0)

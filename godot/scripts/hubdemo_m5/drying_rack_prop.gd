extends Node3D

@export var rack_color: Color = Color(0.8, 0.6, 0.4)
@export var health: int = 100

@onready var mesh_instance: MeshInstance3D = $MeshInstance3D
@onready var static_body: StaticBody3D = $StaticBody3D
@onready var area: Area3D = $Area3D

func _ready() -> void:
	# Set up the mesh instance
	if mesh_instance.is_valid():
		var primitive = BoxMesh.new()
		primitive.size = Vector3(2, 1, 0.5)
		mesh_instance.mesh = primitive
		var material = StandardMaterial3D.new()
		material.albedo_color = rack_color
		mesh_instance.material_override = material

	# Set up the static body
	if static_body.is_valid():
		static_body.shape = BoxShape3D.new()
		static_body.shape.size = Vector3(1, 0.5, 0.25)

	# Set up the area
	if area.is_valid():
		area.add_to_group("RedTeam")
		area.add_to_group("StaticProps")

func _on_area_entered(area: Area3D) -> void:
	if area.has_method("take_damage"):
		area.take_damage(10)
		health -= 10
		if health <= 0:
			queue_free()

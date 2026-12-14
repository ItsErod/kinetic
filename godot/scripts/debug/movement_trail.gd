extends Node3D

## Movement trail debug tool for KINETIC game engine.
## Draws the player's path with color-coded speed indicators.

@export var trail_length: int = 600
@export var sample_interval: float = 0.05
@export var rebuild_interval: float = 0.05

var player: CharacterBody3D = null
var trail_points: PackedVector3Array = PackedVector3Array()
var last_sample_time: float = 0.0
var last_rebuild_time: float = 0.0
var mesh_instance: MeshInstance3D = null
var immediate_mesh: ImmediateMesh = null
var material: StandardMaterial3D = null

func _ready() -> void:
	# Initialize material and mesh instance
	material = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	immediate_mesh = ImmediateMesh.new()
	mesh_instance = MeshInstance3D.new()
	mesh_instance.mesh = immediate_mesh
	add_child(mesh_instance)
	
	# Register F8 to toggle visibility, Shift+F8 to clear trail
	set_process_input(true)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F8:
		if event.shift_pressed:
			clear_trail()
		else:
			toggle_visibility()

func _process(delta: float) -> void:
	if player == null:
		player = get_tree().get_first_node_in_group("player") as CharacterBody3D
		return
	
	if Time.get_ticks_msec() / 1000.0 - last_sample_time >= sample_interval:
		sample_player_position()
		last_sample_time = Time.get_ticks_msec() / 1000.0
	
	if Time.get_ticks_msec() / 1000.0 - last_rebuild_time >= rebuild_interval:
		rebuild_mesh()
		last_rebuild_time = Time.get_ticks_msec() / 1000.0

func sample_player_position() -> void:
	var pos = player.global_transform.origin
	trail_points.append(pos)
	
	if trail_points.size() > trail_length:
		trail_points.remove_at(0)

func rebuild_mesh() -> void:
	immediate_mesh.clear_surfaces()
	if trail_points.size() < 2 or player == null:
		return
	immediate_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, material)
	var color := get_speed_color(player.velocity.length())
	for i in range(trail_points.size()):
		immediate_mesh.surface_set_color(color)
		immediate_mesh.surface_add_vertex(trail_points[i])
	immediate_mesh.surface_end()

func get_speed_color(speed: float) -> Color:
	if speed < 4.0:
		return Color(0.25, 0.55, 1.0) # Blue for slow
	elif speed < 10.0:
		return Color(0.0, 1.0, 0.0) # Green for mid
	else:
		return Color(1.0, 0.25, 0.2) # Red for fast

func toggle_visibility() -> void:
	mesh_instance.visible = not mesh_instance.visible

func clear_trail() -> void:
	trail_points.clear()
	rebuild_mesh()

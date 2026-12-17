## Graffiti effect for the hub. Autoload this script.

extends Node3D

@export var graffiti_color: Color = Color(1.0, 0.0, 0.0)

@onready var graffiti_material: StandardMaterial3D = StandardMaterial3D.new()

func _ready() -> void:
	if not InputMap.has_action("graffiti_paint"):
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		InputMap.add_action("graffiti_paint")
		InputMap.action_add_event("graffiti_paint", ev)
	
	get_tree().connect("input", Callable(self, "_on_input"))
	
	graffiti_material.albedo_color = graffiti_color
	add_to_group("hub_graffiti")

func _on_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var raycast = PhysicsRayQueryParameters3D.new()
		raycast.origin = get_global_transform().origin
		raycast.direction = get_global_transform().basis.z.normalized()
		
		var result = get_world_3d().direct_space_state.intersect_ray(raycast)
		
		if result.collider:
			var mesh_instance = result.collider.get_node_in_group("paintable")
			
			if mesh_instance:
				var surface_instance = SurfaceTool.new()
				surface_instance.begin(Mesh.PRIMITIVE_TRIANGLES)
				
				var vertices = result.normal * 0.1
				surface_instance.add_vertex(result.position + vertices)
				surface_instance.add_vertex(result.position - vertices)
				surface_instance.add_vertex(result.position + Vector3.UP * 0.1)
				
				surface_instance.add_color(graffiti_color)
				surface_instance.add_color(graffiti_color)
				surface_instance.add_color(graffiti_color)
				
				var new_mesh = surface_instance.commit()
				mesh_instance.mesh.add_surface_from_arrays(new_mesh.surface_get_arrays(0))

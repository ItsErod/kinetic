## A Node3D script that creates and positions a 3D sign with text.
extends Node3D

## Holds the text displayed on the sign.
@export var text: String = "Team Information"
@export var font_size: int = 24
## Stores the color of the sign's background.
@export var background_color: Color = Color(0.06, 0.07, 0.09, 0.85)
@export var text_color: Color = Color(1.0, 1.0, 1.0)

## Instantiates a MeshInstance3D for the sign's mesh.
@onready var label := Label.new()
@onready var mesh_instance := MeshInstance3D.new()

## Initializes the sign by positioning it and setting up its components.
func _ready() -> void:
	# Check if hub_signs group exists and has nodes
	var hub_signs = get_tree().get_nodes_in_group("hub_signs")
	if hub_signs.size() == 0:
		return
	
	# Position the sign at the first node in the group
	var position_node = hub_signs[0]
	self.global_transform.origin = position_node.global_transform.origin + Vector3.UP * 1.0
	
	# Create the sign's mesh
	var plane_mesh = PlaneMesh.new()
	plane_mesh.size = Vector2(2.0, 1.0)
	mesh_instance.mesh = plane_mesh
	add_child(mesh_instance)
	
	# Set up the label
	label.text = text
	label.font_size = font_size
	label.color = text_color
	label.rect_min_size = Vector2(200, 100)
	label.alignment_horizontal = HORIZONTAL_ALIGNMENT_CENTER
	label.alignment_vertical = VERTICAL_ALIGNMENT_CENTER
	label.theme_override_font_size = font_size
	label.theme_override_text_color = text_color
	label.theme_override_background_color = background_color
	add_child(label)
	
	# Adjust label position to be on top of the mesh
	label.global_transform.origin = self.global_transform.origin + Vector3.UP * 1.5

## Updates the sign each frame, adding a rotation effect.
func _process(delta: float) -> void:
	# Rotate the sign slightly for a dynamic effect
	self.rotation_y += delta * 0.5

extends StaticBody3D

@export var sign_color: Color = Color(0.2, 0.2, 0.2) # Default dark gray

@onready var sign_mesh_instance: MeshInstance3D = $SignMesh
@onready var sign_text_label: Label3D = $SignText

func _ready() -> void:
	# Set the group name
	add_to_group("hub_rusty_sign")
	
	# Apply the sign color
	if sign_mesh_instance.has_method("set_material_override"):
		var material := StandardMaterial3D.new()
		material.albedo_color = sign_color
		sign_mesh_instance.set_material_override(material)
	
	# Set the text for the sign
	if sign_text_label:
		sign_text_label.text = "Rusty Sign"
		sign_text_label.material_override.albedo_color = Color(1, 0.25, 0.2) # Red accent for text

extends Node3D

@onready var ambient_light: DirectionalLight3D = $DirectionalLight3D

func _ready() -> void:
	if not ambient_light:
		return
	
	# Set up the ambient light properties
	ambient_light.name = "HubAmbientLight"
	ambient_light.light_color = Color(0.7, 0.7, 0.9)
	ambient_light.energy = 0.5
	ambient_light.cast_shadows = true
	
	# Position the light at the ceiling
	ambient_light.transform.origin.y = 20.0
	
	# Add to group for easy reference
	add_to_group("hub_ambient")
	
	print("Hub Ambient Light initialized.")

extends StaticBody3D

@onready var mesh_instance: MeshInstance3D = $MeshInstance3D

func _ready() -> void:
	if "prop" not in get_groups():
		add_to_group("prop")
		
	# Assuming a valid model path exists
	var model_path := "res://models/hub_sign_rusty.glb"
	if ResourceLoader.exists(model_path):
		var scene = load(model_path).instantiate()
		if scene is Node3D:
			while scene.get_child_count() > 0:
				var child = scene.get_child(0)
				mesh_instance.add_child(child)
			scene.queue_free()
	else:
		print("Model not found:", model_path)

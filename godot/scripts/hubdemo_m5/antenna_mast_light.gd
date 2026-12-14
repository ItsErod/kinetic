extends Node3D

@export var height: float = 8.0
@export var team_color: Color = Color(0.55, 0.16, 0.13) # Red team color

var rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready():
	rng.seed = 1234
	add_to_group("hubdemo_props")
	
	# Create the antenna mast structure
	for i in range(int(height) + 1):
		var cylinder = MeshInstance3D.new()
		cylinder.mesh = CylinderMesh.new()
		cylinder.scale = Vector3(0.1, 1.0, 0.1)
		cylinder.position = Vector3(0, i, 0)
		add_child(cylinder)
		
		if i % 2 == 1:
			var brace = MeshInstance3D.new()
			brace.mesh = CylinderMesh.new()
			brace.scale = Vector3(0.1, 1.0, 0.1)
			brace.rotation_degrees = Vector3(90, 45, 0)
			brace.position = Vector3(0.7, i + 0.5, 0)
			add_child(brace)
	
	# Add dish boxes
	var box1 = MeshInstance3D.new()
	box1.mesh = BoxMesh.new()
	box1.scale = Vector3(0.5, 0.2, 0.5)
	box1.position = Vector3(-0.5, height - 0.2, 0)
	add_child(box1)
	
	var box2 = MeshInstance3D.new()
	box2.mesh = BoxMesh.new()
	box2.scale = Vector3(0.5, 0.2, 0.5)
	box2.position = Vector3(0.5, height - 0.2, 0)
	add_child(box2)
	
	# Add whip antenna
	var antenna = MeshInstance3D.new()
	antenna.mesh = CapsuleMesh.new()
	antenna.scale = Vector3(0.1, 2.0, 0.1)
	antenna.position = Vector3(0, height + 2.0, 0)
	add_child(antenna)
	
	# Add obstruction light
	var light_sphere = MeshInstance3D.new()
	light_sphere.mesh = SphereMesh.new()
	light_sphere.scale = Vector3(0.2, 0.2, 0.2)
	light_sphere.position = Vector3(0, height + 4.0, 0)
	add_child(light_sphere)
	
	var light_material = StandardMaterial3D.new()
	light_material.albedo_color = Color(0.5, 0.1, 0.1)
	light_material.emission_strength = 0.0
	light_sphere.material_override = light_material
	
	var omni_light = OmniLight3D.new()
	omni_light.range = 4.0
	omni_light.color = Color(1.0, 0.25, 0.2)
	omni_light.energy = 1.5
	light_sphere.add_child(omni_light)
	
	# Blinking light logic
	var timer = Timer.new()
	timer.wait_time = 2.0
	timer.one_shot = false
	add_child(timer)
	
	timer.timeout.connect(_on_timeout)
	timer.start()

func _on_timeout():
	var light_sphere = get_child(3) as MeshInstance3D
	if light_sphere:
		var light_material = light_sphere.material_override as StandardMaterial3D
		if light_material.emission_strength > 0.0:
			light_material.emission_strength = 0.0
		else:
			light_material.emission_strength = 1.5

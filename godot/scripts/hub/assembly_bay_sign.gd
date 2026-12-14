## Assembly bay sign node. Wire as a child of the hub scene; set team to "red" or "blue".
extends Node3D

@export var team: String = "red"
@export var sign_text: String = "ASSEMBLY BAY"
@export var sway_deg: float = 0.5
@export var sway_speed: float = 0.8

var _sway_node: Node3D
var _led: MeshInstance3D
var _led_mat: StandardMaterial3D
var _t: float = 0.0
var _has_model: bool = false


func _ready() -> void:
	_build()
	_try_model()
	_apply_team()
	# Optional: pull lore text from a prop_text node if present.
	var pt: Node = get_tree().get_first_node_in_group("prop_text")
	if pt != null and pt.has_method("bay_sign"):
		var s: Variant = pt.bay_sign()
		if typeof(s) == TYPE_STRING and String(s).length() > 0:
			sign_text = String(s)
			_set_label_text()


func _process(delta: float) -> void:
	_t += delta
	if _sway_node != null:
		var a: float = deg_to_rad(sway_deg) * sin(_t * sway_speed * TAU)
		_sway_node.rotation.x = a
		_sway_node.rotation.z = a * 0.5


func _build() -> void:
	# Frame box.
	var frame := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.6, 0.5, 0.1)
	frame.mesh = box
	frame.position = Vector3(0.0, 1.2, 0.0)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.18, 0.19, 0.21)
	fm.roughness = 0.85
	fm.metallic = 0.3
	box.material = fm
	add_child(frame)

	# Face quad with label.
	var face := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.5, 0.42)
	face.mesh = quad
	face.position = Vector3(0.0, 1.2, 0.06)
	var qm := StandardMaterial3D.new()
	qm.albedo_color = Color(0.1, 0.11, 0.13)
	qm.roughness = 0.9
	quad.material = qm
	add_child(face)

	var label := Label3D.new()
	label.text = sign_text
	label.position = Vector3(0.0, 1.2, 0.07)
	label.font_size = 48
	label.modulate = Color(0.92, 0.9, 0.85)
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	add_child(label)

	# Sway pivot above the sign.
	_sway_node = Node3D.new()
	_sway_node.position = Vector3(0.0, 2.0, 0.0)
	add_child(_sway_node)
	_sway_node.add_child(frame)
	_sway_node.add_child(face)
	_sway_node.add_child(label)

	# Two chains as thin cylinders.
	var c1 := MeshInstance3D.new()
	var cm1 := CylinderMesh.new()
	cm1.top_radius = 0.015
	cm1.bottom_radius = 0.015
	cm1.height = 0.8
	c1.mesh = cm1
	c1.position = Vector3(-0.6, 1.6, 0.0)
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.35, 0.35, 0.38)
	cmat.roughness = 0.6
	cmat.metallic = 0.8
	cm1.material = cmat
	_sway_node.add_child(c1)

	var c2 := MeshInstance3D.new()
	var cm2 := CylinderMesh.new()
	cm2.top_radius = 0.015
	cm2.bottom_radius = 0.015
	cm2.height = 0.8
	c2.mesh = cm2
	c2.position = Vector3(0.6, 1.6, 0.0)
	cm2.material = cmat
	_sway_node.add_child(c2)

	# Status LED strip.
	_led = MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.5, 0.04, 0.02)
	_led.mesh = lm
	_led.position = Vector3(0.0, 0.95, 0.07)
	_led_mat = StandardMaterial3D.new()
	_led_mat.albedo_color = Color(1.0, 0.25, 0.2)
	_led_mat.emission_enabled = true
	_led_mat.emission = Color(1.0, 0.25, 0.2)
	_led_mat.emission_energy_multiplier = 2.0
	lm.material = _led_mat
	_sway_node.add_child(_led)


func _try_model() -> void:
	var path := "res://assets/local/models/assembly_bay_sign/assembly_bay_sign.glb"
	if ResourceLoader.exists(path):
		var res: Resource = load(path)
		if res is PackedScene:
			var inst: Node = (res as PackedScene).instantiate()
			add_child(inst)
			_has_model = true


func _apply_team() -> void:
	if _led_mat == null:
		return
	var c := Color(1.0, 0.25, 0.2)
	if team == "blue":
		c = Color(0.25, 0.55, 1.0)
	_led_mat.albedo_color = c
	_led_mat.emission = c


func _set_label_text() -> void:
	for child in get_children():
		if child is Label3D:
			(child as Label3D).text = sign_text
			return

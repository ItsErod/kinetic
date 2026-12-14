## Child of the hub root; builds two raised catwalks with collision, railings, stairs, and lights.
extends Node3D

const CATWALK_Y := 4.0
const CATWALK_DEPTH := 2.5
const CATWALK_LEN := 100.0
const POST_SPACING := 2.0
const RAIL_H := 1.1
const LATTICE_SPACING := 0.5
const LIGHT_SPACING := 10.0
const STAIR_RISE := 0.33
const STAIR_COUNT := 12

var _mat_dark: StandardMaterial3D
var _mat_light: StandardMaterial3D
var _mat_emissive: StandardMaterial3D

func _ready() -> void:
	_mat_dark = StandardMaterial3D.new()
	_mat_dark.albedo_color = Color(0.12, 0.13, 0.15)
	_mat_dark.metallic = 0.8
	_mat_dark.roughness = 0.6
	_mat_light = StandardMaterial3D.new()
	_mat_light.albedo_color = Color(0.7, 0.72, 0.75)
	_mat_light.metallic = 0.3
	_mat_light.roughness = 0.4
	_mat_emissive = StandardMaterial3D.new()
	_mat_emissive.albedo_color = Color(1.0, 0.85, 0.6)
	_mat_emissive.emission_enabled = true
	_mat_emissive.emission = Color(1.0, 0.85, 0.6)
	_mat_emissive.emission_energy_multiplier = 2.0
	_build_catwalk(0.0, CATWALK_DEPTH / 2.0)
	_build_catwalk(0.0, -CATWALK_DEPTH / 2.0)

func _build_catwalk(x_off: float, z_off: float) -> void:
	var body := StaticBody3D.new()
	add_child(body)
	body.position = Vector3(x_off, CATWALK_Y, z_off)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(CATWALK_LEN, 0.1, CATWALK_DEPTH)
	col.shape = shape
	body.add_child(col)
	_add_lattice(body)
	_add_railings(body)
	_add_stairs(body, -45.0)
	_add_stairs(body, 45.0)
	_add_lights(body)

func _add_lattice(parent: Node3D) -> void:
	var count := int(CATWALK_LEN / LATTICE_SPACING)
	for i in range(count + 1):
		var bar := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.05, 0.05, CATWALK_DEPTH)
		bar.mesh = box
		bar.material_override = _mat_dark
		bar.position = Vector3(-CATWALK_LEN / 2.0 + i * LATTICE_SPACING, -0.05, 0.0)
		parent.add_child(bar)
	for j in range(int(CATWALK_DEPTH / LATTICE_SPACING) + 1):
		var bar := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(CATWALK_LEN, 0.05, 0.05)
		bar.mesh = box
		bar.material_override = _mat_dark
		bar.position = Vector3(0.0, -0.05, -CATWALK_DEPTH / 2.0 + j * LATTICE_SPACING)
		parent.add_child(bar)

func _add_railings(parent: Node3D) -> void:
	var count := int(CATWALK_LEN / POST_SPACING)
	for i in range(count + 1):
		var post := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.08, RAIL_H, 0.08)
		post.mesh = box
		post.material_override = _mat_light
		post.position = Vector3(-CATWALK_LEN / 2.0 + i * POST_SPACING, RAIL_H / 2.0, CATWALK_DEPTH / 2.0)
		parent.add_child(post)
		var post2 := MeshInstance3D.new()
		var box2 := BoxMesh.new()
		box2.size = Vector3(0.08, RAIL_H, 0.08)
		post2.mesh = box2
		post2.material_override = _mat_light
		post2.position = Vector3(-CATWALK_LEN / 2.0 + i * POST_SPACING, RAIL_H / 2.0, -CATWALK_DEPTH / 2.0)
		parent.add_child(post2)
	var rail := MeshInstance3D.new()
	var rbox := BoxMesh.new()
	rbox.size = Vector3(CATWALK_LEN, 0.06, 0.06)
	rail.mesh = rbox
	rail.material_override = _mat_light
	rail.position = Vector3(0.0, RAIL_H, CATWALK_DEPTH / 2.0)
	parent.add_child(rail)
	var rail2 := MeshInstance3D.new()
	var rbox2 := BoxMesh.new()
	rbox2.size = Vector3(CATWALK_LEN, 0.06, 0.06)
	rail2.mesh = rbox2
	rail2.material_override = _mat_light
	rail2.position = Vector3(0.0, RAIL_H, -CATWALK_DEPTH / 2.0)
	parent.add_child(rail2)

func _add_stairs(parent: Node3D, x_pos: float) -> void:
	for i in range(STAIR_COUNT):
		var step := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.33, 0.15, CATWALK_DEPTH)
		step.mesh = box
		step.material_override = _mat_dark
		var h := (i + 1) * STAIR_RISE
		step.position = Vector3(x_pos + (i - STAIR_COUNT / 2.0) * 0.33, CATWALK_Y - h, 0.0)
		parent.add_child(step)
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.33, 0.15, CATWALK_DEPTH)
		col.shape = shape
		col.position = step.position
		parent.add_child(col)
	var wall := MeshInstance3D.new()
	var wbox := BoxMesh.new()
	wbox.size = Vector3(0.1, CATWALK_Y, CATWALK_DEPTH)
	wall.mesh = wbox
	wall.material_override = _mat_dark
	wall.add_to_group("wallrun")
	wall.position = Vector3(x_pos + STAIR_COUNT * 0.165, CATWALK_Y / 2.0, 0.0)
	parent.add_child(wall)

func _add_lights(parent: Node3D) -> void:
	var count := int(CATWALK_LEN / LIGHT_SPACING)
	for i in range(count + 1):
		var box := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.3, 0.1, 0.3)
		box.mesh = bm
		box.material_override = _mat_emissive
		box.position = Vector3(-CATWALK_LEN / 2.0 + i * LIGHT_SPACING, 0.5, 0.0)
		parent.add_child(box)
		var spot := SpotLight3D.new()
		spot.position = Vector3(-CATWALK_LEN / 2.0 + i * LIGHT_SPACING, 0.4, 0.0)
		spot.light_energy = 3.0
		spot.spot_range = 8.0
		spot.shadow_enabled = false
		spot.spot_angle = 60.0
		spot.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		parent.add_child(spot)

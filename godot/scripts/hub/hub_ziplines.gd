class_name HubZiplines
extends Node3D
## Hub ziplines: four cables placed from hub_builder and parkour_course coordinates, each with a floor arrow
## (floor_markings chevron style) under its start anchor. Every cable joins group "ziplines" so later work
## (bot traversal, minimap) can find them. Runs as a main.gd part after the hub geometry and parkour course.
## Points are cable ends in hub space (hub floor is y = 0, walls at +-60, wall top 8 m).

const ZiplineScript = preload("res://scripts/props/zipline.gd")
const ARROW_COLOR := Color(0.1, 0.9, 1.0)
const ARROW_GLOW := 2.0
const ARROW_Y := 0.014

const LINES := [
	# 1. West catwalk level down to the far north floor: the fast downhill line.
	[Vector3(-20.0, 6.6, 0.0), Vector3(-45.0, 2.6, -48.0)],
	# 2. Cross-hub span between the two catwalk levels, about flat, north of the range lane.
	[Vector3(-30.0, 5.0, 20.0), Vector3(30.0, 5.2, 20.0)],
	# 3. Parkour course finish pad (COURSE_ORIGIN + landing, pad top 1 m) to the range entrance.
	[Vector3(52.0, 3.7, 51.0), Vector3(11.0, 5.4, 31.0)],
	# 4. Backdrop side along the north wall under the skyline, uphill west to east up to the wall top.
	[Vector3(15.0, 2.6, -57.0), Vector3(55.0, 7.2, -57.0)],
]


func _ready() -> void:
	name = "HubZiplines"
	build(self)


static func build(root: Node3D) -> Array:
	var out: Array = []
	if root == null:
		return out
	for pair in LINES:
		var a: Vector3 = pair[0]
		var b: Vector3 = pair[1]
		var z: Node3D = ZiplineScript.build(root, a, b)
		if z == null:
			continue
		if not z.is_in_group("ziplines"):
			z.add_to_group("ziplines")
		_arrow(root, a, b)
		out.append(z)
	return out


## Flat chevron on the floor under the start anchor, pointing along the cable.
static func _arrow(root: Node3D, a: Vector3, b: Vector3) -> void:
	var flat := Vector3(b.x - a.x, 0.0, b.z - a.z)
	if flat.length_squared() < 0.0001:
		return
	flat = flat.normalized()
	var m := StandardMaterial3D.new()
	m.albedo_color = ARROW_COLOR
	m.emission_enabled = true
	m.emission = ARROW_COLOR
	m.emission_energy_multiplier = ARROW_GLOW
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var arrow := Node3D.new()
	arrow.name = "ZiplineArrow"
	root.add_child(arrow)
	# Sits just ahead of the post, on the floor, facing down the line (-Z of the node points along flat).
	arrow.position = Vector3(a.x, ARROW_Y, a.z) + flat * 1.2
	arrow.basis = Basis.looking_at(flat, Vector3.UP)
	for side in [-1.0, 1.0]:
		var q := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(0.18, 1.0)
		q.mesh = pm
		q.material_override = m
		q.position = Vector3(side * 0.3, 0.0, 0.0)
		q.rotation_degrees = Vector3(0.0, side * 45.0, 0.0)
		arrow.add_child(q)

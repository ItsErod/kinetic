class_name Zipline
extends Node3D
## Zipline prop built in code: two dark metal anchor posts with hazard yellow caps, a sagging cable made of
## 8 thin cylinder segments on a parabola, a cyan grab light strip at each end and an Area3D capsule along the
## cable that tells the ZiplineRide ability when the player is close.
## Use Zipline.build(parent, a, b) where a and b are the cable ends in the parent's space (the posts stand
## under them, with a support pylon down to the floor when an end is high). The ride works both ways.
## A Zipline made with new() and never given ends (hub_dressing placement) stays empty and inert.

const Tuning = preload("res://scripts/tuning.gd")
const MeshKit = preload("res://scripts/game/mesh_kit.gd")

const SEGMENTS := 8
const POST_SIZE := Vector3(0.25, 3.0, 0.25)
const POST_ABOVE_CABLE := 0.4        # post top sits this far above the cable end
const CAP_SIZE := Vector3(0.34, 0.12, 0.34)
const PYLON_SIZE := 0.35
const CABLE_RADIUS := 0.025
const STRIP_SIZE := Vector3(0.3, 0.06, 0.3)
const END_CLEARANCE := 0.8           # m kept clear of each post so the rider never hits it
const SAMPLES := 32
const DARK_METAL := Color(0.12, 0.13, 0.15)
const HAZARD := Color(1.0, 0.78, 0.08)
const GRAB_CYAN := Color(0.1, 0.9, 1.0)

var a := Vector3.ZERO
var b := Vector3.ZERO
var sag := 0.0
var length := 0.0
var area: Area3D = null
var _configured := false
var _built := false


static func build(parent: Node3D, from_point: Vector3, to_point: Vector3) -> Zipline:
	var z = (load("res://scripts/props/zipline.gd") as GDScript).new()
	z.name = "Zipline"
	z.configure(from_point, to_point)
	if parent != null:
		parent.add_child(z)
	return z


func configure(from_point: Vector3, to_point: Vector3) -> void:
	a = from_point
	b = to_point
	length = a.distance_to(b)
	sag = Tuning.ZIP_SAG_PER_M * length
	_configured = length > 0.5
	if _configured and is_inside_tree() and not _built:
		_build()


func _ready() -> void:
	if _configured and not _built:
		_build()


func is_ready() -> bool:
	return _built


## Unit vector from a to b (world space).
func dir() -> Vector3:
	var d := to_global(b) - to_global(a)
	if d.length_squared() < 0.000001:
		return Vector3.FORWARD
	return d.normalized()


## World point on the sagged cable, t from 0 (end a) to 1 (end b).
func point_at(t: float) -> Vector3:
	return to_global(_local_point(clampf(t, 0.0, 1.0)))


## World unit tangent at t, pointing from a toward b.
func tangent_at(t: float) -> Vector3:
	var e := 0.01
	var p0 := point_at(clampf(t - e, 0.0, 1.0))
	var p1 := point_at(clampf(t + e, 0.0, 1.0))
	var d := p1 - p0
	if d.length_squared() < 0.000001:
		return dir()
	return d.normalized()


## Closest t (0..1) on the cable to a world position.
func closest_t(pos: Vector3) -> float:
	var best_i := 0
	var best_d := INF
	for i in SAMPLES + 1:
		var d := point_at(float(i) / float(SAMPLES)).distance_squared_to(pos)
		if d < best_d:
			best_d = d
			best_i = i
	# Refine on the two segments next to the best sample.
	var best_t := float(best_i) / float(SAMPLES)
	for j in [best_i - 1, best_i]:
		if j < 0 or j >= SAMPLES:
			continue
		var t0 := float(j) / float(SAMPLES)
		var t1 := float(j + 1) / float(SAMPLES)
		var p0 := point_at(t0)
		var seg := point_at(t1) - p0
		var l2 := seg.length_squared()
		if l2 < 0.000001:
			continue
		var u := clampf((pos - p0).dot(seg) / l2, 0.0, 1.0)
		var t := lerpf(t0, t1, u)
		var d := point_at(t).distance_squared_to(pos)
		if d < best_d:
			best_d = d
			best_t = t
	return best_t


## Smallest and largest t a rider may hang at (keeps the body clear of the posts).
func ride_margin() -> float:
	if length <= 0.0:
		return 0.5
	return clampf(END_CLEARANCE / length, 0.0, 0.45)


## True when the body is inside the cable's detection capsule.
func is_near(body: Node) -> bool:
	if area == null or not (body is PhysicsBody3D):
		return false
	return area.overlaps_body(body)


func _local_point(t: float) -> Vector3:
	return a.lerp(b, t) + Vector3.DOWN * (sag * 4.0 * t * (1.0 - t))


# Build ------------------------------------------------------------------------------------------------------

func _build() -> void:
	_built = true
	add_to_group("ziplines")
	var metal := _mat(DARK_METAL, 0.0)
	metal.metallic = 0.7
	metal.roughness = 0.55
	var hazard := _mat(HAZARD, 0.0)
	var cyan := _mat(GRAB_CYAN, 3.0)
	var cable_mat := _mat(Color(0.05, 0.05, 0.06), 0.0)
	cable_mat.metallic = 0.8
	cable_mat.roughness = 0.35
	_build_anchor(a, metal, hazard, cyan)
	_build_anchor(b, metal, hazard, cyan)
	_build_cable(cable_mat)
	_build_area()


func _build_anchor(end: Vector3, metal: Material, hazard: Material, cyan: Material) -> void:
	var top_y := end.y + POST_ABOVE_CABLE
	var base_y := top_y - POST_SIZE.y
	var body := StaticBody3D.new()
	body.name = "Anchor"
	body.position = Vector3(end.x, base_y + POST_SIZE.y * 0.5, end.z)
	add_child(body)
	_box_mesh(body, POST_SIZE, Vector3.ZERO, metal)
	_box_shape(body, POST_SIZE, Vector3.ZERO)
	# Hazard yellow cap on top.
	_box_mesh(body, CAP_SIZE, Vector3(0.0, POST_SIZE.y * 0.5 + CAP_SIZE.y * 0.5, 0.0), hazard)
	# Cyan grab strip just under the cable end.
	_box_mesh(body, STRIP_SIZE, Vector3(0.0, end.y - body.position.y - 0.25, 0.0), cyan)
	# High ends get a support pylon down to the floor.
	if base_y > 0.05:
		var pylon := Vector3(PYLON_SIZE, base_y, PYLON_SIZE)
		var off := Vector3(0.0, -POST_SIZE.y * 0.5 - base_y * 0.5, 0.0)
		_box_mesh(body, pylon, off, metal)
		_box_shape(body, pylon, off)


func _build_cable(mat: Material) -> void:
	for i in SEGMENTS:
		var p0 := _local_point(float(i) / float(SEGMENTS))
		var p1 := _local_point(float(i + 1) / float(SEGMENTS))
		var seg := p1 - p0
		var seg_len := seg.length()
		if seg_len < 0.001:
			continue
		var cyl := CylinderMesh.new()
		cyl.top_radius = CABLE_RADIUS
		cyl.bottom_radius = CABLE_RADIUS
		cyl.height = seg_len + 0.02
		cyl.radial_segments = 5
		cyl.rings = 1
		var mi := MeshInstance3D.new()
		mi.name = "Cable%d" % i
		mi.mesh = cyl
		mi.material_override = mat
		mi.transform = MeshKit.along(seg, (p0 + p1) * 0.5)
		add_child(mi)


func _build_area() -> void:
	area = Area3D.new()
	area.name = "CableArea"
	area.collision_layer = 0
	area.collision_mask = 1
	area.monitorable = false
	var cap := CapsuleShape3D.new()
	cap.radius = Tuning.ZIP_ATTACH_RADIUS + sag + Tuning.ZIP_HANG_OFFSET * 0.5
	cap.height = length + cap.radius * 2.0
	var cs := CollisionShape3D.new()
	cs.shape = cap
	area.add_child(cs)
	# Capsule centred on the chord, lowered by half the sag so it hugs the curve.
	var mid := (a + b) * 0.5 + Vector3.DOWN * (sag * 0.5)
	area.transform = MeshKit.along(b - a, mid)
	add_child(area)


func _box_mesh(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var st := MeshKit.begin()
	MeshKit.rounded_box(st, Transform3D(Basis(), Vector3.ZERO), size, minf(0.02, size.y * 0.2), 1)
	var mi := MeshInstance3D.new()
	mi.mesh = MeshKit.finish(st)
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)


func _box_shape(parent: Node3D, size: Vector3, pos: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = pos
	parent.add_child(cs)


## PSX style material: flat albedo, nearest filtering, vertex lighting.
func _mat(color: Color, glow: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.roughness = 0.8
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m

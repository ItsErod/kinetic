extends Node3D
## KINETIC procedural neon signs: Label3D text with HDR emissive color, a dark backing panel, a glowing tube
## border, an optional OmniLight3D for color spill, and flicker modes (steady, buzz, broken).
## Wiring: add to main's PARTS ("res://scripts/hub/neon_signs.gd") or as a child of the hub. With auto_build on
## it builds the default red side set on the west wall (x = -60) and the blue side set on the east wall (x = +60)
## of the graybox hub. It joins group "neon_sign_builder"; every sign joins group "neon_signs" and has meta
## "team" ("red", "blue" or "") and "flicker". Build more with build_sign() or build_team_set().

signal sign_built(sign_node: Node3D)

const RED := Color("#ff2a3a")
const BLUE := Color("#2a7bff")
const MAGENTA := Color(1.0, 0.1, 0.8)
const CYAN := Color(0.1, 0.9, 1.0)
const FLICKER_MODES: Array[String] = ["steady", "buzz", "broken"]
## Default sets: [text, color, flicker]. Colors stay inside each team's family so sides read at a glance.
const RED_SET := [
	["RED SECTOR", RED, "steady"],
	["ARMORY", RED, "buzz"],
	["NO RETREAT", MAGENTA, "steady"],
	["VOLT BAR", RED, "broken"],
]
const BLUE_SET := [
	["BLUE SECTOR", BLUE, "steady"],
	["SYNC LAB", CYAN, "buzz"],
	["HOLD THE LINE", BLUE, "steady"],
	["DATA CAFE", CYAN, "broken"],
]

@export var auto_build := true
## Hub half size in meters; default sets sit on the walls at x = -half and x = +half.
@export var hub_half := 60.0
@export var sign_height := 5.2
@export var with_lights := true
## Glow strength of the text and tubes (HDR multiplier, the hub has glow on).
@export var energy := 3.0
@export var rng_seed := 0

var _signs: Array[Node3D] = []
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	add_to_group("neon_sign_builder")


func _ready() -> void:
	_rng.seed = rng_seed if rng_seed != 0 else randi()
	if auto_build:
		build_default_sets()


func build_default_sets() -> void:
	# West wall faces east (+X), east wall faces west (-X). Small inset so signs sit in front of the wall.
	build_team_set("red", Vector3(-hub_half + 0.35, sign_height, 0), 90.0)
	build_team_set("blue", Vector3(hub_half - 0.35, sign_height, 0), -90.0)


## Builds a team's preset signs spread along a wall. center is the middle of the row, yaw_deg the facing.
func build_team_set(team: String, center: Vector3, yaw_deg: float, spacing: float = 16.0) -> Array[Node3D]:
	var preset: Array = RED_SET if team == "red" else BLUE_SET
	var out: Array[Node3D] = []
	var along := Basis(Vector3.UP, deg_to_rad(yaw_deg)) * Vector3.RIGHT
	for i in preset.size():
		var offset := (float(i) - (preset.size() - 1) * 0.5) * spacing
		var pos := center + along * offset + Vector3.UP * (0.6 if i % 2 == 1 else 0.0)
		var s := build_sign(str(preset[i][0]), preset[i][1], pos, yaw_deg, 0.9, str(preset[i][2]))
		s.set_meta("team", team)
		out.append(s)
	return out


## Builds one sign and adds it as a child. height is the text height in meters.
func build_sign(text: String, color: Color, pos: Vector3, yaw_deg: float = 0.0, height: float = 0.8,
		flicker: String = "steady") -> Node3D:
	var root := Node3D.new()
	root.name = "Neon_" + text.to_pascal_case().validate_node_name()
	root.position = pos
	root.rotation_degrees = Vector3(0, yaw_deg, 0)
	root.add_to_group("neon_signs")
	root.set_meta("team", "")
	root.set_meta("flicker", flicker if FLICKER_MODES.has(flicker) else "steady")
	root.set_meta("color", color)
	root.set_meta("on", true)
	root.set_meta("level", 1.0)
	root.set_meta("phase", _rng.randf() * TAU)
	root.set_meta("dropout", 0.0)

	var label := Label3D.new()
	label.name = "Text"
	label.text = text
	label.font_size = 96
	label.outline_size = 18
	label.pixel_size = height / 96.0
	label.shaded = false
	label.double_sided = false
	label.modulate = _hdr(color, energy)
	label.outline_modulate = Color(color.r, color.g, color.b, 0.55)
	label.position = Vector3(0, 0, 0.06)
	root.add_child(label)

	var width := maxf(text.length(), 1) * height * 0.62 + height * 0.8
	var panel_h := height * 1.7
	var panel := MeshInstance3D.new()
	panel.name = "Panel"
	var pm := BoxMesh.new()
	pm.size = Vector3(width, panel_h, 0.06)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.03, 0.03, 0.04)
	pmat.roughness = 0.35
	pmat.metallic = 0.5
	pm.material = pmat
	panel.mesh = pm
	root.add_child(panel)

	var tube_mat := StandardMaterial3D.new()
	tube_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tube_mat.albedo_color = color
	tube_mat.emission_enabled = true
	tube_mat.emission = color
	tube_mat.emission_energy_multiplier = energy
	var tubes := Node3D.new()
	tubes.name = "Tubes"
	root.add_child(tubes)
	var t := 0.035
	for spec in [[Vector3(width - 0.1, t, t), Vector3(0, panel_h * 0.5 - 0.06, 0.05)],
			[Vector3(width - 0.1, t, t), Vector3(0, -panel_h * 0.5 + 0.06, 0.05)],
			[Vector3(t, panel_h - 0.1, t), Vector3(-width * 0.5 + 0.06, 0, 0.05)],
			[Vector3(t, panel_h - 0.1, t), Vector3(width * 0.5 - 0.06, 0, 0.05)]]:
		var tube := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = spec[0]
		tm.material = tube_mat
		tube.mesh = tm
		tube.position = spec[1]
		tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tubes.add_child(tube)
	root.set_meta("tube_material", tube_mat)

	if with_lights:
		var light := OmniLight3D.new()
		light.name = "Spill"
		light.light_color = color
		light.light_energy = 1.6
		light.omni_range = clampf(width * 0.9, 3.0, 9.0)
		light.position = Vector3(0, 0, 0.8)
		light.shadow_enabled = false
		root.add_child(light)

	add_child(root)
	_signs.append(root)
	_apply_level(root, 1.0)
	sign_built.emit(root)
	return root


func signs() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for s in _signs:
		if is_instance_valid(s):
			out.append(s)
	return out


func signs_for_team(team: String) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for s in signs():
		if str(s.get_meta("team", "")) == team:
			out.append(s)
	return out


## Turns a sign on or off (off keeps it built but dark).
func set_sign_on(sign_node: Node3D, on: bool) -> void:
	sign_node.set_meta("on", on)
	_apply_level(sign_node, 1.0 if on else 0.0)


func set_flicker(sign_node: Node3D, mode: String) -> void:
	if FLICKER_MODES.has(mode):
		sign_node.set_meta("flicker", mode)


## Current brightness of a sign, 0 (dark) to about 1.
static func level_of(sign_node: Node3D) -> float:
	return float(sign_node.get_meta("level", 0.0))


func _process(delta: float) -> void:
	tick(delta)


## Advances flicker on every sign. Public so tests can drive it.
func tick(delta: float) -> void:
	for s in signs():
		if not bool(s.get_meta("on", true)):
			continue
		var phase: float = float(s.get_meta("phase", 0.0)) + delta
		s.set_meta("phase", phase)
		var lvl := 1.0
		match str(s.get_meta("flicker", "steady")):
			"steady":
				lvl = 0.97 + 0.03 * sin(phase * 7.0)
			"buzz":
				lvl = 0.82 + 0.18 * sin(phase * 53.0) * sin(phase * 3.1)
			"broken":
				var drop: float = float(s.get_meta("dropout", 0.0)) - delta
				if drop <= 0.0 and _rng.randf() < delta * 1.2:
					drop = _rng.randf_range(0.04, 0.35)
				s.set_meta("dropout", drop)
				lvl = 0.08 if drop > 0.0 else 0.95
		_apply_level(s, lvl)


func _apply_level(s: Node3D, lvl: float) -> void:
	s.set_meta("level", lvl)
	var color: Color = s.get_meta("color", Color.WHITE)
	var label := s.get_node_or_null("Text") as Label3D
	if label != null:
		label.modulate = _hdr(color, energy * lvl) if lvl > 0.0 else Color(color.r * 0.15, color.g * 0.15, color.b * 0.15)
	var mat: Variant = s.get_meta("tube_material", null) if s.has_meta("tube_material") else null
	if mat is StandardMaterial3D:
		(mat as StandardMaterial3D).emission_energy_multiplier = energy * lvl
	var light := s.get_node_or_null("Spill") as OmniLight3D
	if light != null:
		light.light_energy = 1.6 * lvl


static func _hdr(c: Color, e: float) -> Color:
	var k := maxf(e / 3.0, 0.0) * 1.6
	return Color(c.r * k, c.g * k, c.b * k, 1.0)

extends Node3D
## KINETIC team light rig: a rim SpotLight3D behind the character and a fill OmniLight3D in front, tinted red or blue,
## with intensity presets and a short flicker when the character takes damage.
## Wiring: call TeamLightRig.attach(character, team) (const TeamLightRig = preload("res://scripts/fx/team_light_rig.gd")),
## or add it as a child of a character yourself. It joins group "team_light_rigs".
## The team comes from the attach() argument, else the character's meta "team", "team" property or team group.
## It follows team changes from a node in group "team_manager" (signal team_changed(member, old, new)) and
## flickers on the character's own "damaged" or "took_damage" signal when it has one.

signal flicker_finished()

const COLOR_RED := Color("#ff2a3a")
const COLOR_BLUE := Color("#2a7bff")
const COLOR_NEUTRAL := Color(0.85, 0.85, 0.9)
## preset -> [rim energy, fill energy, rim range, fill range]
const PRESETS := {
	"off": [0.0, 0.0, 4.0, 3.0],
	"subtle": [1.2, 0.25, 4.0, 2.5],
	"normal": [2.5, 0.5, 5.0, 3.0],
	"hero": [4.5, 0.9, 6.0, 3.5],
}

@export var team := ""
@export var preset := "normal"
## Height of the character's chest, the point the lights aim at.
@export var aim_height := 1.2
@export var flicker_time := 0.35
## How far energy may drop during a flicker, 0 to 1.
@export_range(0.0, 1.0) var flicker_depth := 0.8
@export var rng_seed := 0

var rim: SpotLight3D
var fill: OmniLight3D
var flickering := false

var _rim_base := 0.0
var _fill_base := 0.0
var _flicker_left := 0.0
var _rng := RandomNumberGenerator.new()


## Creates a rig as a child of the character and returns it.
static func attach(character: Node3D, team_name: String = "", preset_name: String = "normal") -> Node3D:
	var script: GDScript = load("res://scripts/fx/team_light_rig.gd")
	var rig: Node3D = script.new()
	rig.name = "TeamLightRig"
	rig.set("team", team_name)
	rig.set("preset", preset_name)
	character.add_child(rig)
	return rig


static func color_for(team_name: String) -> Color:
	if team_name == "red":
		return COLOR_RED
	if team_name == "blue":
		return COLOR_BLUE
	return COLOR_NEUTRAL


static func team_of(node: Node) -> String:
	if node == null:
		return ""
	if node.has_meta("team"):
		return str(node.get_meta("team"))
	var t: Variant = node.get("team")
	if t is String or t is StringName:
		return str(t)
	if node.is_in_group("team_red"):
		return "red"
	if node.is_in_group("team_blue"):
		return "blue"
	return ""


func _init() -> void:
	add_to_group("team_light_rigs")


func _ready() -> void:
	if rng_seed != 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()
	_build()
	var character := get_parent()
	if team == "":
		team = team_of(character)
	set_team(team)
	set_preset(preset)
	for sig in ["damaged", "took_damage"]:
		if character and character.has_signal(sig) and not character.is_connected(sig, _on_damaged):
			character.connect(sig, _on_damaged)
	var tm := get_tree().get_first_node_in_group("team_manager")
	if tm and tm.has_signal("team_changed") and not tm.is_connected("team_changed", _on_team_changed):
		tm.connect("team_changed", _on_team_changed)


func _process(delta: float) -> void:
	tick(delta)


func set_team(team_name: String) -> void:
	team = team_name
	if rim == null:
		return
	var c := color_for(team)
	rim.light_color = c
	# The fill is the team color pulled toward white so faces stay readable.
	fill.light_color = c.lerp(Color.WHITE, 0.45)


func set_preset(preset_name: String) -> bool:
	if not PRESETS.has(preset_name):
		return false
	preset = preset_name
	var p: Array = PRESETS[preset]
	_rim_base = p[0]
	_fill_base = p[1]
	if rim:
		rim.spot_range = p[2]
		fill.omni_range = p[3]
		_apply_energy(1.0, 1.0)
		rim.visible = _rim_base > 0.0
		fill.visible = _fill_base > 0.0
	return true


## Starts a damage flicker. A stronger hit (0 to 1) flickers deeper. Restarts if already flickering.
func flicker(strength: float = 1.0, duration: float = -1.0) -> void:
	if rim == null:
		return
	_flicker_left = duration if duration > 0.0 else flicker_time
	flickering = true
	set_meta("flicker_strength", clampf(strength, 0.0, 1.0))


## Advances the flicker. Called from _process, public so tests can drive it.
func tick(delta: float) -> void:
	if not flickering:
		return
	_flicker_left -= delta
	if _flicker_left <= 0.0:
		flickering = false
		_apply_energy(1.0, 1.0)
		flicker_finished.emit()
		return
	var depth := flicker_depth * float(get_meta("flicker_strength", 1.0))
	var k := 1.0 - depth * _rng.randf()
	# The rim stutters harder than the fill, like a damaged suit light.
	_apply_energy(k, lerpf(1.0, k, 0.5))


func rim_energy() -> float:
	return rim.light_energy if rim else 0.0


func fill_energy() -> float:
	return fill.light_energy if fill else 0.0


func _apply_energy(rim_k: float, fill_k: float) -> void:
	if rim == null:
		return
	rim.light_energy = _rim_base * rim_k
	fill.light_energy = _fill_base * fill_k


func _build() -> void:
	if rim != null:
		return
	var target := Vector3(0, aim_height, 0)
	rim = SpotLight3D.new()
	rim.name = "Rim"
	rim.position = Vector3(0, aim_height + 1.1, 1.3)
	rim.spot_angle = 35.0
	rim.spot_attenuation = 0.8
	rim.shadow_enabled = false
	rim.light_specular = 1.0
	add_child(rim)
	rim.look_at_from_position(rim.position, target, Vector3.UP)
	fill = OmniLight3D.new()
	fill.name = "Fill"
	fill.position = Vector3(0, aim_height - 0.2, -0.9)
	fill.shadow_enabled = false
	fill.light_specular = 0.2
	fill.omni_attenuation = 1.5
	add_child(fill)


func _on_damaged(_a: Variant = null, amount: Variant = null, _c: Variant = null, _d: Variant = null, _e: Variant = null) -> void:
	var strength := 1.0
	if amount is float or amount is int:
		strength = clampf(float(amount) / 50.0, 0.3, 1.0)
	flicker(strength)


func _on_team_changed(member: Variant = null, _old: Variant = null, new_team: Variant = "") -> void:
	if member is Node and member == get_parent() and new_team is String:
		set_team(new_team)

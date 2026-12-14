extends Node3D
## KINETIC soldier team effects (D35). A child of one third person soldier (game/soldier_body.gd); soldier_factory
## adds it in build_soldier. Group "soldier_team_fx".
##   set_team(team): team glow on the visor and strips plus a team fresnel rim, so friend and enemy read at speed.
##   flash_hit(strength): the glow goes white and fades back to the team colour over FX_FLASH_TIME.
##   set_dead(dead): the glow dims to grey, the faint team light goes off, and after the death animation the whole
##     body fades out (GeometryInstance3D.transparency). set_dead(false) brings everything back.
## A faint OmniLight3D (range 3) is on only for the FX_LIGHT_MAX soldiers nearest the active camera.
## Colours come from the team_manager node when one runs, else the same hex in FX_RED/FX_BLUE below.
## It changes emission colour, energy and the rim pass only, never albedo, so soldier_shading.gd (which keys on the
## band albedo) never sees a drift. When soldier_shading rewrites the strip or visor, the rim is put back.
## Hooks (all optional): the soldier's owners (parents up to 4) with "damaged" or "took_damage" call flash_hit, "died"
## calls set_dead(true), "respawned" or "spawned" call set_dead(false); died(runner, killer) on group "game_events"
## calls set_dead(true) when runner is one of the owners.
## Signals: flashed, died_dimmed, faded.

signal flashed(strength: float)
signal died_dimmed
signal faded

const DuetMaterials = preload("res://scripts/game/duet_materials.gd")
const SoldierShading = preload("res://scripts/game/soldier_shading.gd")

## Tuning (kept here; anim_tuning.gd has no FX_ block).
## Team colours used when no team_manager node is running (same hex as team_manager.gd).
const FX_RED := Color("#ff2a3a")
const FX_BLUE := Color("#2a7bff")
const FX_NONE := Color(0.75, 0.82, 0.9)
## Hit flash: white fading to the team colour over FX_FLASH_TIME, with this much extra emission energy at the start.
const FX_FLASH_TIME := 0.12
const FX_FLASH_BOOST := 4.0
## Team fresnel rim on the strips and visor (soldier_shading puts 0.22 on the armor; this reads stronger at speed).
const FX_RIM := 0.6
## Faint team light on the nearest soldiers only.
const FX_LIGHT_MAX := 6
const FX_LIGHT_RANGE := 3.0
const FX_LIGHT_ENERGY := 0.35
const FX_LIGHT_HEIGHT := 1.2
const FX_LIGHT_INTERVAL := 0.2
## Death: glow goes grey over FX_DEAD_DIM, then after FX_FADE_DELAY (the death animation) the body fades over FX_FADE_TIME.
const FX_DEAD_COLOR := Color(0.32, 0.33, 0.34)
const FX_DEAD_ENERGY := 0.15
const FX_DEAD_DIM := 0.4
const FX_FADE_DELAY := 0.9
const FX_FADE_TIME := 0.6
## How often the effect checks whether soldier_shading rewrote the strip or visor (then it puts its rim back).
const FX_RECHECK := 0.25

const GLOW_KEYS: Array[String] = ["strip", "visor"]
const OWNER_DEPTH := 4

var team := ""
var light: OmniLight3D
var dead := false

var _flash_left := 0.0
var _flash_strength := 0.0
var _dead_time := 0.0
var _fade := 0.0
var _faded_sent := false
var _base: Dictionary = {}       ## key -> [emission_enabled, energy, duet_kind]
var _recheck := 0.0
var _hooked: Dictionary = {}

static var _light_frame := -1
static var _light_clock := 0.0


func _init() -> void:
	name = "SoldierTeamFx"
	add_to_group("soldier_team_fx")
	light = OmniLight3D.new()
	light.name = "TeamLight"
	light.omni_range = FX_LIGHT_RANGE
	light.light_energy = FX_LIGHT_ENERGY
	light.shadow_enabled = false
	light.position = Vector3(0, FX_LIGHT_HEIGHT, 0)
	light.visible = false
	add_child(light)


func _ready() -> void:
	var body := soldier()
	if body == null:
		return
	if team == "":
		team = SoldierShading.team_of(body)
	if body.has_signal("team_changed") and not body.is_connected("team_changed", _on_body_team_changed):
		body.connect("team_changed", _on_body_team_changed)
	if not body.tree_entered.is_connected(_hook_owners):
		body.tree_entered.connect(_hook_owners)
	# Same render layer as the body (20 for third person), so layer checks and cameras treat it like the body.
	var geo := body.find_children("*", "GeometryInstance3D", true, false)
	if not geo.is_empty():
		light.layers = (geo[0] as VisualInstance3D).layers
	_capture()
	_apply_glow()
	_hook_owners()


func _process(delta: float) -> void:
	step(delta)


## The soldier this effect belongs to (its parent), or null.
func soldier() -> Node3D:
	return get_parent() as Node3D


## The team colour: team_manager's when it runs, else the FX_ hex.
func team_color() -> Color:
	if is_inside_tree():
		var tm := get_tree().get_first_node_in_group("team_manager")
		if tm != null and tm.has_method("color_for") and (team == "red" or team == "blue"):
			return tm.call("color_for", team)
	return color_of(team)


static func color_of(t: String) -> Color:
	if t == "red":
		return FX_RED
	if t == "blue":
		return FX_BLUE
	return FX_NONE


## Sets the team. The soldier's own team follows when it differs, so its bands and this glow always agree.
func set_team(new_team: String) -> void:
	team = new_team
	var body := soldier()
	if body != null and "team" in body and str(body.get("team")) != new_team:
		body.set("team", new_team)   # emits team_changed, which comes back to _on_body_team_changed
	_capture()
	_apply_glow()


## Starts the hit flash (strength 1 is a normal hit). Ignored while dead.
func flash_hit(strength: float = 1.0) -> void:
	if dead:
		return
	_flash_left = FX_FLASH_TIME
	_flash_strength = clampf(strength, 0.0, 2.0)
	_apply_glow()
	flashed.emit(_flash_strength)


func set_dead(on: bool) -> void:
	if on == dead:
		return
	dead = on
	_dead_time = 0.0
	_flash_left = 0.0
	if not on:
		_fade = 0.0
		_faded_sent = false
		_set_transparency(0.0)
	_apply_glow()


func is_flashing() -> bool:
	return _flash_left > 0.0


func fade_amount() -> float:
	return _fade


## Advances the flash, death dim and fade, and the shared light budget. Tests call it with their own delta.
func step(delta: float) -> void:
	_recheck -= delta
	if _recheck <= 0.0:
		_recheck = FX_RECHECK
		if _rewritten():
			_capture()
			_apply_glow()
	if _flash_left > 0.0:
		_flash_left = maxf(_flash_left - delta, 0.0)
		_apply_glow()
	if dead:
		var before := _dead_time
		_dead_time += delta
		if before < FX_DEAD_DIM:
			_apply_glow()
			if _dead_time >= FX_DEAD_DIM:
				died_dimmed.emit()
		var t := _dead_time - FX_FADE_DELAY
		if t > 0.0 and not _faded_sent:
			_fade = clampf(t / FX_FADE_TIME, 0.0, 1.0)
			_set_transparency(_fade)
			if _fade >= 1.0:
				_faded_sent = true
				faded.emit()
	_budget_lights(delta)


## Indexes of the max_n positions nearest to from (nearest first). Static so the budget can be tested alone.
static func pick_nearest(positions: Array[Vector3], from: Vector3, max_n: int) -> Array[int]:
	var idx: Array[int] = []
	for i in positions.size():
		idx.append(i)
	idx.sort_custom(func(a: int, b: int) -> bool:
		return positions[a].distance_squared_to(from) < positions[b].distance_squared_to(from))
	if idx.size() > max_n:
		idx.resize(max_n)
	return idx


## Turns the team light on for the nearest living soldiers only. Runs once per frame for all effects.
func update_lights(from: Vector3) -> int:
	var all: Array[Node3D] = []
	var pos: Array[Vector3] = []
	for n in get_tree().get_nodes_in_group("soldier_team_fx"):
		var fx := n as Node3D
		if fx == null or not fx.is_inside_tree():
			continue
		var l: Variant = fx.get("light")
		if l is OmniLight3D:
			(l as OmniLight3D).visible = false
		if fx.get("dead") == true or not fx.is_visible_in_tree():
			continue
		all.append(fx)
		pos.append(fx.global_position)
	var lit := 0
	for i in pick_nearest(pos, from, FX_LIGHT_MAX):
		var l: Variant = all[i].get("light")
		if l is OmniLight3D:
			(l as OmniLight3D).visible = true
			lit += 1
	return lit


func _budget_lights(delta: float) -> void:
	if not is_inside_tree():
		return
	var frame := Engine.get_process_frames()
	if frame == _light_frame:
		return
	_light_frame = frame
	_light_clock -= delta
	if _light_clock > 0.0:
		return
	_light_clock = FX_LIGHT_INTERVAL
	var cam := get_viewport().get_camera_3d()
	update_lights(cam.global_position if cam != null else global_position)


## Remembers each glow material's own emission state (what soldier_body or soldier_shading gave it).
func _capture() -> void:
	var body := soldier()
	_base.clear()
	if body == null or not body.has_method("material"):
		return
	for key in GLOW_KEYS:
		var m: Variant = body.call("material", key)
		if m is StandardMaterial3D:
			var sm: StandardMaterial3D = m
			_base[key] = [sm.emission_enabled, sm.emission_energy_multiplier, str(sm.get_meta("duet_kind", ""))]


func _rewritten() -> bool:
	var body := soldier()
	if body == null or not body.has_method("material"):
		return false
	for key in _base:
		var m: Variant = body.call("material", key)
		if m is StandardMaterial3D and str((m as StandardMaterial3D).get_meta("duet_kind", "")) != str(_base[key][2]):
			return true
	return false


## Writes emission and rim on the strip and visor for the current team, flash and death state.
func _apply_glow() -> void:
	var body := soldier()
	var c := team_color()
	light.light_color = c
	if body == null or not body.has_method("material"):
		return
	var k := _flash_left / FX_FLASH_TIME if _flash_left > 0.0 else 0.0
	var d := clampf(_dead_time / FX_DEAD_DIM, 0.0, 1.0) if dead else 0.0
	for key in _base:
		var m: Variant = body.call("material", key)
		if not (m is StandardMaterial3D):
			continue
		var sm: StandardMaterial3D = m
		var glows: bool = _base[key][0]
		var energy: float = _base[key][1]
		var base_col := c * DuetMaterials.VISOR_GLOW if key == "visor" else c
		if glows or k > 0.0:
			sm.emission_enabled = true
			var col := base_col.lerp(Color.WHITE, k * minf(_flash_strength, 1.0))
			var e := (energy if glows else 0.0) + FX_FLASH_BOOST * k * _flash_strength
			if dead:
				col = base_col.lerp(FX_DEAD_COLOR, d)
				e = lerpf(energy, energy * FX_DEAD_ENERGY, d)
			sm.emission = col
			sm.emission_energy_multiplier = e
		elif not glows:
			sm.emission_enabled = false
		var rim := DuetMaterials.set_rim(sm, team, FX_RIM * (1.0 - d))
		if rim != null:
			rim.set_shader_parameter("rim_color", c)


func _set_transparency(v: float) -> void:
	var body := soldier()
	if body == null:
		return
	for n in body.find_children("*", "GeometryInstance3D", true, false):
		(n as GeometryInstance3D).transparency = v
	light.visible = light.visible and v <= 0.0


func _on_body_team_changed(new_team: String) -> void:
	team = new_team
	_capture()
	_apply_glow()


## Connects damage, death and respawn signals on the soldier's owners and died on group game_events.
func _hook_owners() -> void:
	var body := soldier()
	if body == null or not body.is_inside_tree():
		return
	var owners: Array[Node] = []
	var p := body.get_parent()
	var depth := 0
	while p != null and depth < OWNER_DEPTH and p != get_tree().root:
		owners.append(p)
		p = p.get_parent()
		depth += 1
	for o in owners:
		_connect(o, "damaged", func() -> void: flash_hit(1.0))
		_connect(o, "took_damage", func() -> void: flash_hit(1.0))
		_connect(o, "died", func() -> void: set_dead(true))
		_connect(o, "respawned", func() -> void: set_dead(false))
		_connect(o, "spawned", func() -> void: set_dead(false))
	for ev in get_tree().get_nodes_in_group("game_events"):
		var e := ev as Node
		var key := "%d:game_died" % e.get_instance_id()
		if _hooked.has(key) or not e.has_signal("died") or SoldierShading._signal_args(e, "died") != 2:
			continue
		e.connect("died", _on_game_died)
		_hooked[key] = true


## Connects a no argument handler to any arity of the signal (extra arguments are dropped).
func _connect(node: Node, sig: String, handler: Callable) -> void:
	var key := "%d:%s" % [node.get_instance_id(), sig]
	if _hooked.has(key) or not node.has_signal(sig):
		return
	if sig == "died" and node.is_in_group("game_events"):
		return
	var argc := SoldierShading._signal_args(node, sig)
	node.connect(sig, handler.unbind(argc) if argc > 0 else handler)
	_hooked[key] = true


func _on_game_died(runner: Variant, _killer: Variant) -> void:
	var body := soldier()
	if body == null or not (runner is Node):
		return
	var r := runner as Node
	if r == body or r.is_ancestor_of(body):
		set_dead(true)

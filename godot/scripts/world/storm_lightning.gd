## Child of a Node3D in the world; joins group "storm_lightning".
extends Node3D

signal flash(strength: float)
signal thunder(delay: float)

var enabled := true
var min_interval: float = 12.0
var max_interval: float = 35.0

var _env: WorldEnvironment = null
var _env_cached := false
var _base_ambient: float = 1.0
var _flash_light: DirectionalLight3D = null
var _timer: Timer = null
var _busy := false


func _ready() -> void:
	add_to_group("storm_lightning")
	if DisplayServer.get_name() == "headless":
		return
	_find_env()
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(_on_timer_timeout)
	add_child(_timer)
	_schedule_next()


func _find_env() -> void:
	_env_cached = true
	var root := get_tree().root
	_env = _find_env_recursive(root)
	if _env != null and _env.environment != null:
		_base_ambient = _env.environment.ambient_light_energy


func _find_env_recursive(node: Node) -> WorldEnvironment:
	if node is WorldEnvironment:
		return node as WorldEnvironment
	for child in node.get_children():
		var found := _find_env_recursive(child)
		if found != null:
			return found
	return null


func _schedule_next() -> void:
	if _timer == null:
		return
	var wait := randf_range(min_interval, max_interval)
	_timer.wait_time = wait
	_timer.start()


func _on_timer_timeout() -> void:
	if not enabled:
		_schedule_next()
		return
	trigger(1.0)
	_schedule_next()


func trigger(strength: float = 1.0) -> void:
	if not enabled or DisplayServer.get_name() == "headless":
		return
	if _busy:
		return
	_busy = true
	flash.emit(strength)
	_do_flash(strength)
	var delay := randf_range(1.0, 6.0)
	thunder.emit(delay)
	await get_tree().create_timer(0.3).timeout
	_busy = false


func _do_flash(strength: float) -> void:
	# Ambient light flicker on the WorldEnvironment.
	if _env != null and _env.environment != null:
		var env := _env.environment
		var target := _base_ambient + 1.2 * strength
		var tw := create_tween()
		tw.tween_property(env, "ambient_light_energy", target, 0.08)
		tw.tween_property(env, "ambient_light_energy", _base_ambient, 0.06)
		tw.tween_property(env, "ambient_light_energy", target * 0.8, 0.08)
		tw.tween_property(env, "ambient_light_energy", _base_ambient, 0.03)
		tw.kill()

	# Short-lived directional light flash.
	if _flash_light == null:
		_flash_light = DirectionalLight3D.new()
		_flash_light.light_energy = 0.0
		_flash_light.light_color = Color(0.75, 0.85, 1.0)
		_flash_light.shadow_enabled = false
		add_child(_flash_light)
	_flash_light.rotation = Vector3(deg_to_rad(-75.0), 0.0, 0.0)
	_flash_light.light_energy = 0.8 * strength
	var tw2 := create_tween()
	tw2.tween_property(_flash_light, "light_energy", 0.0, 0.15)
	tw2.kill()

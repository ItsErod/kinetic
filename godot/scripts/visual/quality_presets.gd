extends Node
## Graphics quality presets (job c98, inbox M24). A part in main.gd PARTS, group "quality_presets".
## apply("Low" | "Medium" | "High" | "Ultra") sets the rendering quality on the first WorldEnvironment it finds,
## the root viewport and the shadow atlases. It changes quality only, never the look values that world_look.gd owns
## (fog density, ssao radius and intensity, colours). The choice is saved in user://graphics.cfg and applied on launch.
## Low is the GTX 1660 90 fps target from 00-vision.md. High is the c91 and c92 settings.
## Every call is null safe: with no WorldEnvironment yet, the viewport parts apply now and the environment parts
## apply when a WorldEnvironment enters the tree.

signal preset_changed(name: String)

const CFG_PATH := "user://graphics.cfg"
const CFG_SECTION := "graphics"
const DEFAULT_PRESET := "High"
const NAMES: Array[String] = ["Low", "Medium", "High", "Ultra"]

## One dictionary per preset. Keys:
## msaa (0 off, 2, 4), fxaa, taa, dir_shadow, pos_shadow, sdfgi, sdfgi_cascades, sdfgi_min_cell, ssao, ssao_quality
## (0 to 4, RenderingServer.EnvironmentSSAOQuality), ssil, ssil_quality, ssr, ssr_steps, fog, fog_size, fog_depth.
const PRESETS := {
	"Low": {
		"msaa": 0, "fxaa": true, "taa": false, "dir_shadow": 1024, "pos_shadow": 1024,
		"sdfgi": false, "sdfgi_cascades": 4, "sdfgi_min_cell": 0.2,
		"ssao": false, "ssao_quality": 0, "ssil": false, "ssil_quality": 0,
		"ssr": false, "ssr_steps": 32, "fog": false, "fog_size": 64, "fog_depth": 32,
	},
	"Medium": {
		"msaa": 2, "fxaa": false, "taa": false, "dir_shadow": 2048, "pos_shadow": 2048,
		"sdfgi": false, "sdfgi_cascades": 4, "sdfgi_min_cell": 0.2,
		"ssao": true, "ssao_quality": 1, "ssil": false, "ssil_quality": 0,
		"ssr": false, "ssr_steps": 48, "fog": true, "fog_size": 64, "fog_depth": 32,
	},
	"High": {
		"msaa": 2, "fxaa": false, "taa": true, "dir_shadow": 4096, "pos_shadow": 4096,
		"sdfgi": true, "sdfgi_cascades": 4, "sdfgi_min_cell": 0.2,
		"ssao": true, "ssao_quality": 3, "ssil": true, "ssil_quality": 3,
		"ssr": true, "ssr_steps": 96, "fog": true, "fog_size": 96, "fog_depth": 64,
	},
	"Ultra": {
		"msaa": 4, "fxaa": false, "taa": true, "dir_shadow": 8192, "pos_shadow": 8192,
		"sdfgi": true, "sdfgi_cascades": 6, "sdfgi_min_cell": 0.2,
		"ssao": true, "ssao_quality": 4, "ssil": true, "ssil_quality": 4,
		"ssr": true, "ssr_steps": 128, "fog": true, "fog_size": 128, "fog_depth": 128,
	},
}

## Tests point this somewhere else so they never touch the player's file.
var cfg_path := CFG_PATH
## False in tests that only want to read values back.
var apply_on_ready := true

var _preset := DEFAULT_PRESET
var _env_done: Array[Environment] = []


func _ready() -> void:
	add_to_group("quality_presets")
	get_tree().node_added.connect(_on_node_added)
	if apply_on_ready:
		apply.call_deferred(load_saved(), false)


## The canonical name for a preset ("low" and "LOW" give "Low"), or "" when unknown.
static func normalize(preset: String) -> String:
	for n in NAMES:
		if n.to_lower() == preset.strip_edges().to_lower():
			return n
	return ""


## The settings dictionary of a preset, or an empty one.
static func settings_of(preset: String) -> Dictionary:
	var n := normalize(preset)
	return PRESETS[n] if n != "" else {}


static func index_of(preset: String) -> int:
	return NAMES.find(normalize(preset))


func get_preset() -> String:
	return _preset


## The saved preset, or the default when nothing valid is saved.
func load_saved() -> String:
	var cf := ConfigFile.new()
	if cf.load(cfg_path) != OK:
		return DEFAULT_PRESET
	var n := normalize(str(cf.get_value(CFG_SECTION, "preset", DEFAULT_PRESET)))
	return n if n != "" else DEFAULT_PRESET


## Applies a preset everywhere it can and saves it. Returns false for an unknown name (nothing changes).
func apply(preset: String, save: bool = true) -> bool:
	var n := normalize(preset)
	if n == "":
		push_warning("quality_presets: unknown preset '%s'" % preset)
		return false
	var changed := n != _preset
	_preset = n
	_env_done.clear()
	var s: Dictionary = PRESETS[n]
	_apply_viewport(s)
	_apply_shadows(s)
	var env := find_environment()
	if env != null:
		apply_environment(env, s)
		_env_done.append(env)
	if save:
		var cf := ConfigFile.new()
		cf.load(cfg_path)
		cf.set_value(CFG_SECTION, "preset", n)
		cf.save(cfg_path)
	if changed:
		preset_changed.emit(n)
	return true


## The environment of the first WorldEnvironment in the tree, else the root world's environment, else null.
func find_environment() -> Environment:
	if not is_inside_tree():
		return null
	var root := get_tree().root
	var found := root.find_children("*", "WorldEnvironment", true, false)
	for w in found:
		var we := w as WorldEnvironment
		if we != null and we.environment != null:
			return we.environment
	if root.world_3d != null and root.world_3d.environment != null:
		return root.world_3d.environment
	return null


## Sets the quality fields of one Environment. Static so tests and other parts can use it.
static func apply_environment(env: Environment, s: Dictionary) -> void:
	if env == null or s.is_empty():
		return
	env.sdfgi_enabled = bool(s["sdfgi"])
	env.sdfgi_cascades = int(s["sdfgi_cascades"])
	env.sdfgi_min_cell_size = float(s["sdfgi_min_cell"])
	env.ssao_enabled = bool(s["ssao"])
	env.ssil_enabled = bool(s["ssil"])
	env.ssr_enabled = bool(s["ssr"])
	env.ssr_max_steps = int(s["ssr_steps"])
	env.volumetric_fog_enabled = bool(s["fog"])
	RenderingServer.environment_set_ssao_quality(int(s["ssao_quality"]) as RenderingServer.EnvironmentSSAOQuality,
		true, 0.5, 2, 50.0, 300.0)
	RenderingServer.environment_set_ssil_quality(int(s["ssil_quality"]) as RenderingServer.EnvironmentSSILQuality,
		true, 0.5, 4, 50.0, 300.0)
	RenderingServer.environment_set_volumetric_fog_volume_size(int(s["fog_size"]), int(s["fog_depth"]))


func _apply_viewport(s: Dictionary) -> void:
	if not is_inside_tree():
		return
	var vp := get_tree().root
	var m: int = int(s["msaa"])
	vp.msaa_3d = Viewport.MSAA_4X if m >= 4 else (Viewport.MSAA_2X if m >= 2 else Viewport.MSAA_DISABLED)
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if bool(s["fxaa"]) else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.use_taa = bool(s["taa"])
	vp.positional_shadow_atlas_size = int(s["pos_shadow"])


func _apply_shadows(s: Dictionary) -> void:
	RenderingServer.directional_shadow_atlas_set_size(int(s["dir_shadow"]), true)


func _on_node_added(node: Node) -> void:
	var we := node as WorldEnvironment
	if we == null:
		return
	# The environment resource is usually set before the node enters the tree, but wait a frame to be sure.
	_apply_late.call_deferred(we)


func _apply_late(we: WorldEnvironment) -> void:
	if not is_instance_valid(we) or we.environment == null or _env_done.has(we.environment):
		return
	apply_environment(we.environment, PRESETS[_preset])
	_env_done.append(we.environment)


## Headless check used by the unit test: every preset has every key, and the order runs cheap to expensive.
static func self_test() -> bool:
	var keys: Array = PRESETS["High"].keys()
	for n in NAMES:
		var s: Dictionary = PRESETS[n]
		for k in keys:
			if not s.has(k):
				return false
	var ok := true
	for i in range(1, NAMES.size()):
		var a: Dictionary = PRESETS[NAMES[i - 1]]
		var b: Dictionary = PRESETS[NAMES[i]]
		ok = ok and int(b["dir_shadow"]) >= int(a["dir_shadow"]) and int(b["ssr_steps"]) >= int(a["ssr_steps"])
	return ok and normalize("low") == "Low" and normalize("bogus") == ""

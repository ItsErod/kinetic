extends Node
## KINETIC viewmodel render pass (rerouted job c95, inbox M9). Draws the first person arms and weapon (visual layer 18,
## AnimTuning.SHADE_VM_LAYER, moved there by game/fp_shading.gd) with their own camera at a narrower fov, in an overlay
## on top of the world, so the weapon is not stretched by the wide gameplay fov and never clips into walls.
##
## How: a SubViewport that shares the world (same lights, sun, sky ambient and reflection probes, so the viewmodel is
## lit like the scene) with a transparent background, a Camera3D that copies the player camera's transform every
## frame and sees only layer 18, and a SubViewportContainer on a CanvasLayer below the HUD. The player camera stops
## drawing layer 18. The overlay camera uses a copy of the world Environment with fog, volumetric fog and screen space
## effects off, so the transparent background stays clear; ambient still comes from the sky.
## While this node exists, fp_shading.gd skips its wall lowering (there is nothing to clip any more).
##
## Also: the viewmodel muzzle flash light gets the brief's range (AnimTuning.VM_FLASH_RANGE). The sight dot takes the
## team colour through the sight_dot preset in duet_materials.gd, and the team rim on the arms comes from fp_shading.gd.
##
## Wiring: PARTS entry "res://scripts/game/viewmodel_camera.gd" (after fp_shading.gd). Joins group "viewmodel_camera".
## Talks to other parts only through groups: player_camera and viewmodel_arms.
## API: enabled (set false to fall back to drawing the viewmodel in the main camera), vm_camera(), overlay_active(),
## fov_for(main_fov) (static), refresh_environment().

const AnimTuning = preload("res://scripts/game/anim_tuning.gd")

signal overlay_changed(active: bool)

var enabled := true:
	set(v):
		enabled = v
		_sync_active()

var main_camera: Camera3D = null
var layer: CanvasLayer
var container: SubViewportContainer
var viewport: SubViewport
var camera: Camera3D

var _env_src: Environment = null
var _active := false
var _vm: Node = null


func _init() -> void:
	name = "ViewmodelCamera"
	add_to_group(AnimTuning.SHADE_VM_CAMERA_GROUP)
	process_priority = 60   # after the player camera and the viewmodel have moved this frame


func _ready() -> void:
	layer = CanvasLayer.new()
	layer.name = "ViewmodelLayer"
	layer.layer = AnimTuning.VM_OVERLAY_CANVAS_LAYER
	add_child(layer)
	container = SubViewportContainer.new()
	container.name = "ViewmodelContainer"
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(container)
	viewport = SubViewport.new()
	viewport.name = "ViewmodelViewport"
	viewport.transparent_bg = true
	viewport.own_world_3d = false
	viewport.handle_input_locally = false
	viewport.gui_disable_input = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.msaa_3d = get_viewport().msaa_3d if get_viewport() != null else Viewport.MSAA_DISABLED
	container.add_child(viewport)
	camera = Camera3D.new()
	camera.name = "ViewmodelCam"
	camera.cull_mask = 1 << (AnimTuning.SHADE_VM_LAYER - 1)
	camera.fov = AnimTuning.VM_OVERLAY_FOV
	camera.near = AnimTuning.VM_OVERLAY_NEAR
	camera.far = AnimTuning.VM_OVERLAY_FAR
	camera.current = true
	viewport.add_child(camera)
	layer.visible = false


func _process(_delta: float) -> void:
	if main_camera == null or not is_instance_valid(main_camera) or not main_camera.is_inside_tree():
		main_camera = get_tree().get_first_node_in_group("player_camera") as Camera3D
	_sync_active()
	if not _active:
		return
	follow()
	refresh_environment()
	_tune_viewmodel()


func vm_camera() -> Camera3D:
	return camera


func overlay_active() -> bool:
	return _active


## The overlay fov for a given main camera fov: the narrow viewmodel fov, or the main fov when that is narrower (ADS
## zoom past it), so aiming still magnifies the weapon a little.
static func fov_for(main_fov: float) -> float:
	return minf(AnimTuning.VM_OVERLAY_FOV, main_fov)


## Copies the player camera's pose to the overlay camera.
func follow() -> void:
	if camera == null or main_camera == null:
		return
	camera.global_transform = main_camera.global_transform
	camera.fov = fov_for(main_camera.fov)
	camera.h_offset = main_camera.h_offset
	camera.v_offset = main_camera.v_offset


## Keeps the overlay environment a clear copy of the world environment (rebuilt when the world one changes).
func refresh_environment() -> void:
	var src := _world_environment()
	if src == _env_src and camera.environment != null:
		return
	_env_src = src
	camera.environment = overlay_environment(src)


## A copy of env for the overlay: same tonemap, exposure, ambient and reflections, but a clear background and no fog,
## volumetric fog, glow or screen space effects (those belong to the world pass and would fill the clear background).
static func overlay_environment(env: Environment) -> Environment:
	var e: Environment = env.duplicate() if env != null else Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	if env != null and env.sky != null and env.ambient_light_source != Environment.AMBIENT_SOURCE_COLOR \
			and env.ambient_light_source != Environment.AMBIENT_SOURCE_DISABLED:
		e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	if env != null and env.sky != null and env.reflected_light_source != Environment.REFLECTION_SOURCE_DISABLED:
		e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.fog_enabled = false
	e.volumetric_fog_enabled = false
	e.glow_enabled = false
	e.ssr_enabled = false
	e.ssao_enabled = false
	e.ssil_enabled = false
	e.sdfgi_enabled = false
	e.set_meta("duet_viewmodel_env", true)
	return e


func _world_environment() -> Environment:
	if main_camera != null and main_camera.environment != null:
		return main_camera.environment
	var w := get_viewport().find_world_3d() if get_viewport() != null else null
	if w != null and w.environment != null:
		return w.environment
	return null


func _sync_active() -> void:
	if layer == null:
		return
	var want := enabled and main_camera != null and is_instance_valid(main_camera) and main_camera.is_inside_tree()
	if want == _active:
		return
	_active = want
	layer.visible = want
	var bit := 1 << (AnimTuning.SHADE_VM_LAYER - 1)
	if main_camera != null and is_instance_valid(main_camera):
		if want:
			main_camera.cull_mask &= ~bit
		else:
			main_camera.cull_mask |= bit
	overlay_changed.emit(want)


## Muzzle flash range on the player's viewmodel (duck typed, the viewmodel file is not edited).
func _tune_viewmodel() -> void:
	if _vm == null or not is_instance_valid(_vm):
		_vm = get_tree().get_first_node_in_group("viewmodel_arms")
		if _vm == null:
			return
	var light: Variant = _vm.get("muzzle_light") if "muzzle_light" in _vm else null
	if light is OmniLight3D:
		var l := light as OmniLight3D
		l.omni_range = AnimTuning.VM_FLASH_RANGE
		l.shadow_enabled = false


func _exit_tree() -> void:
	if main_camera != null and is_instance_valid(main_camera):
		main_camera.cull_mask |= 1 << (AnimTuning.SHADE_VM_LAYER - 1)
	_active = false

extends Node3D
## KINETIC wrist tablet device (rerouted job c50, inbox M10): a rugged dark frame, a screen quad that shows a
## 1280 x 800 SubViewport through shaders/tablet_screen.gdshader, and mouse, key and joypad forwarding into it.
##
## Device space (the wrist socket convention): origin at the centre of the back plate, +Z out of the screen toward the
## viewer, +Y up the screen, +X right. The screen quad faces +Z.
##
## API:
##   signal screen_ready                       emitted once the viewport and screen exist
##   var viewport: SubViewport                 1280 x 800, UPDATE_ALWAYS
##   var ui_root: Control                      "UIRoot", full rect; pages go here (tablet_ui.gd or page_status.gd)
##   func set_model_path(path)                 swap point: instance a GLB or scene with a Marker3D "ScreenAnchor", else
##                                             the code built frame (a missing file falls back quietly)
##   func set_screen_size(size_m), screen_size_m() -> Vector2
##   func forward_mouse(camera, event) -> bool  ray through event.position, analytic quad hit, pushes the event into
##                                             the viewport at the hit pixel; true when it hit
##   func get_cursor_pixel() -> Vector2        last hit pixel, or (-1, -1)
##   func set_active(on), is_active()          when active, key and joypad events are forwarded to the viewport
##   func screen_xform() -> Transform3D        global transform of the screen quad
##   func set_flash(v), set_brightness(v)      shader controls (play transition, screen off)
##   func set_frame_visible(on)                hide the frame (the rig does, for the wrist hologram)
##   static func self_test() -> bool           runs tablet_math.self_test() (plus the device's own checks in tests)
## Built in code. No class_name (preload this file).

const TabletMath = preload("res://scripts/tablet/tablet_math.gd")
const TabletTuning = preload("res://scripts/tablet/tablet_tuning.gd")
const DuetMaterials = preload("res://scripts/game/duet_materials.gd")
const SCREEN_SHADER := "res://shaders/tablet_screen.gdshader"

signal screen_ready

var viewport: SubViewport
var ui_root: Control
var screen: MeshInstance3D
var screen_anchor: Node3D
var body: Node3D
var cursor: Control
var model_path := ""
var frame_visible := true

var _screen_size := TabletTuning.SCREEN_M
var _screen_mat: ShaderMaterial
var _cursor_px := Vector2(-1, -1)
## Actions whose keys are not forwarded to the screen while active (set by the in game tablet, c55).
var skip_actions: PackedStringArray = PackedStringArray()
var _active := false


class CursorRing:
	extends Control
	var radius := 11.0
	var width := 2.5
	var color := Color(0.3, 0.9, 1.0)

	func _init() -> void:
		name = "CursorRing"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(radius * 2.0 + 4.0, radius * 2.0 + 4.0)
		visible = false
		z_index = 100

	func place(px: Vector2) -> void:
		position = px - size * 0.5
		visible = px.x >= 0.0
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		draw_arc(c, radius, 0.0, TAU, 40, color, width, true)
		draw_circle(c, 1.6, color)


func _init() -> void:
	name = "TabletDevice"
	add_to_group("tablet_device")


func _ready() -> void:
	_build_viewport()
	screen_anchor = Node3D.new()
	screen_anchor.name = "ScreenAnchorDefault"
	add_child(screen_anchor)
	screen = MeshInstance3D.new()
	screen.name = "Screen"
	screen.mesh = QuadMesh.new()
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_screen_mat = ShaderMaterial.new()
	if ResourceLoader.exists(SCREEN_SHADER):
		_screen_mat.shader = load(SCREEN_SHADER)
	_screen_mat.set_shader_parameter("screen_tex", viewport.get_texture())
	_screen_mat.set_shader_parameter("emission_energy", TabletTuning.SCREEN_EMISSION)
	_screen_mat.set_shader_parameter("scanline", TabletTuning.SCREEN_SCANLINE)
	_screen_mat.set_shader_parameter("scanlines", TabletTuning.SCREEN_SCANLINES)
	_screen_mat.set_shader_parameter("streak", TabletTuning.SCREEN_STREAK)
	screen.material_override = _screen_mat
	screen_anchor.add_child(screen)
	set_model_path(model_path if model_path != "" else TabletTuning.MODEL_PATH)
	screen_ready.emit()


func _build_viewport() -> void:
	viewport = SubViewport.new()
	viewport.name = "ScreenViewport"
	viewport.size = TabletTuning.SCREEN_PX
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.transparent_bg = false
	viewport.handle_input_locally = true
	viewport.gui_embed_subwindows = true
	viewport.disable_3d = true
	add_child(viewport)
	ui_root = Control.new()
	ui_root.name = "UIRoot"
	ui_root.size = Vector2(TabletTuning.SCREEN_PX)
	ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_PASS
	viewport.add_child(ui_root)
	var ring := CursorRing.new()
	ring.radius = TabletTuning.CURSOR_RADIUS
	ring.width = TabletTuning.CURSOR_WIDTH
	ring.size = Vector2(ring.radius * 2.0 + 4.0, ring.radius * 2.0 + 4.0)
	cursor = ring
	viewport.add_child(cursor)


## Swap point. A loadable scene (GLB or tscn) at path becomes the body, and the screen quad moves to its Marker3D
## named "ScreenAnchor" (or stays at the default anchor when it has none). Otherwise the code built frame is used.
func set_model_path(path: String) -> void:
	model_path = path
	if body != null and is_instance_valid(body):
		body.queue_free()
		body = null
	var anchor: Node3D = null
	if path != "" and ResourceLoader.exists(path):
		var res: Resource = load(path)
		if res is PackedScene:
			var inst := (res as PackedScene).instantiate()
			if inst is Node3D:
				body = inst
				body.name = "Model"
				add_child(body)
				anchor = body.find_child("ScreenAnchor", true, false) as Node3D
			elif inst != null:
				inst.free()
	if body == null:
		body = _build_frame()
		add_child(body)
	body.visible = frame_visible
	if screen == null:
		return
	var parent: Node3D = anchor if anchor != null else screen_anchor
	if screen.get_parent() != parent:
		screen.get_parent().remove_child(screen)
		parent.add_child(screen)
	_apply_screen_size()


## Shows or hides the frame (the body). The screen stays. The rig hides it when the screen is a wrist hologram.
func set_frame_visible(on: bool) -> void:
	frame_visible = on
	if body != null and is_instance_valid(body):
		body.visible = on
	_apply_screen_size()


func uses_primitive() -> bool:
	return body != null and body.has_meta("tablet_primitive")


func set_screen_size(size_m: Vector2) -> void:
	_screen_size = Vector2(maxf(size_m.x, 0.001), maxf(size_m.y, 0.001))
	if body != null and uses_primitive():
		body.queue_free()
		body = _build_frame()
		body.visible = frame_visible
		add_child(body)
	_apply_screen_size()


func screen_size_m() -> Vector2:
	return _screen_size


func screen_xform() -> Transform3D:
	return screen.global_transform if screen != null and screen.is_inside_tree() else global_transform


func _apply_screen_size() -> void:
	if screen == null:
		return
	(screen.mesh as QuadMesh).size = _screen_size
	# The screen sits just in front of the frame face on the primitive, flush at the anchor on a model or without a
	# frame (the hologram), so the device origin is the screen plane.
	var on_frame := frame_visible and uses_primitive() and screen.get_parent() == screen_anchor
	screen.position = Vector3(0, 0, TabletTuning.FRAME_DEPTH_M + 0.0006) if on_frame else Vector3.ZERO


## Rugged frame: back plate, bezel bars, corner bumpers and a strap mount. Dark matte presets, no emission (the screen
## is the item's one bright part).
func _build_frame() -> Node3D:
	var root := Node3D.new()
	root.name = "Frame"
	root.set_meta("tablet_primitive", true)
	var b := TabletTuning.FRAME_BORDER_M
	var d := TabletTuning.FRAME_DEPTH_M
	var w := _screen_size.x + b * 2.0
	var h := _screen_size.y + b * 2.0
	var shell := DuetMaterials.make("weapon_polymer", "")
	var rubber := DuetMaterials.make("rubber", "")
	var metal := DuetMaterials.make("aluminum", "")
	_box(root, "Back", Vector3(w, h, d), Vector3(0, 0, d * 0.5), shell)
	for side in [-1.0, 1.0]:
		_box(root, "BezelX" + str(int(side)), Vector3(b, h, 0.004), Vector3(side * (w - b) * 0.5, 0, d + 0.002), shell)
		_box(root, "BezelY" + str(int(side)), Vector3(w, b, 0.004), Vector3(0, side * (h - b) * 0.5, d + 0.002), shell)
	for cx in [-1.0, 1.0]:
		for cy in [-1.0, 1.0]:
			_box(root, "Bumper", Vector3(0.018, 0.018, d + 0.006), Vector3(cx * w * 0.5, cy * h * 0.5, d * 0.5), rubber)
	_box(root, "Mount", Vector3(w * 0.5, h * 0.4, 0.008), Vector3(0, 0, -0.004), metal)
	return root


func _box(parent: Node3D, n: String, s: Vector3, p: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.name = n
	var bm := BoxMesh.new()
	bm.size = s
	mi.mesh = bm
	mi.position = p
	mi.material_override = m
	parent.add_child(mi)


## Casts the camera ray through event.position onto the screen quad. On a hit, pushes a copy of the event into the
## viewport at the hit pixel, moves the cursor ring and returns true. Scale on the device (the rig scales it to frame
## the screen) is undone by the inverse transform in ray_hit_quad, so the local quad size is used.
func forward_mouse(camera: Camera3D, event: InputEventMouse) -> bool:
	if camera == null or event == null or viewport == null or screen == null:
		return false
	var origin := camera.project_ray_origin(event.position)
	var dir := camera.project_ray_normal(event.position)
	var hit := TabletMath.ray_hit_quad(origin, dir, screen_xform(), _screen_size)
	if not bool(hit.hit):
		_cursor_px = Vector2(-1, -1)
		(cursor as CursorRing).place(_cursor_px)
		return false
	_cursor_px = TabletMath.uv_to_pixel(hit.uv, Vector2(viewport.size))
	(cursor as CursorRing).place(_cursor_px)
	var ev := event.duplicate() as InputEventMouse
	ev.position = _cursor_px
	ev.global_position = _cursor_px
	viewport.push_input(ev, true)
	return true


func get_cursor_pixel() -> Vector2:
	return _cursor_px


func set_active(on: bool) -> void:
	_active = on
	if not on:
		_cursor_px = Vector2(-1, -1)
		if cursor != null:
			(cursor as CursorRing).place(_cursor_px)


func is_active() -> bool:
	return _active


## True when the event matches one of skip_actions (c55: movement keys stay with the player while the tablet is up).
func is_skipped(event: InputEvent) -> bool:
	if not (event is InputEventKey):
		return false
	for a in skip_actions:
		if InputMap.has_action(a) and event.is_action(a, true):
			return true
	return false


func _input(event: InputEvent) -> void:
	if not _active or viewport == null:
		return
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion \
			or event is InputEventAction:
		if is_skipped(event):
			return
		viewport.push_input(event)


func set_flash(v: float) -> void:
	if _screen_mat != null:
		_screen_mat.set_shader_parameter("flash", clampf(v, 0.0, 1.0))


func set_brightness(v: float) -> void:
	if _screen_mat != null:
		_screen_mat.set_shader_parameter("brightness", clampf(v, 0.0, 1.0))


## Shows a single page in UIRoot (used until tablet_ui.gd takes over). Removes what was there.
func show_page(page: Control) -> void:
	for c in ui_root.get_children():
		c.queue_free()
	if page != null:
		page.set_anchors_preset(Control.PRESET_FULL_RECT)
		ui_root.add_child(page)


static func self_test() -> bool:
	return TabletMath.self_test()

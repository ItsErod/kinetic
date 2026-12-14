extends CanvasLayer

# Toggleable full screen PSX post process: low virtual resolution, ordered dither, color quantize.

var enabled := true
var _rect: ColorRect = null


func _ready() -> void:
	layer = 100
	add_to_group("psx_post")
	_rect = ColorRect.new()
	_rect.name = "PSXRect"
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader = load("res://shaders/psx_post.gdshader")
	if shader != null:
		var mat := ShaderMaterial.new()
		mat.shader = shader
		_rect.material = mat
	add_child(_rect)
	var start_on := true
	if OS.get_cmdline_user_args().has("--psx=0"):
		start_on = false
	set_enabled(start_on)


func set_enabled(on: bool) -> void:
	enabled = on
	if _rect != null:
		_rect.visible = on
	var vp := get_viewport()
	if vp != null:
		vp.scaling_3d_scale = 0.5 if on else 1.0
	print("PSX look: on" if on else "PSX look: off")


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("psx_toggle"):
		set_enabled(not enabled)

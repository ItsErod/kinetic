extends Label
## Child of a loading screen CanvasLayer; cycles lore lines every interval seconds.

@export var interval: float = 4.0
@export var seed: int = 0

var _lines: Array = []
var _idx: int = 0
var _fade: float = 1.0
var _timer: float = 0.0
var _fade_time: float = 0.4
var _fading: bool = false
var _has_data: bool = false

const FADE_TIME: float = 0.4
const LORE_PATH: String = "res://godot/scripts/data/lore/loading_text.gd"


func _ready() -> void:
	add_to_group("loading_lore_label")
	_load_lore()
	_apply_style()
	_apply_text()
	_timer = interval
	_fade = 1.0
	_fading = false


func _process(delta: float) -> void:
	if not _has_data:
		modulate.a = 0.0
		return
	_timer -= delta
	if _timer <= 0.0:
		_next_line()
		_timer = interval
	if _fading:
		_fade_time -= delta
		if _fade_time <= 0.0:
			_fade_time = FADE_TIME
			_fade = 1.0
			_fading = false
		else:
			_fade = _fade_time / FADE_TIME
		modulate.a = _fade


func _load_lore() -> void:
	if not ResourceLoader.exists(LORE_PATH):
		_has_data = false
		_lines = []
		return
	var script: GDScript = load(LORE_PATH)
	if script == null:
		_has_data = false
		_lines = []
		return
	var obj: Object = script.new()
	if obj == null:
		_has_data = false
		_lines = []
		return
	if not obj.has_method("pick"):
		_has_data = false
		_lines = []
		return
	var result: Variant = obj.pick(seed, 12)
	if result is Array:
		_lines = result
		_has_data = _lines.size() > 0
	else:
		_lines = []
		_has_data = false
	if _has_data:
		_idx = 0


func _apply_style() -> void:
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_theme_font_size_override("font_size", 14)
	add_theme_color_override("font_color", Color(0.92, 0.92, 0.92, 1.0))
	add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.5))
	add_theme_constant_override("shadow_offset_x", 1)
	add_theme_constant_override("shadow_offset_y", 1)
	add_theme_constant_override("line_spacing", 4)
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	custom_minimum_size = Vector2(480, 40)
	modulate.a = 1.0


func _apply_text() -> void:
	if not _has_data or _lines.is_empty():
		text = ""
		return
	var line: String = str(_lines[_idx % _lines.size()])
	text = line


func _next_line() -> void:
	if not _has_data or _lines.is_empty():
		return
	_idx = (_idx + 1) % _lines.size()
	_apply_text()
	_fade = 0.0
	_fade_time = FADE_TIME
	_fading = true
	modulate.a = 0.0

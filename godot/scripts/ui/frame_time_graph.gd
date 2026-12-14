## Child of a CanvasLayer or Control; call set_graph_visible(true) to show.
class_name FrameTimeGraph
extends Control

@export var width_px: int = 240
@export var height_px: int = 60
@export var show_labels: bool = true

const CAPACITY: int = 240
const BUDGET_240: float = 4.17
const BUDGET_120: float = 8.33

var _ring: PackedFloat32Array = PackedFloat32Array()
var _head: int = 0
var _count: int = 0
var _visible: bool = false
var _avg_ms: float = 0.0
var _worst_ms: float = 0.0

func _ready() -> void:
	_ring.resize(CAPACITY)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(width_px, height_px)
	size = Vector2(width_px, height_px)

func set_graph_visible(v: bool) -> void:
	_visible = v
	visible = v

func _process(_delta: float) -> void:
	if not _visible:
		return
	var ms: float = Time.get_ticks_msec() - 0.0
	# Use the actual frame delta from the engine for accuracy.
	ms = get_process_delta_time() * 1000.0
	_ring[_head] = ms
	_head = (_head + 1) % CAPACITY
	if _count < CAPACITY:
		_count += 1
	_compute_stats()
	queue_redraw()

func _compute_stats() -> void:
	var sum: float = 0.0
	var worst: float = 0.0
	for i in _count:
		var v: float = _ring[i]
		sum += v
		if v > worst:
			worst = v
	_avg_ms = sum / float(_count)
	_worst_ms = worst

func _draw() -> void:
	var w: float = float(width_px)
	var h: float = float(height_px)
	var max_ms: float = max(_worst_ms, BUDGET_120) * 1.2
	if max_ms <= 0.0:
		max_ms = BUDGET_120

	# Background.
	draw_rect(Rect2(0, 0, w, h), Color(0.06, 0.07, 0.09, 0.85))

	# Budget lines.
	var y240: float = h - (BUDGET_240 / max_ms) * h
	var y120: float = h - (BUDGET_120 / max_ms) * h
	draw_line(Vector2(0, y240), Vector2(w, y240), Color(1.0, 0.25, 0.2, 0.4), 1.0)
	draw_line(Vector2(0, y120), Vector2(w, y120), Color(0.25, 0.55, 1.0, 0.4), 1.0)

	# Polyline of frame times.
	if _count > 1:
		var pts: PackedVector2Array = PackedVector2Array()
		var step: float = w / float(CAPACITY - 1)
		for i in _count:
			var idx: int = (_head - _count + i + CAPACITY) % CAPACITY
			var x: float = float(i) * step
			var y: float = h - (_ring[idx] / max_ms) * h
			pts.append(Vector2(x, y))
		draw_polyline(pts, Color(0.9, 0.9, 0.9, 0.8), 1.0)

	# Labels.
	if show_labels:
		var font: Font = ThemeDB.fallback_font
		var fs: int = 10
		draw_string(font, Vector2(4, 12), "avg %.2f  worst %.2f" % [_avg_ms, _worst_ms], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.9, 0.9, 0.9, 0.9))
		draw_string(font, Vector2(4, h - 4), "240fps %.2f  120fps %.2f" % [BUDGET_240, BUDGET_120], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.6, 0.6, 0.6, 0.7))

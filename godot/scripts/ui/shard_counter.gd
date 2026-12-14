class_name ShardCounter
extends CanvasLayer
## Top-right "SHARDS n/12" counter for HubDataShards (found through group "data_shards").
## On pickup it slides in, shows the lore line under the counter, then fades to idle alpha.
## On a full set it shows an "ARCHIVE COMPLETE" centre toast and flashes the counter gold.
## Stays hidden when no HubDataShards node exists.

const Tuning = preload("res://scripts/tuning.gd")
const THEME_PATH := "res://scripts/tablet/tablet_theme.gd"
const MARGIN := 18.0
const SLIDE_PX := 40.0
const SLIDE_TIME := 0.18
const FADE_TIME := 0.6
const FIND_TRIES := 10

var _box: VBoxContainer
var _counter: Label
var _lore: Label
var _toast: Label
var _hub: Node
var _text_color := Color(0.92, 0.94, 0.96)
var _muted_color := Color(0.55, 0.6, 0.66)
var _tw: Tween
var _toast_tw: Tween
var _tries := 0
var _home_x := NAN


func _ready() -> void:
	name = "ShardCounter"
	layer = 20
	if ResourceLoader.exists(THEME_PATH):
		var th = load(THEME_PATH)
		if th != null:
			var c = th.get("TEXT")
			if c is Color:
				_text_color = c
			var m = th.get("MUTED")
			if m is Color:
				_muted_color = m
	_build()
	visible = false
	call_deferred("_find_hub")


func _build() -> void:
	var root := Control.new()
	root.name = "Root"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_box = VBoxContainer.new()
	_box.name = "Box"
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_box.offset_left = -420.0 - MARGIN
	_box.offset_right = -MARGIN
	_box.offset_top = MARGIN
	_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	root.add_child(_box)
	_counter = _label(22, _text_color, HORIZONTAL_ALIGNMENT_RIGHT)
	_counter.name = "Counter"
	_box.add_child(_counter)
	_lore = _label(16, _muted_color, HORIZONTAL_ALIGNMENT_RIGHT)
	_lore.name = "Lore"
	_lore.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lore.custom_minimum_size = Vector2(420.0, 0.0)
	_lore.modulate.a = 0.0
	_box.add_child(_lore)
	_toast = _label(48, Tuning.SHARD_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_toast.name = "Toast"
	_toast.set_anchors_preset(Control.PRESET_CENTER)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.grow_vertical = Control.GROW_DIRECTION_BOTH
	_toast.offset_left = -400.0
	_toast.offset_right = 400.0
	_toast.offset_top = -40.0
	_toast.offset_bottom = 40.0
	_toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast.text = "ARCHIVE COMPLETE"
	_toast.visible = false
	root.add_child(_toast)


func _label(size: int, color: Color, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l


func _find_hub() -> void:
	if not is_inside_tree():
		return
	_hub = get_tree().get_first_node_in_group("data_shards")
	if _hub == null:
		_tries += 1
		if _tries < FIND_TRIES:
			get_tree().create_timer(0.2).timeout.connect(_find_hub)
		return
	if _hub.has_signal("shard_collected"):
		_hub.connect("shard_collected", _on_shard_collected)
	if _hub.has_signal("all_shards_collected"):
		_hub.connect("all_shards_collected", _on_all_collected)
	var c := 0
	var t := Tuning.SHARD_COUNT_TARGET
	if _hub.has_method("count"):
		c = int(_hub.call("count"))
	if _hub.has_method("total"):
		t = int(_hub.call("total"))
	_set_count(c, t)
	visible = true
	_box.modulate.a = Tuning.SHARD_COUNTER_IDLE_ALPHA


func _set_count(c: int, t: int) -> void:
	_counter.text = "SHARDS %d/%d" % [c, t]


func _on_shard_collected(id: String, c: int, t: int) -> void:
	_set_count(c, t)
	var line := "FRAGMENT RECOVERED"
	if _hub != null and _hub.has_method("lore_line"):
		line = String(_hub.call("lore_line", id))
	_lore.text = line
	visible = true
	if _tw != null and _tw.is_valid():
		_tw.kill()
	if is_nan(_home_x):
		_home_x = _box.position.x
	_box.position.x = _home_x + SLIDE_PX
	var target_x := _home_x
	_tw = create_tween()
	_tw.set_parallel(true)
	_tw.tween_property(_box, "position:x", target_x, SLIDE_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tw.tween_property(_box, "modulate:a", 1.0, SLIDE_TIME)
	_tw.tween_property(_lore, "modulate:a", 1.0, SLIDE_TIME)
	_tw.chain().tween_interval(Tuning.SHARD_LORE_SHOW_TIME)
	_tw.chain().tween_property(_lore, "modulate:a", 0.0, FADE_TIME)
	_tw.parallel().tween_property(_box, "modulate:a", Tuning.SHARD_COUNTER_IDLE_ALPHA, FADE_TIME)


func _on_all_collected() -> void:
	_toast.visible = true
	_toast.modulate.a = 0.0
	_toast.scale = Vector2.ONE
	if _toast_tw != null and _toast_tw.is_valid():
		_toast_tw.kill()
	_toast_tw = create_tween()
	_toast_tw.tween_property(_toast, "modulate:a", 1.0, 0.25)
	_toast_tw.tween_interval(2.5)
	_toast_tw.tween_property(_toast, "modulate:a", 0.0, 0.8)
	_toast_tw.tween_callback(func(): _toast.visible = false)
	# Gold flash on the counter, then settle on gold to mark the full set.
	var flash := create_tween()
	for i in 3:
		flash.tween_callback(_counter.add_theme_color_override.bind("font_color", Tuning.SHARD_GOLD))
		flash.tween_interval(0.15)
		flash.tween_callback(_counter.add_theme_color_override.bind("font_color", _text_color))
		flash.tween_interval(0.15)
	flash.tween_callback(_counter.add_theme_color_override.bind("font_color", Tuning.SHARD_GOLD))

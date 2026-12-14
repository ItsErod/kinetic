class_name HubDataShards
extends Node3D
## Twelve DataShard collectibles on the hub's high routes. Session-only progress (no profile_store /
## stats_tracker, those are Duet-owned). Joins group "data_shards" so ShardCounter can find it.
## Coordinates come from hub_builder.gd (floor y 0, parkour lane walls 6 m tall at x +-5, doorways at
## x +-12 z 6), hub_catwalks.gd (decks at y 4 along x, z +-2.5), hub_ziplines.gd (cable ends),
## hub_jump_pads.gd (pad spots and launch speeds), hub_glass_panes.gd (pane spots) and hub_columns.gd
## (8 m columns on the +-40 grid). "course" entries are in hub space assuming the course sits at
## Tuning.COURSE_ORIGIN; at runtime they follow the live parkour course node if it moved.

signal shard_collected(id: String, count: int, total: int)
signal all_shards_collected()

const Tuning = preload("res://scripts/tuning.gd")
const DataShardScript = preload("res://scripts/props/data_shard.gd")
const LORE_CODEX_PATH := "res://scripts/data/lore/lore_codex.gd"
const PROP_TEXT_PATH := "res://scripts/data/lore/prop_text.gd"
const FALLBACK_LINE := "FRAGMENT RECOVERED"
const LORE_MAX_CHARS := 90

const SHARD_SPOTS := [
	# Catwalks: deck y 4, one metre above the deck.
	{"id": "catwalk_west", "pos": Vector3(-35.0, 5.0, 1.2), "lore_key": "place_hub"},
	{"id": "catwalk_mid", "pos": Vector3(-8.0, 5.0, -1.2), "lore_key": "term_relay"},
	{"id": "catwalk_east", "pos": Vector3(38.0, 5.0, 1.2), "lore_key": "term_uplink"},
	# Zipline ends: under the north floor end of line 1, and the wall-top end of line 4.
	{"id": "zip_north_drop", "pos": Vector3(-44.0, 1.3, -46.0), "lore_key": "place_loading_dock"},
	{"id": "zip_wall_top", "pos": Vector3(54.0, 6.4, -56.5), "lore_key": "place_kestrel_station"},
	# Jump pad apexes: PadZipline (~7.5 m apex) and the flow loop arc between the two loop pads (~2.9 m).
	{"id": "pad_zipline_apex", "pos": Vector3(-20.0, 7.6, 2.4), "lore_key": "faction_kestrel_tactical"},
	{"id": "pad_loop_apex", "pos": Vector3(24.0, 3.4, -2.0), "lore_key": "faction_nfr"},
	# Behind breakable glass: west doorway pane, and the course east wall run lane pane.
	{"id": "glass_door_west", "pos": Vector3(-12.0, 1.2, 7.8), "lore_key": "term_codex"},
	{"id": "glass_course_lane", "pos": Vector3(54.75, 1.2, -3.2), "lore_key": "faction_bastion_security",
		"anchor": "course"},
	# Wall run strip ends: course east lane exit, and the north end of the hub lane's first west wall.
	{"id": "wallrun_course_end", "pos": Vector3(54.75, 2.4, 4.0), "lore_key": "person_dax_renner",
		"anchor": "course"},
	{"id": "wallrun_lane_end", "pos": Vector3(-3.2, 2.6, -21.8), "lore_key": "person_elias_crane"},
	# Secret: on top of an 8 m column (hub_columns.gd grid, the tallest standing pieces).
	{"id": "secret_column", "pos": Vector3(-40.0, 8.7, -40.0), "lore_key": "secret_archive_root"},
]

var collected: Dictionary = {}
var _shards: Dictionary = {}  # id -> DataShard


func _ready() -> void:
	name = "HubDataShards"
	add_to_group("data_shards")
	# Wait a frame so the parkour course has placed itself.
	call_deferred("_spawn_all")


func total() -> int:
	return SHARD_SPOTS.size()


func count() -> int:
	return collected.size()


func _spawn_all() -> void:
	if not is_inside_tree():
		return
	var course := get_tree().get_first_node_in_group("parkour_course") as Node3D
	for spot in SHARD_SPOTS:
		var id: String = spot["id"]
		var pos: Vector3 = spot["pos"]
		if String(spot.get("anchor", "")) == "course" and course != null and course.is_inside_tree():
			pos = course.global_transform * (pos - Tuning.COURSE_ORIGIN)
		var shard: Area3D = DataShardScript.new()
		shard.name = "Shard_" + id
		shard.set("shard_id", id)
		shard.set("lore_key", String(spot["lore_key"]))
		add_child(shard)
		shard.global_position = pos
		shard.connect("collected", _on_shard_collected)
		_shards[id] = shard
	if SHARD_SPOTS.size() != Tuning.SHARD_COUNT_TARGET:
		push_warning("[data_shards] %d spots, target %d" % [SHARD_SPOTS.size(), Tuning.SHARD_COUNT_TARGET])
	print("[data_shards] placed %d" % _shards.size())


func _on_shard_collected(id: String) -> void:
	if collected.has(id):
		return
	collected[id] = true
	_shards.erase(id)
	shard_collected.emit(id, collected.size(), total())
	if collected.size() >= total():
		all_shards_collected.emit()


## Lore line for a shard id: lore_codex entry (title + first sentence), then prop_text, then the generic line.
func lore_line(id: String) -> String:
	var key := ""
	for spot in SHARD_SPOTS:
		if spot["id"] == id:
			key = String(spot["lore_key"])
			break
	if key == "":
		return FALLBACK_LINE
	if ResourceLoader.exists(LORE_CODEX_PATH):
		var codex = load(LORE_CODEX_PATH)
		if codex != null and codex.has_method("get_entry"):
			var e = codex.get_entry(key)
			if e is Dictionary and not (e as Dictionary).is_empty():
				return _format_entry(e)
	if ResourceLoader.exists(PROP_TEXT_PATH):
		var pt = load(PROP_TEXT_PATH)
		if pt != null and pt.has_method(key):
			var v = pt.call(key)
			if v is String and (v as String) != "":
				return v
	return FALLBACK_LINE


func _format_entry(e: Dictionary) -> String:
	var title := String(e.get("title", "")).to_upper()
	var body := String(e.get("body", ""))
	var dot := body.find(". ")
	if dot >= 0:
		body = body.substr(0, dot + 1)
	if body.length() > LORE_MAX_CHARS:
		body = body.substr(0, LORE_MAX_CHARS - 3) + "..."
	if title == "":
		return body if body != "" else FALLBACK_LINE
	return title + ": " + body

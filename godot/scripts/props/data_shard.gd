class_name DataShard
extends Area3D
## Glowing collectible "data shard": a flat shaded octahedron (6 verts) with an unshaded cyan material,
## a small omni light and a sphere trigger. Spins and bobs. When the player walks into it, it emits
## collected(shard_id), plays a rising arpeggio (sfx_recipes, silent without it), pops, sparks and frees.

signal collected(shard_id: String)

const Tuning = preload("res://scripts/tuning.gd")
const RECIPES_PATH := "res://scripts/audio/sfx_recipes.gd"
const SIZE := 0.22  # half height of the octahedron
const SPARK_COUNT := 12

@export var shard_id: String = ""
@export var lore_key: String = ""

var _visual: Node3D
var _mesh: MeshInstance3D
var _light: OmniLight3D
var _base_y := 0.0
var _t := 0.0
var _taken := false


func _ready() -> void:
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = 0xFFFFFFFF
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	_mesh = MeshInstance3D.new()
	_mesh.name = "Octahedron"
	_mesh.mesh = build_octahedron(SIZE)
	_mesh.material_override = _make_material()
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual.add_child(_mesh)
	_light = OmniLight3D.new()
	_light.name = "Glow"
	_light.light_color = Tuning.SHARD_EMISSION
	_light.omni_range = Tuning.SHARD_LIGHT_RANGE
	_light.light_energy = Tuning.SHARD_LIGHT_ENERGY
	_light.shadow_enabled = false
	add_child(_light)
	var col := CollisionShape3D.new()
	col.name = "Trigger"
	var sphere := SphereShape3D.new()
	sphere.radius = Tuning.SHARD_TRIGGER_RADIUS
	col.shape = sphere
	add_child(col)
	_base_y = _visual.position.y
	_t = randf() * 10.0
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if _taken:
		return
	_t += delta
	_visual.rotation.y = wrapf(_visual.rotation.y + deg_to_rad(Tuning.SHARD_SPIN_DEG_PER_S) * delta, 0.0, TAU)
	_visual.position.y = _base_y + sin(_t * TAU * Tuning.SHARD_BOB_HZ) * Tuning.SHARD_BOB_AMPLITUDE


## 6 vertex octahedron, 8 faces, flat normals per face (vertices are split per face for the normals,
## but there are only 6 distinct corner positions).
static func build_octahedron(r: float) -> ArrayMesh:
	var top := Vector3(0.0, r * 1.4, 0.0)
	var bot := Vector3(0.0, -r * 1.4, 0.0)
	var ring := [Vector3(r, 0.0, 0.0), Vector3(0.0, 0.0, -r), Vector3(-r, 0.0, 0.0), Vector3(0.0, 0.0, r)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var a: Vector3 = ring[i]
		var b: Vector3 = ring[(i + 1) % 4]
		_tri(st, top, b, a)
		_tri(st, bot, a, b)
	return st.commit()


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := (b - a).cross(c - a).normalized()
	for v in [a, b, c]:
		st.set_normal(n)
		st.add_vertex(v)


func _make_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Tuning.SHARD_EMISSION
	m.emission_enabled = true
	m.emission = Tuning.SHARD_EMISSION
	m.emission_energy_multiplier = 2.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return m


func _on_body_entered(body: Node3D) -> void:
	if _taken or body == null or not body.is_in_group("player"):
		return
	collect()


## Public so tests and debug tools can collect a shard without a body.
func collect() -> void:
	if _taken:
		return
	_taken = true
	set_deferred("monitoring", false)
	collected.emit(shard_id)
	_play_arpeggio()
	_spawn_sparks()
	if _light != null:
		_light.visible = false
	var half := Tuning.SHARD_POP_TIME * 0.5
	var tw := create_tween()
	tw.tween_property(_visual, "scale", Vector3.ONE * 1.6, half * 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_visual, "scale", Vector3.ONE * 0.001, half * 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_interval(0.6)  # let the sparks and the sound finish before freeing
	tw.tween_callback(queue_free)


func _play_arpeggio() -> void:
	if not ResourceLoader.exists(RECIPES_PATH):
		return
	var recipes = load(RECIPES_PATH)
	if recipes == null or not recipes.has_method("thump") or not recipes.has_method("mix"):
		return
	# Rising minor-ish arpeggio: four short sine blips a step apart.
	var notes := [660.0, 784.0, 988.0, 1319.0]
	var streams: Array = []
	var offsets: Array = []
	for i in notes.size():
		var f: float = notes[i]
		streams.append(recipes.thump(f, f * 1.02, 0.12, 2.0))
		offsets.append(i * 0.055)
	var stream = recipes.mix(streams, offsets)
	if not (stream is AudioStream):
		return
	var p := AudioStreamPlayer3D.new()
	p.name = "ShardChime"
	p.stream = stream
	p.volume_db = -6.0
	p.unit_size = 6.0
	if AudioServer.get_bus_index("SFX") >= 0:
		p.bus = "SFX"
	add_child(p)
	p.play()


func _spawn_sparks() -> void:
	var p := CPUParticles3D.new()
	p.name = "Sparks"
	p.one_shot = true
	p.emitting = false
	p.amount = SPARK_COUNT
	p.lifetime = 0.5
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 4.0
	p.gravity = Vector3(0.0, -6.0, 0.0)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 1.0
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * 0.05
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Tuning.SHARD_EMISSION
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	bm.material = m
	p.mesh = bm
	add_child(p)
	p.restart()

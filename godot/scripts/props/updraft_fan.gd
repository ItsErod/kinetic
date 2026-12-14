class_name UpdraftFan
extends Node3D
## Vertical updraft column built in code: a 12-sided floor housing with a hazard stripe rim, four
## spinning blades, a faint additive air column with upward scrolling bands, rising streak particles
## and an Area3D cylinder. Bodies in group "player" or "bot" inside the column get a steady upward
## lift that fades toward the top, and downward speed is damped so dropping into a fan catches you.
## Unlike JumpPad (one instant launch) the lift is continuous, so bodies can hover or climb.

signal body_lifted(body)

const Tuning = preload("res://scripts/tuning.gd")

const SIDES := 12
const HOUSING_H := 0.3
const HOUSING_WALL := 0.18
const RIM_H := 0.06
const STRIPE_YELLOW := Color(1.0, 0.8, 0.1)
const STRIPE_BLACK := Color(0.05, 0.05, 0.05)
const HOUSING_COLOR := Color(0.2, 0.205, 0.21)
const BLADE_COLOR := Color(0.32, 0.33, 0.35)
const COLUMN_COLOR := Color(0.85, 0.87, 0.88)
const PARTICLES := 24
const PARTICLE_LIFETIME := 1.1
const FLOOR_POP_SPEED := 2.0  # minimum rise speed given to a grounded body so it leaves the floor
const WHOOSH_SECONDS := 1.5
const WHOOSH_RATE := 22050
const WHOOSH_MIN_DB := -30.0
const WHOOSH_MAX_DB := -8.0

const COLUMN_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.55, 0.9, 1.0, 1.0);
uniform float alpha = 0.08;
uniform float scroll_speed = 1.6;
void fragment() {
	float v = UV.y - TIME * scroll_speed;
	float bands = 0.55 + 0.45 * sin(v * 6.2831 * 1.5 + UV.x * 6.2831 * 3.0);
	float fade = (1.0 - UV2.y) * smoothstep(0.0, 0.08, UV2.y);
	ALBEDO = tint.rgb;
	ALPHA = clamp(alpha * bands * fade * 3.0, 0.0, 1.0);
}
"""

@export var height: float = Tuning.UPDRAFT_DEFAULT_HEIGHT
@export var radius: float = Tuning.UPDRAFT_DEFAULT_RADIUS

var _pivot: Node3D
var _area: Area3D
var _audio: AudioStreamPlayer3D
var _bodies: Dictionary = {}  # instance id -> CharacterBody3D currently in the column


static func create(pos: Vector3, h: float, r: float) -> UpdraftFan:
	var fan := UpdraftFan.new()
	fan.height = maxf(h, 1.0)
	fan.radius = maxf(r, 0.4)
	fan.position = pos
	return fan


func _ready() -> void:
	add_to_group("updraft_fans")
	_build_housing()
	_build_blades()
	_build_column()
	_build_particles()
	_build_trigger()
	_build_audio()


func _process(delta: float) -> void:
	if _pivot != null:
		_pivot.rotate_y(TAU * Tuning.UPDRAFT_BLADE_SPIN_RPS * delta)
	_update_audio()


func _physics_process(delta: float) -> void:
	if _bodies.is_empty():
		return
	for id in _bodies.keys():
		var body = _bodies[id]
		if body == null or not is_instance_valid(body) or not (body as Node).is_inside_tree():
			_bodies.erase(id)
			continue
		_lift(body as CharacterBody3D, delta)


func _lift(body: CharacterBody3D, delta: float) -> void:
	var local_y := to_local(body.global_position).y
	var strength := lerpf(1.0, Tuning.UPDRAFT_TOP_FALLOFF, clampf(local_y / height, 0.0, 1.0))
	var v := body.velocity
	if v.y < 0.0:
		v.y *= Tuning.UPDRAFT_FALL_DAMP
	# The body applies its own gravity; the column cancels it in proportion to strength and pushes
	# up by UPDRAFT_ACCEL on top, so the lift wins low in the column and fades out near the top.
	var lift := (Tuning.GRAVITY + Tuning.UPDRAFT_ACCEL) * strength * delta
	if v.y < Tuning.UPDRAFT_MAX_RISE_SPEED:
		v.y = minf(v.y + lift, Tuning.UPDRAFT_MAX_RISE_SPEED)
	if body.is_on_floor() and v.y < FLOOR_POP_SPEED:
		v.y = FLOOR_POP_SPEED
	body.velocity = v
	body_lifted.emit(body)


# Build ------------------------------------------------------------------------------------------------------

func _unshaded(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	return m


func _build_housing() -> void:
	var outer := CSGCylinder3D.new()
	outer.name = "Housing"
	outer.radius = radius + HOUSING_WALL
	outer.height = HOUSING_H
	outer.sides = SIDES
	outer.position.y = HOUSING_H * 0.5
	outer.material = _unshaded(HOUSING_COLOR)
	var inner := CSGCylinder3D.new()
	inner.operation = CSGShape3D.OPERATION_SUBTRACTION
	inner.radius = radius
	inner.height = HOUSING_H + 0.1
	inner.sides = SIDES
	outer.add_child(inner)
	add_child(outer)
	# Grate floor inside the ring (slightly below the rim so the blades read above it).
	var grate := CSGCylinder3D.new()
	grate.name = "Grate"
	grate.radius = radius
	grate.height = 0.04
	grate.sides = SIDES
	grate.position.y = 0.02
	grate.material = _unshaded(Color(0.08, 0.08, 0.09))
	add_child(grate)
	# Hazard rim: one flat segment per side, alternating yellow and black.
	var yellow := _unshaded(STRIPE_YELLOW)
	var black := _unshaded(STRIPE_BLACK)
	var mid_r := radius + HOUSING_WALL * 0.5
	var side_len := 2.0 * (radius + HOUSING_WALL) * tan(PI / SIDES)
	for i in SIDES:
		var a := TAU * (float(i) + 0.5) / SIDES
		var seg := MeshInstance3D.new()
		seg.name = "Rim%d" % i
		var box := BoxMesh.new()
		box.size = Vector3(side_len, RIM_H, HOUSING_WALL)
		box.material = yellow if i % 2 == 0 else black
		seg.mesh = box
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		seg.position = Vector3(sin(a) * mid_r, HOUSING_H + RIM_H * 0.5, cos(a) * mid_r)
		seg.rotation.y = a
		add_child(seg)


func _build_blades() -> void:
	_pivot = Node3D.new()
	_pivot.name = "BladePivot"
	_pivot.position.y = HOUSING_H * 0.6
	add_child(_pivot)
	var mat := _unshaded(BLADE_COLOR)
	var hub := MeshInstance3D.new()
	hub.name = "Hub"
	var hub_mesh := CylinderMesh.new()
	hub_mesh.top_radius = radius * 0.16
	hub_mesh.bottom_radius = radius * 0.16
	hub_mesh.height = 0.12
	hub_mesh.radial_segments = 8
	hub_mesh.rings = 1
	hub_mesh.material = _unshaded(STRIPE_YELLOW)
	hub.mesh = hub_mesh
	_pivot.add_child(hub)
	var blade_len := radius * 0.88
	var mesh := BoxMesh.new()
	mesh.size = Vector3(radius * 0.28, 0.03, blade_len)
	mesh.material = mat
	for i in 4:
		var arm := Node3D.new()
		arm.rotation.y = PI * 0.5 * float(i)
		var blade := MeshInstance3D.new()
		blade.name = "Blade%d" % i
		blade.mesh = mesh
		blade.position = Vector3(0.0, 0.0, blade_len * 0.5 + radius * 0.08)
		blade.rotation.z = deg_to_rad(25.0)  # pitched like a fan blade
		arm.add_child(blade)
		_pivot.add_child(arm)


func _column_mesh() -> ArrayMesh:
	# Open cylinder: SIDES quads around, no caps. UV.y counts metres / 2 for the scrolling bands,
	# UV2.y is the 0..1 height fraction used to fade the column out at both ends.
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in SIDES + 1:
		var a := TAU * float(i) / SIDES
		var p := Vector3(sin(a) * radius, 0.0, cos(a) * radius)
		var u := float(i) / SIDES
		verts.append(p)
		uvs.append(Vector2(u, 0.0))
		uv2s.append(Vector2(u, 0.0))
		verts.append(p + Vector3(0.0, height, 0.0))
		uvs.append(Vector2(u, height * 0.5))
		uv2s.append(Vector2(u, 1.0))
	for i in SIDES:
		var b := i * 2
		idx.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _build_column() -> void:
	var shader := Shader.new()
	shader.code = COLUMN_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("tint", COLUMN_COLOR)
	mat.set_shader_parameter("alpha", Tuning.UPDRAFT_COLUMN_ALPHA)
	mat.set_shader_parameter("scroll_speed", Tuning.UPDRAFT_SCROLL_SPEED)
	var mi := MeshInstance3D.new()
	mi.name = "AirColumn"
	mi.mesh = _column_mesh()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position.y = HOUSING_H
	add_child(mi)


func _build_particles() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.03, 0.45)
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pmat.vertex_color_use_as_albedo = true
	pmat.albedo_color = Color(COLUMN_COLOR.r, COLUMN_COLOR.g, COLUMN_COLOR.b, 0.6)
	quad.material = pmat
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var speed := height * 0.8 / PARTICLE_LIFETIME
	var extents := Vector3(radius * 0.7, 0.0, radius * 0.7)
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		var cp := CPUParticles3D.new()
		cp.name = "Streaks"
		cp.amount = PARTICLES
		cp.lifetime = PARTICLE_LIFETIME
		cp.mesh = quad
		cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		cp.emission_box_extents = extents
		cp.direction = Vector3.UP
		cp.spread = 4.0
		cp.initial_velocity_min = speed * 0.8
		cp.initial_velocity_max = speed * 1.2
		cp.gravity = Vector3.ZERO
		cp.color_ramp = fade
		cp.position.y = HOUSING_H
		add_child(cp)
		return
	var gp := GPUParticles3D.new()
	gp.name = "Streaks"
	gp.amount = PARTICLES
	gp.lifetime = PARTICLE_LIFETIME
	gp.draw_pass_1 = quad
	gp.visibility_aabb = AABB(Vector3(-radius - 0.5, -0.5, -radius - 0.5),
		Vector3(radius * 2.0 + 1.0, height + 1.5, radius * 2.0 + 1.0))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extents
	pm.direction = Vector3.UP
	pm.spread = 4.0
	pm.initial_velocity_min = speed * 0.8
	pm.initial_velocity_max = speed * 1.2
	pm.gravity = Vector3.ZERO
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	pm.color_ramp = ramp
	gp.process_material = pm
	gp.position.y = HOUSING_H
	add_child(gp)


func _build_trigger() -> void:
	_area = Area3D.new()
	_area.name = "Column"
	_area.collision_layer = 0
	_area.collision_mask = 0xFFFFFFFF  # players and bots; filtered by group in _on_body_entered
	_area.monitorable = false
	_area.position.y = height * 0.5
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	col.shape = shape
	_area.add_child(col)
	add_child(_area)
	_area.body_entered.connect(_on_body_entered)
	_area.body_exited.connect(_on_body_exited)


func _build_audio() -> void:
	_audio = AudioStreamPlayer3D.new()
	_audio.name = "Whoosh"
	_audio.unit_size = 4.0
	_audio.max_distance = 18.0
	_audio.volume_db = WHOOSH_MIN_DB
	if AudioServer.get_bus_index("SFX") >= 0:
		_audio.bus = &"SFX"
	_audio.position.y = 1.2
	add_child(_audio)


## Two filtered noise layers in a seamless loop: a low rumble and a breathy hiss.
func _whoosh_stream() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var n := int(WHOOSH_SECONDS * WHOOSH_RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var lp1 := 0.0
	var lp2 := 0.0
	var fade_n := int(0.05 * WHOOSH_RATE)
	for i in n:
		var noise := rng.randf_range(-1.0, 1.0)
		lp1 += (noise - lp1) * 0.04
		lp2 += (noise - lp2) * 0.35
		var t := float(i) / WHOOSH_RATE
		var swell := 0.8 + 0.2 * sin(t * TAU / WHOOSH_SECONDS)
		var s := (lp1 * 2.2 + (noise - lp2) * 0.25) * swell * 0.5
		# Short fades at the seam keep the loop click-free.
		if i < fade_n:
			s *= float(i) / fade_n
		elif i > n - fade_n:
			s *= float(n - i) / fade_n
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = WHOOSH_RATE
	wav.stereo = false
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	return wav


func _start_whoosh() -> void:
	if _audio == null or _audio.playing:
		return
	if _audio.stream == null:
		_audio.stream = _whoosh_stream()
	_audio.play()


func _update_audio() -> void:
	if _audio == null or not _audio.playing:
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		_audio.stop()
		return
	var d := player.global_position - global_position
	d.y = 0.0
	var reach := radius * 6.0
	var k := clampf(1.0 - (d.length() - radius) / reach, 0.0, 1.0)
	if k <= 0.0:
		_audio.stop()
		return
	_audio.volume_db = lerpf(WHOOSH_MIN_DB, WHOOSH_MAX_DB, k)


# Bodies -----------------------------------------------------------------------------------------------------

func _on_body_entered(body: Node3D) -> void:
	if not (body is CharacterBody3D):
		return
	var is_player := body.is_in_group("player")
	if not is_player and not body.is_in_group("bot"):
		return
	_bodies[body.get_instance_id()] = body
	body.set_meta("in_updraft", true)
	if is_player:
		_player_feedback(body)
		_start_whoosh()


func _on_body_exited(body: Node3D) -> void:
	if body == null:
		return
	_bodies.erase(body.get_instance_id())
	if is_instance_valid(body) and body.has_meta("in_updraft"):
		body.remove_meta("in_updraft")


func _player_feedback(body: Node3D) -> void:
	var shake: Node = get_node_or_null("/root/ScreenShake")
	if shake == null:
		shake = get_tree().get_first_node_in_group("screen_shake")
	if shake != null and is_instance_valid(shake):
		if shake.has_method("add"):
			shake.call("add", Tuning.UPDRAFT_ENTER_SHAKE)
		elif shake.has_method("add_trauma"):
			shake.call("add_trauma", Tuning.UPDRAFT_ENTER_SHAKE)
	var kick: Node = get_node_or_null("/root/CameraFovKick")
	if kick != null and kick.has_method("kick"):
		kick.call("kick", Tuning.UPDRAFT_FOV_KICK)
		return
	if "fov_offset" in body:
		# Same pattern as JumpPad: bump the player's fov_offset and ease our share back out.
		var state := {"applied": Tuning.UPDRAFT_FOV_KICK}
		body.set("fov_offset", float(body.get("fov_offset")) + Tuning.UPDRAFT_FOV_KICK)
		var ease_out := func(k: float) -> void:
			if not is_instance_valid(body):
				return
			body.set("fov_offset", float(body.get("fov_offset")) - (float(state["applied"]) - k))
			state["applied"] = k
		var tw := body.create_tween()
		tw.tween_interval(0.1)
		tw.tween_method(ease_out, Tuning.UPDRAFT_FOV_KICK, 0.0, 0.4)

extends Node3D
## KINETIC skeleton mirror (pm06, Godot side). Shows the generated soldier GLB (game/player_model_loader.gd
## SOLDIER_PATH) on a code-built soldier_body.gd and copies the code skeleton's animated pose onto the GLB skeleton
## every frame, so the animation system keeps driving the code skeleton and nothing in anim_controller.gd changes.
## Retarget: bones match by name (humanoid profile). For each matched bone the world space rotation away from the
## code rest pose is applied on top of the GLB rest, after a rest correction that turns the GLB bone direction (A pose)
## onto the code bone direction (arms down), so a code pose at rest shows the GLB with arms down too. Hips also copy
## their translation, scaled by the hip height ratio. Unmatched GLB bones (fingers, UpperChest, sockets) keep rest.
## Hidden or shadow only bones on the body (first person head) collapse to a tiny scale on the GLB.
## Use: SkeletonMirror.attach_to(soldier_body) returns the mirror, or null when the GLB is missing. Owner: Claude Duet.

const Loader = preload("res://scripts/game/player_model_loader.gd")
const HIDDEN_SCALE := 0.001

var source: Skeleton3D = null     ## code skeleton (animated)
var target: Skeleton3D = null     ## GLB skeleton (shown)
var model: Node3D = null
var body: Node = null
var map: PackedInt32Array = PackedInt32Array()   ## target bone -> source bone or -1
var order: PackedInt32Array = PackedInt32Array() ## target bones, parents first
var correction: Array[Basis] = []                ## per target bone rest correction (world space)
var hip_scale := 1.0
var lod_log := ""
var _team_color := Color(0, 0, 0, 0)
var _layer_applied := 0


## Builds the mirror on a soldier body when the soldier GLB exists. Returns null otherwise.
static func attach_to(soldier: Node3D, path: String = Loader.SOLDIER_PATH) -> Node3D:
	var skel := soldier.get("skeleton") as Skeleton3D
	if skel == null:
		return null
	var inst := Loader.instance_model(path)
	if inst == null:
		return null
	var m = load("res://scripts/game/skeleton_mirror.gd").new()
	m.name = "PlayerModel"
	soldier.add_child(m)
	if not m.setup(skel, inst, soldier):
		m.queue_free()
		return null
	# Tell the body so it hides its code meshes and armor (soldier_body.gd player_model and external_base).
	if "player_model" in soldier:
		soldier.set("player_model", m)
	if "external_base" in soldier:
		soldier.set("external_base", true)
	if soldier.has_method("_refresh_all"):
		soldier.call("_refresh_all")
	return m


## Wires the mirror to a code skeleton and a model instance. False when the model has no skeleton.
func setup(src: Skeleton3D, inst: Node3D, owner_body: Node = null) -> bool:
	source = src
	body = owner_body
	model = inst
	if model.get_parent() == null:
		add_child(model)
	target = Loader.find_skeleton(model)
	if target == null:
		return false
	process_priority = 100
	_build_map()
	lod_log = Loader.setup_lods(model)
	print(lod_log)
	_refresh_team()
	sync()
	return true


func _build_map() -> void:
	var n := target.get_bone_count()
	map.resize(n)
	correction.clear()
	var depth: Array = []
	for i in n:
		map[i] = source.find_bone(target.get_bone_name(i))
		correction.append(Basis())
		var d := 0
		var p := target.get_bone_parent(i)
		while p >= 0:
			d += 1
			p = target.get_bone_parent(p)
		depth.append([d, i])
	depth.sort_custom(func(a, b): return a[0] < b[0])
	order.resize(n)
	for k in n:
		order[k] = depth[k][1]
	for i in n:
		var s := map[i]
		if s < 0:
			continue
		var tc := _first_mapped_child(i)
		if tc < 0:
			continue
		var t_dir := target.get_bone_global_rest(tc).origin - target.get_bone_global_rest(i).origin
		var s_dir := source.get_bone_global_rest(map[tc]).origin - source.get_bone_global_rest(s).origin
		if t_dir.length() > 0.0001 and s_dir.length() > 0.0001:
			correction[i] = _rotation_between(t_dir.normalized(), s_dir.normalized())
	# Leaf bones (hands, feet, head) follow their parent's correction.
	for k in n:
		var i := order[k]
		if map[i] >= 0 and _first_mapped_child(i) < 0:
			var p := target.get_bone_parent(i)
			if p >= 0:
				correction[i] = correction[p]
	var th := source.find_bone("Hips")
	var gh := target.find_bone("Hips")
	if th >= 0 and gh >= 0:
		var sy := source.get_bone_global_rest(th).origin.y
		var ty := target.get_bone_global_rest(gh).origin.y
		hip_scale = ty / sy if absf(sy) > 0.0001 else 1.0


func _first_mapped_child(i: int) -> int:
	for c in target.get_bone_children(i):
		if map[c] >= 0:
			return c
	for c in target.get_bone_children(i):
		var deeper := _first_mapped_child(c)
		if deeper >= 0:
			return deeper
	return -1


static func _rotation_between(from: Vector3, to: Vector3) -> Basis:
	var axis := from.cross(to)
	var d := clampf(from.dot(to), -1.0, 1.0)
	if axis.length() < 0.000001:
		if d > 0.0:
			return Basis()
		var ortho := from.cross(Vector3.RIGHT)
		if ortho.length() < 0.001:
			ortho = from.cross(Vector3.UP)
		return Basis(ortho.normalized(), PI)
	return Basis(axis.normalized(), acos(d))


func _process(_delta: float) -> void:
	sync()


## Copies the current code pose onto the GLB skeleton.
func sync() -> void:
	if source == null or target == null or not is_instance_valid(source):
		return
	var hidden := _hidden_bones()
	var n := target.get_bone_count()
	var globals: Array[Basis] = []
	globals.resize(n)
	for k in n:
		var i := order[k]
		var p := target.get_bone_parent(i)
		var parent_g: Basis = globals[p] if p >= 0 else Basis()
		var s := map[i]
		var local_rot: Basis
		if s < 0:
			local_rot = target.get_bone_rest(i).basis.orthonormalized()
		else:
			var sp := source.get_bone_global_pose(s).basis.orthonormalized()
			var sr := source.get_bone_global_rest(s).basis.orthonormalized()
			var delta := sp * sr.inverse()
			var want: Basis = delta * correction[i] * target.get_bone_global_rest(i).basis.orthonormalized()
			local_rot = parent_g.inverse() * want
			if p < 0 or target.get_bone_name(i) == "Hips":
				var off := source.get_bone_pose_position(s) - source.get_bone_rest(s).origin
				target.set_bone_pose_position(i, target.get_bone_rest(i).origin + off * hip_scale)
		globals[i] = parent_g * local_rot
		target.set_bone_pose_rotation(i, local_rot.get_rotation_quaternion())
		var bn := target.get_bone_name(i)
		target.set_bone_pose_scale(i, Vector3.ONE * HIDDEN_SCALE if hidden.has(bn) else Vector3.ONE)
	_refresh_team()


func _hidden_bones() -> Dictionary:
	var out := {}
	if body == null:
		return out
	for key in ["_hidden", "_shadow_only"]:
		var d = body.get(key)
		if d is Dictionary:
			for b in (d as Dictionary).keys():
				out[str(b)] = true
	return out


func _refresh_team() -> void:
	if body == null or not body.has_method("team_color"):
		return
	var c: Color = body.call("team_color")
	if c != _team_color:
		_team_color = c
		Loader.apply_team(model, c)
	var layer = body.get("_layer")
	if typeof(layer) == TYPE_INT and int(layer) > 0 and int(layer) != _layer_applied:
		_layer_applied = int(layer)
		Loader.set_layer(model, _layer_applied)

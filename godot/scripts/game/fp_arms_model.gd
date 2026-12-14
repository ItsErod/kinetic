extends Node3D
## KINETIC first person arms model (pm06, Godot side). Shows res://assets/local/models/player/fp_arms.glb in place of
## the code-built viewmodel arm segments when the file exists. viewmodel_arms.gd keeps solving both arms every frame
## (two-bone solve onto the carbine markers); this node reads the solved shoulder, elbow and hand from the segment
## meshes and poses the GLB's upper arm, forearm and hand bones on them, then hides the code segments.
## The GLB sits so its camera_socket (bone or node) lands on the camera origin. The team accent follows the
## viewmodel's strip colour. Use: FpArmsModel.attach_to(viewmodel_arms) returns the node or null. Owner: Claude Duet.

const Loader = preload("res://scripts/game/player_model_loader.gd")
const SIDES := {"r": "Right", "l": "Left"}

var vm: Node = null
var model: Node3D = null
var skel: Skeleton3D = null
var bones: Dictionary = {}     ## "r_upper", "r_fore", "r_hand", ... -> bone index
var _team_color := Color(0, 0, 0, 0)


static func attach_to(viewmodel: Node, path: String = Loader.FP_ARMS_PATH) -> Node3D:
	var arms := viewmodel.get("arms") as Node3D
	if arms == null:
		return null
	var inst := Loader.instance_model(path)
	if inst == null:
		return null
	var node = load("res://scripts/game/fp_arms_model.gd").new()
	node.name = "FpArmsModel"
	arms.add_child(node)
	if not node.setup(viewmodel, inst):
		node.queue_free()
		return null
	return node


func setup(viewmodel: Node, inst: Node3D) -> bool:
	vm = viewmodel
	model = inst
	add_child(model)
	skel = Loader.find_skeleton(model)
	if skel == null:
		return false
	for side in SIDES:
		var pre: String = SIDES[side]
		bones[side + "_upper"] = skel.find_bone(pre + "UpperArm")
		bones[side + "_fore"] = skel.find_bone(pre + "LowerArm")
		bones[side + "_hand"] = skel.find_bone(pre + "Hand")
	for k in bones:
		if int(bones[k]) < 0:
			push_warning("fp_arms.glb has no bone for " + str(k) + ", keeping the code arms")
			return false
	# Camera socket onto the camera origin (arms node space is camera space).
	var sock := Loader.socket(model, "camera_socket")
	if sock != null:
		var sock_t := _socket_rest(sock)
		model.transform = sock_t.affine_inverse()
	process_priority = 100
	_set_code_arms_visible(false)
	print(Loader.setup_lods(model))
	sync()
	return true


func _socket_rest(sock: Node3D) -> Transform3D:
	if sock is BoneAttachment3D:
		var idx := skel.find_bone((sock as BoneAttachment3D).bone_name)
		return _skel_to_model() * skel.get_bone_global_rest(idx)
	return model.global_transform.affine_inverse() * sock.global_transform if model.is_inside_tree() else sock.transform


## Skeleton space to model root space.
func _skel_to_model() -> Transform3D:
	var t := Transform3D()
	var n: Node = skel
	while n != null and n != model:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


func _set_code_arms_visible(on: bool) -> void:
	var segs = vm.get("segments")
	if segs is Dictionary:
		for k in (segs as Dictionary).keys():
			var mi := (segs as Dictionary)[k] as Node3D
			if mi != null:
				mi.visible = on


func _exit_tree() -> void:
	if vm != null and is_instance_valid(vm):
		_set_code_arms_visible(true)


func _process(_delta: float) -> void:
	sync()


## Poses the GLB arms on the current code solve.
func sync() -> void:
	if skel == null or vm == null:
		return
	var segs = vm.get("segments")
	if not (segs is Dictionary):
		return
	# Arms node space -> skeleton space.
	var to_skel := (transform * model.transform * _skel_to_model()).affine_inverse()
	for side in SIDES:
		var upper := (segs as Dictionary).get(side + "_upper") as Node3D
		var fore := (segs as Dictionary).get(side + "_fore") as Node3D
		var hand := (segs as Dictionary).get(side + "_hand") as Node3D
		if upper == null or fore == null or hand == null:
			continue
		var ends_u := segment_ends(upper.transform)
		var ends_f := segment_ends(fore.transform)
		var shoulder: Vector3 = to_skel * ends_u[0]
		var elbow: Vector3 = to_skel * ends_u[1]
		var wrist: Vector3 = to_skel * ends_f[1]
		var bu: int = bones[side + "_upper"]
		var bf: int = bones[side + "_fore"]
		var bh: int = bones[side + "_hand"]
		_aim_bone(bu, bf, shoulder, elbow)
		_aim_bone(bf, bh, elbow, wrist)
		# The hand keeps its rest angle to the forearm.
		var fore_g := skel.get_bone_global_pose(bf)
		var rel := skel.get_bone_global_rest(bf).affine_inverse() * skel.get_bone_global_rest(bh)
		var hand_g := fore_g * rel
		hand_g.origin = wrist
		skel.set_bone_global_pose(bh, hand_g)
	_refresh_team()


## The two end points of a viewmodel segment (unit length on -Z, scaled to its length, centred between the ends).
static func segment_ends(t: Transform3D) -> Array:
	var half := t.basis.z * 0.5
	return [t.origin + half, t.origin - half]


func _aim_bone(bone: int, child: int, from: Vector3, to: Vector3) -> void:
	var rest_g := skel.get_bone_global_rest(bone)
	var rest_dir := skel.get_bone_global_rest(child).origin - rest_g.origin
	var want := to - from
	if rest_dir.length() < 0.0001 or want.length() < 0.0001:
		return
	var rot := _rotation_between(rest_dir.normalized(), want.normalized())
	skel.set_bone_global_pose(bone, Transform3D(rot * rest_g.basis, from))


static func _rotation_between(from: Vector3, to: Vector3) -> Basis:
	var axis := from.cross(to)
	var d := clampf(from.dot(to), -1.0, 1.0)
	if axis.length() < 0.000001:
		return Basis() if d > 0.0 else Basis(Vector3.UP if absf(from.y) < 0.9 else Vector3.RIGHT, PI)
	return Basis(axis.normalized(), acos(d))


func _refresh_team() -> void:
	var mats = vm.get("_mats")
	if not (mats is Dictionary) or not (mats as Dictionary).has("strip"):
		return
	var m := (mats as Dictionary)["strip"] as StandardMaterial3D
	if m != null and m.emission != _team_color:
		_team_color = m.emission
		Loader.apply_team(model, _team_color)

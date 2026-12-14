extends Node
## KINETIC first person shading (D39, inbox M4 and M8): gives the local player's own view realistic PBR materials
## matched to the locked concept (docs/kb/concept/, docs/kb/modeling-reference.md): woven fabric sleeves, rubberized
## gloves, matte black arm guards with a painted team band, a worn black carbine with scuffed edges whose one emissive
## accent is the sight dot, and a faint team rim on the arms.
##
## Wiring: PARTS entry "res://scripts/game/fp_shading.gd". Joins group "fp_shading". Talks to the rest only through
## groups:
##   viewmodel_arms (game/viewmodel_arms.gd): its materials are rewritten in place (duet_materials.gd), and its rig
##     and arms move to visual layer AnimTuning.SHADE_VM_LAYER (18) so Claude's viewmodel camera can draw them with a
##     narrower fov.
##   fp_body (game/fp_body.gd) and tablet_arm (game/tablet_arm.gd): their soldier bodies get the soldier presets.
##   viewmodel_camera: when a node is in this group the viewmodel is drawn on top by that camera, so nothing can
##     clip. Without it, the weapon lowers near walls instead (a ray from the camera, see SHADE_WALL_*).
## Signals: shaded(what: String) when a viewmodel or body gets its materials, wall_changed(amount) when the
## lowering starts or ends.

signal shaded(what: String)
signal wall_changed(amount: float)

const AnimTuning = preload("res://scripts/game/anim_tuning.gd")
const DuetMaterials = preload("res://scripts/game/duet_materials.gd")
const FpBody = preload("res://scripts/game/fp_body.gd")

## viewmodel_arms.gd material keys to Duet kinds.
const VIEWMODEL_KIND_MAP := {
	"metal": "cerakote", "polymer": "weapon_polymer", "tan": "weapon_polymer", "sleeve": "fabric",
	"glove": "glove", "guard": "armor_plate", "strip": "team_band", "dot": "sight_dot", "glass": "glass",
}
## Viewmodel parts that get the faint team rim.
const RIM_KEYS: Array[String] = ["sleeve", "glove", "guard"]

## Turn the wall lowering off even without a viewmodel camera.
@export var wall_lowering := true

var viewmodel: Node = null
var fp_body: Node = null
var tablet_arm: Node = null
var team := ""
## 0 weapon up, 1 fully lowered against a wall.
var wall_amount := 0.0
## Metres to the nearest wall straight ahead of the camera (INF when nothing is in range).
var wall_distance := INF

var _done: Dictionary = {}          ## instance id -> team it was shaded for
var _written_rig := Transform3D()
var _base_rig := Transform3D()
var _have_written := false
var _wall_on := false


func _init() -> void:
	name = "FpShading"
	add_to_group("fp_shading")
	process_priority = 50   # after the viewmodel has placed itself this frame


func _process(delta: float) -> void:
	refresh()
	step_wall(delta)


func _physics_process(_delta: float) -> void:
	wall_distance = _probe_wall()


## Finds the first person nodes and shades whatever is new, or whatever changed team since last time.
func refresh() -> void:
	if not is_inside_tree():
		return
	var tree := get_tree()
	viewmodel = _valid(viewmodel, tree.get_first_node_in_group("viewmodel_arms"))
	fp_body = _valid(fp_body, tree.get_first_node_in_group("fp_body"))
	tablet_arm = _valid(tablet_arm, tree.get_first_node_in_group("tablet_arm"))
	var player := tree.get_first_node_in_group("player")
	if player != null:
		team = FpBody.team_of(player)
	if viewmodel != null and (_needs(viewmodel) or _drifted(viewmodel.get("_mats"), "strip")):
		shade_viewmodel(viewmodel, team)
	for holder in [fp_body, tablet_arm]:
		var n := holder as Node
		if n == null:
			continue
		var b: Variant = n.get("body")
		if b is Node and (_needs(b as Node) or _drifted_body(b as Node)):
			shade_body(b as Node, team)


## Rewrites the viewmodel's materials and moves its meshes to the viewmodel layer. Returns the materials changed.
func shade_viewmodel(vm: Node, for_team: String) -> int:
	var n := 0
	var mats: Variant = vm.get("_mats")
	if mats is Dictionary:
		var d: Dictionary = mats
		for key in VIEWMODEL_KIND_MAP:
			if d.get(key) is StandardMaterial3D:
				if DuetMaterials.apply(d[key], str(VIEWMODEL_KIND_MAP[key]), for_team):
					n += 1
		for key in RIM_KEYS:
			if d.get(key) is StandardMaterial3D:
				DuetMaterials.set_rim(d[key], for_team, AnimTuning.SHADE_VM_RIM)
	for part in ["rig", "arms"]:
		var root: Variant = vm.get(part)
		if root is Node:
			set_layer_tree(root as Node, AnimTuning.SHADE_VM_LAYER)
	_done[vm.get_instance_id()] = for_team
	shaded.emit("viewmodel")
	return n


## Rewrites a first person soldier body's materials (no rim: the player never sees their own outline).
func shade_body(body: Node, for_team: String) -> int:
	var n := DuetMaterials.shade_soldier(body, for_team)
	_done[body.get_instance_id()] = for_team
	shaded.emit("body")
	return n


## Puts every visual under root on one visual layer. Returns how many nodes changed.
static func set_layer_tree(root: Node, layer: int) -> int:
	var n := 0
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is VisualInstance3D:
			(node as VisualInstance3D).layers = 1 << (layer - 1)
			n += 1
		for c in node.get_children():
			stack.append(c)
	return n


## Wall lowering from a distance: 1 at SHADE_WALL_NEAR or closer, 0 at SHADE_WALL_FAR or further, smooth between.
static func wall_target(distance: float) -> float:
	if distance >= AnimTuning.SHADE_WALL_FAR:
		return 0.0
	var t := clampf((AnimTuning.SHADE_WALL_FAR - distance) / (AnimTuning.SHADE_WALL_FAR - AnimTuning.SHADE_WALL_NEAR),
		0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


## The camera space offset for a wall amount (the weapon tips down and pulls back).
static func wall_offset(amount: float) -> Transform3D:
	var a := clampf(amount, 0.0, 1.0)
	var b := Basis(Vector3.RIGHT, -deg_to_rad(AnimTuning.SHADE_WALL_PITCH) * a)
	return Transform3D(b, Vector3(0.0, 0.0, AnimTuning.SHADE_WALL_BACK * a))


func has_viewmodel_camera() -> bool:
	return is_inside_tree() and get_tree().get_first_node_in_group(AnimTuning.SHADE_VM_CAMERA_GROUP) != null


## Moves the wall amount toward its target and lowers the weapon. Tests call this with their own distance.
func step_wall(delta: float, distance: float = -1.0) -> void:
	var d := wall_distance if distance < 0.0 else distance
	var target := 0.0
	if wall_lowering and not has_viewmodel_camera():
		target = wall_target(d)
	wall_amount = lerpf(wall_amount, target, 1.0 - exp(-AnimTuning.SHADE_WALL_SPEED * maxf(delta, 0.0)))
	if wall_amount < 0.001 and target == 0.0:
		wall_amount = 0.0
	var on := wall_amount > 0.05
	if on != _wall_on:
		_wall_on = on
		wall_changed.emit(wall_amount)
	_apply_wall()


func _apply_wall() -> void:
	if viewmodel == null or not is_instance_valid(viewmodel):
		return
	var rig := viewmodel.get("rig") as Node3D
	var arms := viewmodel.get("arms") as Node3D
	var cam := viewmodel.get("camera") as Camera3D
	if rig == null or arms == null or cam == null or rig.get_parent() != cam:
		return
	# The viewmodel rewrites the rig every frame it runs. If the rig still holds what was written here last frame,
	# it did not run, so the offset goes on the pose it had then instead of stacking a second time.
	if not (_have_written and rig.transform.is_equal_approx(_written_rig)):
		_base_rig = rig.transform
	var off := wall_offset(wall_amount)
	rig.transform = off * _base_rig
	arms.transform = off
	_written_rig = rig.transform
	_have_written = true


func _probe_wall() -> float:
	if viewmodel == null or not is_instance_valid(viewmodel) or not is_inside_tree():
		return INF
	var cam := viewmodel.get("camera") as Camera3D
	if cam == null or not cam.is_inside_tree():
		return INF
	var world := cam.get_world_3d()
	if world == null:
		return INF
	var from := cam.global_position
	var to := from - cam.global_transform.basis.z * AnimTuning.SHADE_WALL_FAR
	var q := PhysicsRayQueryParameters3D.create(from, to)
	var player := get_tree().get_first_node_in_group("player")
	if player is CollisionObject3D:
		q.exclude = [(player as CollisionObject3D).get_rid()]
	var hit := world.direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return INF
	return from.distance_to(hit["position"])


## True when the owner's own team code rewrote a trim material since it was shaded (owners still use the older
## team colours from team_manager.gd).
func _drifted(mats: Variant, key: String) -> bool:
	if not (mats is Dictionary):
		return false
	var m: Variant = (mats as Dictionary).get(key)
	if not (m is StandardMaterial3D):
		return false
	return not (m as StandardMaterial3D).albedo_color.is_equal_approx(DuetMaterials.band_color(team))


func _drifted_body(b: Node) -> bool:
	if not b.has_method("material"):
		return false
	return _drifted({"strip": b.call("material", "strip")}, "strip")


func _needs(n: Node) -> bool:
	var id := n.get_instance_id()
	return not _done.has(id) or str(_done[id]) != team


static func _valid(current: Node, found: Node) -> Node:
	if current != null and is_instance_valid(current) and current.is_inside_tree():
		return current
	return found

extends Node
## KINETIC third person soldier shading (D40, inbox M4): gives every soldier body that other players see the
## realistic PBR look of the locked concept (docs/kb/concept/): matte black layered armor plates with scuffed edges,
## woven ballistic fabric, rubber boots and gloves, painted team bands, a glossy dark visor whose thin team glow is the
## one emissive accent (docs/kb/modeling-reference.md), a faint team rim light, and a short flash on damage.
##
## Wiring: PARTS entry "res://scripts/game/soldier_shading.gd". Joins group "soldier_shading". Works only through
## groups and signals:
##   soldier_bodies (game/soldier_body.gd): each body's materials are rewritten in place with game/duet_materials.gd
##     presets. Bodies held by fp_body or tablet_arm are left to fp_shading.gd (no rim on your own body).
##   The body's team_changed signal reshades it. Its visual layer (19 first person, 20 third person) is not touched.
##   Damage: the node that carries the soldier (meta "soldier" set by game/soldier_factory.gd attach_to, or any
##     parent of the body) and its children are checked for a "damaged" or "took_damage" signal; each hit calls
##     flash(body). flash(body, strength) can also be called directly.
## Signals: shaded(body), flashed(body).

signal shaded(body: Node)
signal flashed(body: Node)

const AnimTuning = preload("res://scripts/game/anim_tuning.gd")
const DuetMaterials = preload("res://scripts/game/duet_materials.gd")

const DAMAGE_SIGNALS: Array[String] = ["damaged", "took_damage"]
## How many parents up from a body to look for the soldier's owner.
const OWNER_DEPTH := 4

var _done: Dictionary = {}     ## body instance id -> team it was shaded for
var _flash: Dictionary = {}    ## body instance id -> [body, seconds left, strength]
var _hooked: Dictionary = {}   ## owner instance id -> true


func _init() -> void:
	name = "SoldierShading"
	add_to_group("soldier_shading")


func _process(delta: float) -> void:
	refresh()
	step_flash(delta)


## Shades every third person body that is new or changed team. Returns how many were shaded this call.
func refresh() -> int:
	if not is_inside_tree():
		return 0
	var skip := _first_person_bodies()
	var n := 0
	for b in get_tree().get_nodes_in_group("soldier_bodies"):
		var body := b as Node
		if body == null or skip.has(body.get_instance_id()):
			continue
		var team := team_of(body)
		var id := body.get_instance_id()
		if not _done.has(id) or str(_done[id]) != team or _drifted(body, team):
			shade(body)
			n += 1
	return n


## Rewrites one body's materials, puts the team rim on and hooks its damage signal. Returns materials changed.
func shade(body: Node) -> int:
	var team := team_of(body)
	var n := DuetMaterials.shade_soldier(body, team)
	for key in AnimTuning.SHADE_SOLDIER_RIM_KEYS:
		var m: Variant = body.call("material", key) if body.has_method("material") else null
		if m is Material:
			DuetMaterials.set_rim(m, team, AnimTuning.SHADE_SOLDIER_RIM)
	_done[body.get_instance_id()] = team
	if body.has_signal("team_changed") and not body.is_connected("team_changed", _on_team_changed):
		body.connect("team_changed", _on_team_changed.bind(body))
	hook_damage(body)
	shaded.emit(body)
	return n


## Connects the damage signals of the body's owner (and the owner's children) to flash(body). Returns how many.
func hook_damage(body: Node) -> int:
	var n := 0
	var owners := owners_of(body)
	var candidates: Array[Node] = []
	for i in owners.size():
		var owner_node: Node = owners[i]
		candidates.append(owner_node)
		# Only the nearest carrier and meta owners have their children checked (a health component); higher up
		# parents are the world, whose other children belong to other soldiers.
		if i == 0 or (owner_node.has_meta("soldier") and owner_node.get_meta("soldier") == body):
			for c in owner_node.get_children():
				if c != body and not candidates.has(c):
					candidates.append(c)
	for node in candidates:
		for sig in DAMAGE_SIGNALS:
			if not node.has_signal(sig):
				continue
			var key := str(node.get_instance_id()) + ":" + sig + ":" + str(body.get_instance_id())
			if _hooked.has(key):
				continue
			var argc := _signal_args(node, sig)
			var cb := _on_damaged.bind(body)
			if argc > 0:
				cb = cb.unbind(argc)
			if node.is_connected(sig, cb):
				continue
			node.connect(sig, cb)
			_hooked[key] = true
			n += 1
	return n


## Starts a damage flash on a body (strength 1 is a normal hit).
func flash(body: Node, strength: float = 1.0) -> void:
	if body == null or not is_instance_valid(body):
		return
	_flash[body.get_instance_id()] = [body, AnimTuning.SHADE_FLASH_TIME, clampf(strength, 0.0, 2.0)]
	_set_flash(body, clampf(strength, 0.0, 2.0))
	flashed.emit(body)


## Fades the flashes out. Tests call it with their own delta.
func step_flash(delta: float) -> void:
	for id in _flash.keys():
		var e: Array = _flash[id]
		var body := e[0] as Node
		if body == null or not is_instance_valid(body):
			_flash.erase(id)
			continue
		var left := float(e[1]) - delta
		if left <= 0.0:
			_set_flash(body, 0.0)
			_flash.erase(id)
			continue
		e[1] = left
		_set_flash(body, float(e[2]) * left / AnimTuning.SHADE_FLASH_TIME)


func is_flashing(body: Node) -> bool:
	return _flash.has(body.get_instance_id())


## The soldier's team: the body's own get_team(), else meta "team" on it.
static func team_of(body: Node) -> String:
	if body.has_method("get_team"):
		return str(body.call("get_team"))
	return str(body.get_meta("team", ""))


## Nodes that carry this body: parents up to OWNER_DEPTH, and nodes whose meta "soldier" is the body.
func owners_of(body: Node) -> Array[Node]:
	var out: Array[Node] = []
	var p := body.get_parent()
	var depth := 0
	while p != null and depth < OWNER_DEPTH and p != get_tree().root:
		out.append(p)
		p = p.get_parent()
		depth += 1
	for g in ["players", "bots", "player", "remote_players"]:
		for n in get_tree().get_nodes_in_group(g):
			var nn := n as Node
			if nn.has_meta("soldier") and nn.get_meta("soldier") == body and not out.has(nn):
				out.append(nn)
	return out


func _set_flash(body: Node, k: float) -> void:
	if not body.has_method("material"):
		return
	var team := team_of(body)
	for key in AnimTuning.SHADE_SOLDIER_RIM_KEYS:
		var m: Variant = body.call("material", key)
		if not (m is StandardMaterial3D):
			continue
		var sm: StandardMaterial3D = m
		if k > 0.0:
			sm.emission_enabled = true
			sm.emission = AnimTuning.SHADE_FLASH_COLOR
			sm.emission_energy_multiplier = AnimTuning.SHADE_FLASH_ENERGY * k
		else:
			sm.emission_enabled = false
			sm.emission_energy_multiplier = 1.0
		DuetMaterials.set_rim(sm, team, lerpf(AnimTuning.SHADE_SOLDIER_RIM, AnimTuning.SHADE_FLASH_RIM, clampf(k, 0.0, 1.0)))


func _first_person_bodies() -> Dictionary:
	var out := {}
	for g in ["fp_body", "tablet_arm"]:
		for n in get_tree().get_nodes_in_group(g):
			var b: Variant = (n as Node).get("body")
			if b is Node:
				out[(b as Node).get_instance_id()] = true
	return out


## True when the body's own team code rewrote its bands since it was shaded (it uses the older team colours).
func _drifted(body: Node, team: String) -> bool:
	if not body.has_method("material"):
		return false
	var m: Variant = body.call("material", "strip")
	if not (m is StandardMaterial3D):
		return false
	return not (m as StandardMaterial3D).albedo_color.is_equal_approx(DuetMaterials.band_color(team))


static func _signal_args(node: Node, sig: String) -> int:
	for d in node.get_signal_list():
		if str((d as Dictionary).get("name", "")) == sig:
			return ((d as Dictionary).get("args", []) as Array).size()
	return 0


func _on_team_changed(_team: String, body: Node) -> void:
	if is_instance_valid(body):
		shade(body)


func _on_damaged(body: Node) -> void:
	flash(body, 1.0)

extends SceneTree
## Headless self test for D31: scripts/game/weapon_models.gd.
## Run: godot --headless --path godot -s res://tests/duet/test_weapon_models.gd (exits 0 on pass).

const WeaponModels = preload("res://scripts/game/weapon_models.gd")
const SoldierFactory = preload("res://scripts/game/soldier_factory.gd")
const AnimTuning = preload("res://scripts/game/anim_tuning.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	_run()


func emissive_count(n: Node) -> int:
	var seen: Dictionary = {}
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i) as StandardMaterial3D
			if m != null and m.emission_enabled:
				seen[m] = true
	return seen.size()


func all_duet(n: Node) -> bool:
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i)
			if m == null or not m.has_meta("duet_kind"):
				return false
	return true


func _run() -> void:
	await process_frame
	var wm := WeaponModels.new()
	var lengths: Dictionary = {}
	for id in WeaponModels.BUILT:
		var w := wm.build_weapon(id, "red")
		check(w != null, id + " builds")
		if w == null:
			continue
		root.add_child(w)
		for m in WeaponModels.MARKERS:
			check(w.get_node_or_null(m) is Marker3D, id + " has marker " + m)
		var tris := WeaponModels.tri_count(w)
		check(tris <= AnimTuning.WEAPON_TRI_MAX, id + " tris under budget: " + str(tris))
		check(tris >= 60, id + " has real detail: " + str(tris))
		lengths[id] = WeaponModels.length_of(w)
		check(emissive_count(w) <= 1, id + " has at most one emissive accent")
		check(all_duet(w), id + " uses Duet material presets")
		var muzzle := (w.get_node("Muzzle") as Marker3D).position
		check(muzzle.z < -0.05, id + " muzzle points along -Z")
		print("  " + id + ": tris " + str(tris) + ", length " + str(snappedf(lengths[id], 0.01)))
		w.free()
	check(lengths.get("carbine", 0.0) > 0.75 and lengths.get("carbine", 0.0) < 1.0, "carbine length realistic")
	check(lengths.get("pistol", 1.0) < 0.25 and lengths.get("pistol", 0.0) > 0.15, "pistol length realistic")
	check(lengths.get("knife", 0.0) > 0.22 and lengths.get("knife", 0.0) < 0.36, "knife length realistic")
	check(lengths.get("marksman", 0.0) > lengths.get("carbine", 0.0), "marksman longer than carbine")
	check(lengths.get("smg", 1.0) < lengths.get("carbine", 0.0), "smg shorter than carbine")
	check(wm.build_weapon("no_such_gun") == null, "unknown id returns null")
	check(wm.ids().size() >= WeaponModels.BUILT.size(), "ids lists the built shapes")
	check(WeaponModels.material("trim", "red") != WeaponModels.material("trim", "blue"), "trim is per team")
	check(WeaponModels.material("metal", "red") == WeaponModels.material("metal", "blue"), "metal is shared")

	# Factory soldier carries a weapon in the right hand on the third person layer.
	var f: Node = SoldierFactory.new()
	root.add_child(f)
	var body: Node3D = f.call("build_soldier", "blue", {})
	root.add_child(body)
	var sk := body.get_node_or_null("Skeleton3D") as Skeleton3D
	if sk == null and "skeleton" in body:
		sk = body.get("skeleton") as Skeleton3D
	var hand := sk.get_node_or_null("RightHandPart") if sk != null else null
	check(hand != null, "soldier has a right hand part")
	var gun := hand.get_node_or_null("Weapon") if hand != null else null
	check(gun != null, "factory soldier carries a weapon")
	if gun != null:
		check(str(gun.get_meta("weapon_id", "")) != "", "weapon has an id")
		var mi := gun.get_node("Model") as MeshInstance3D
		check(mi.layers == (1 << (AnimTuning.BODY_LAYER_THIRD_PERSON - 1)), "weapon on the third person layer: " + str(mi.layers))
	# attach by id replaces the old weapon
	var pistol := wm.attach_to_hand(body, "pistol", "blue")
	check(pistol != null, "attach_to_hand by id works")
	await process_frame
	var count := 0
	if hand != null:
		for c in hand.get_children():
			if c.name == "Weapon" or str(c.name).begins_with("Weapon"):
				count += 1
	check(count == 1, "only one weapon in the hand: " + str(count))
	check(body.get_meta("weapon", null) == pistol, "soldier meta weapon is the new pistol")
	check(str(pistol.get_meta("weapon_id")) == "pistol", "the hand now holds the pistol")
	# The grip sits at the tuned point in the hand bone.
	var grip := pistol.transform * (pistol.get_node("GripRight") as Marker3D).position
	check(grip.distance_to(AnimTuning.WEAPON_HAND_GRIP) < 0.001, "grip lines up with the hand")
	var bare := Node3D.new()
	check(wm.attach_to_hand(bare, "carbine") == null, "no hand returns null")
	bare.free()
	body.queue_free()
	f.queue_free()
	await process_frame
	await process_frame
	if failures == 0:
		print("PASS test_weapon_models")
		quit(0)
	else:
		print("FAILED test_weapon_models: " + str(failures))
		quit(1)

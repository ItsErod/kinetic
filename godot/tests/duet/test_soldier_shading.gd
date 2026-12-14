extends SceneTree
## Headless self test for D40: scripts/game/soldier_shading.gd (realistic third person soldier materials, team rim,
## damage flash). Checks material values only: no rendering, no screenshots.
## Run: godot --headless --path godot -s res://tests/duet/test_soldier_shading.gd (exits 0 on pass).

const SoldierShading = preload("res://scripts/game/soldier_shading.gd")
const SoldierFactory = preload("res://scripts/game/soldier_factory.gd")
const SoldierBody = preload("res://scripts/game/soldier_body.gd")
const DuetMaterials = preload("res://scripts/game/duet_materials.gd")
const AnimTuning = preload("res://scripts/game/anim_tuning.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	_run()


func layers_all(n: Node, want: int) -> bool:
	if n is VisualInstance3D and (n as VisualInstance3D).layers != want:
		return false
	for c in n.get_children():
		if not layers_all(c, want):
			return false
	return true


func mat(body: Node, key: String) -> StandardMaterial3D:
	return body.call("material", key) as StandardMaterial3D


func rim_strength(m: Material) -> float:
	if m.next_pass is ShaderMaterial:
		return float((m.next_pass as ShaderMaterial).get_shader_parameter("strength"))
	return 0.0


func _run() -> void:
	await process_frame
	var world := Node3D.new()
	root.add_child(world)
	var factory: Node = SoldierFactory.new()
	world.add_child(factory)

	# A red soldier under an owner that has a damage signal.
	var owner_node := DamageOwner.new()
	world.add_child(owner_node)
	var red: Node3D = factory.call("build_soldier", "red")
	owner_node.add_child(red)
	var body: Node = red if red.has_method("material") else red.get_node_or_null("SoldierBody")
	if body == null:
		for c in red.find_children("*", "", true, false):
			if (c as Node).has_method("material"):
				body = c
				break
	check(body != null, "soldier has a body")
	# A first person body (left to fp_shading).
	var holder := BodyHolder.new()
	holder.add_to_group("fp_body")
	holder.body = SoldierBody.new()
	holder.add_child(holder.body)
	world.add_child(holder)

	var shading: Node = SoldierShading.new()
	world.add_child(shading)
	await process_frame
	await process_frame

	check(mat(body, "armor").albedo_color.is_equal_approx(DuetMaterials.PLATE), "armor is matte black plate")
	check(mat(body, "armor").detail_enabled, "armor has scuffed edges")
	check(mat(body, "fabric").normal_texture == DuetMaterials.woven_normal(), "fabric is woven")
	check(mat(body, "rubber").roughness >= 0.75, "boots and gloves are rubber")
	check(mat(body, "visor").roughness < 0.15 and mat(body, "visor").clearcoat_enabled, "visor is glossy dark")
	check(mat(body, "strip").albedo_color.is_equal_approx(DuetMaterials.band_color("red")), "bands are painted red")
	check(not mat(body, "strip").emission_enabled, "bands do not glow (one accent per item)")
	check(mat(body, "visor").emission.r > mat(body, "visor").emission.b, "red visor slit is the one accent")
	check(absf(rim_strength(mat(body, "armor")) - AnimTuning.SHADE_SOLDIER_RIM) < 0.001, "armor has the faint team rim")
	var rim := mat(body, "armor").next_pass as ShaderMaterial
	check(Color(rim.get_shader_parameter("rim_color")).is_equal_approx(DuetMaterials.TEAM_RED), "rim is red")
	check(layers_all(body, 1 << 19), "third person soldier stays on layer 20")
	var fp: Node = holder.body
	check(mat(fp, "armor").next_pass == null, "first person body is left alone (no rim)")
	check(not mat(fp, "armor").albedo_color.is_equal_approx(DuetMaterials.PLATE), "first person body is fp_shading's job")

	# Team change reshades (and the body's own team code is corrected back to the locked colours).
	body.set("team", "blue")
	await process_frame
	check(mat(body, "strip").albedo_color.is_equal_approx(DuetMaterials.band_color("blue")), "blue soldier gets blue bands")
	check(Color(rim.get_shader_parameter("rim_color")).is_equal_approx(DuetMaterials.TEAM_BLUE), "rim follows the team")

	# Damage flash from the owner's signal.
	shading.set_process(false)
	owner_node.damaged.emit(10.0, null, Vector3.ZERO, false)
	check(bool(shading.call("is_flashing", body)), "a hit starts a flash")
	check(mat(body, "armor").emission_enabled, "armor glows during the flash")
	check(rim_strength(mat(body, "armor")) > AnimTuning.SHADE_SOLDIER_RIM + 0.3, "rim brightens during the flash")
	shading.call("step_flash", AnimTuning.SHADE_FLASH_TIME * 0.5)
	check(mat(body, "armor").emission_energy_multiplier < AnimTuning.SHADE_FLASH_ENERGY, "flash fades")
	shading.call("step_flash", AnimTuning.SHADE_FLASH_TIME)
	check(not bool(shading.call("is_flashing", body)), "flash ends")
	check(not mat(body, "armor").emission_enabled, "armor stops glowing")
	check(absf(rim_strength(mat(body, "armor")) - AnimTuning.SHADE_SOLDIER_RIM) < 0.001, "rim back to faint")

	# A soldier attached to a bot (meta "soldier", not a parent) flashes on a no argument took_damage.
	shading.set_process(true)
	var bot := BotOwner.new()
	bot.add_to_group("bots")
	world.add_child(bot)
	var attached: Node3D = factory.call("attach_to", bot, "red")
	await process_frame
	await process_frame
	var abody: Node = attached if attached.has_method("material") else null
	if abody == null:
		for c in attached.find_children("*", "", true, false):
			if (c as Node).has_method("material"):
				abody = c
				break
	check(abody != null, "attached soldier has a body")
	if abody != null:
		shading.set_process(false)
		bot.took_damage.emit()
		check(bool(shading.call("is_flashing", abody)), "bot hit flashes its attached soldier")
	shading.call("flash", null)

	world.queue_free()
	print("test_soldier_shading: " + ("PASS" if failures == 0 else "FAIL (" + str(failures) + ")"))
	quit(0 if failures == 0 else 1)


class BodyHolder:
	extends Node
	var body: Node = null


class DamageOwner:
	extends Node3D
	signal damaged(amount: float, source: Node, hit_pos: Vector3, headshot: bool)


class BotOwner:
	extends Node3D
	signal took_damage()

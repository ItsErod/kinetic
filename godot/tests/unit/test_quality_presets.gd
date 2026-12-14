extends RefCounted
## Unit test for job c98 (inbox M24): scripts/visual/quality_presets.gd. Synchronous. Uses its own graphics file.

const QualityPresets = preload("res://scripts/visual/quality_presets.gd")
const Store = preload("res://scripts/tablet/settings_store.gd")
const TEST_PATH := "user://test_graphics.cfg"


func _make() -> Node:
	var q: Node = QualityPresets.new()
	q.set("cfg_path", TEST_PATH)
	q.set("apply_on_ready", false)
	(Engine.get_main_loop() as SceneTree).root.add_child(q)
	return q


func _cleanup(q: Node) -> void:
	q.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))


func test_self_test() -> bool:
	return QualityPresets.self_test()


func test_default_is_high_and_unknown_is_rejected() -> bool:
	var q := _make()
	var ok: bool = q.call("load_saved") == "High" and q.call("get_preset") == "High"
	ok = ok and q.call("apply", "Potato") == false and q.call("get_preset") == "High"
	ok = ok and q.is_in_group("quality_presets")
	_cleanup(q)
	return ok


func test_low_and_ultra_set_viewport_and_save() -> bool:
	var q := _make()
	var root := (Engine.get_main_loop() as SceneTree).root
	var keep_msaa := root.msaa_3d
	var keep_aa := root.screen_space_aa
	var keep_taa := root.use_taa
	var names: Array[String] = []
	q.connect("preset_changed", func(n: String) -> void: names.append(n))
	var ok: bool = q.call("apply", "low")
	ok = ok and root.msaa_3d == Viewport.MSAA_DISABLED and root.screen_space_aa == Viewport.SCREEN_SPACE_AA_FXAA
	ok = ok and not root.use_taa and root.positional_shadow_atlas_size == 1024
	ok = ok and q.call("load_saved") == "Low"
	ok = ok and q.call("apply", "Ultra")
	ok = ok and root.msaa_3d == Viewport.MSAA_4X and root.use_taa and root.positional_shadow_atlas_size == 8192
	ok = ok and q.call("apply", "Ultra")
	ok = ok and names == ["Low", "Ultra"]
	root.msaa_3d = keep_msaa
	root.screen_space_aa = keep_aa
	root.use_taa = keep_taa
	_cleanup(q)
	return ok


func test_environment_fields() -> bool:
	var env := Environment.new()
	QualityPresets.apply_environment(env, QualityPresets.settings_of("Low"))
	var ok: bool = not env.sdfgi_enabled and not env.ssil_enabled and not env.volumetric_fog_enabled and not env.ssao_enabled
	QualityPresets.apply_environment(env, QualityPresets.settings_of("High"))
	ok = ok and env.sdfgi_enabled and env.sdfgi_cascades == 4 and is_equal_approx(env.sdfgi_min_cell_size, 0.2)
	ok = ok and env.ssil_enabled and env.ssr_enabled and env.ssr_max_steps == 96 and env.volumetric_fog_enabled
	QualityPresets.apply_environment(env, QualityPresets.settings_of("Ultra"))
	ok = ok and env.sdfgi_cascades == 6 and env.ssr_max_steps == 128
	QualityPresets.apply_environment(null, {})
	return ok


func test_world_environment_in_tree_is_found() -> bool:
	var q := _make()
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(we)
	var ok: bool = q.call("find_environment") == we.environment
	q.call("apply", "Medium", false)
	ok = ok and we.environment.ssao_enabled and not we.environment.sdfgi_enabled and we.environment.volumetric_fog_enabled
	we.free()
	_cleanup(q)
	return ok


func test_settings_store_forwards_quality() -> bool:
	var q := _make()
	var tree := Engine.get_main_loop() as SceneTree
	var keep_msaa := tree.root.msaa_3d
	var keep_scale := tree.root.scaling_3d_scale
	Store.apply_key(tree, "quality", 0)
	var ok: bool = q.call("get_preset") == "Low"
	Store.apply_key(tree, "quality", 3)
	ok = ok and q.call("get_preset") == "Ultra"
	tree.root.msaa_3d = keep_msaa
	tree.root.scaling_3d_scale = keep_scale
	_cleanup(q)
	return ok

extends RefCounted
## KINETIC settings store and applier (rerouted job s00_M5102, inbox M18). All static.
## Storage: ConfigFile user://settings.cfg, section "tablet_settings" (tablet page contract keys plus the visor HUD
## keys from c57). Pages call set_value(key, value) and then apply_key(get_tree(), key, value).
##   get_value(key, default)   stored value, else the given default, else defaults()[key]
##   set_value(key, value)     stores and saves
##   defaults() -> Dictionary
##   apply_key(tree, key, value), apply_all(tree)   push values into the running game; safe headless
##   self_test() -> bool
## Readers for stored only keys: tree.root metas mouse_sens_mult, invert_y, toggle_crouch, toggle_ads,
## gamepad_deadzone. HUD keys go to the group "visor_hud" node through set_style(key, value).

const PATH := "user://settings.cfg"
const SECTION := "tablet_settings"
const HUD_KEYS: Array[String] = ["hud_color", "hud_accent", "hud_opacity", "helmet_frame"]
const META_KEYS: Array[String] = ["mouse_sens_mult", "invert_y", "toggle_crouch", "toggle_ads", "gamepad_deadzone"]
const BUSES := {"master_db": "Master", "sfx_db": "SFX", "music_db": "Music"}
## Path override for tests.
static var path := PATH


static func defaults() -> Dictionary:
	return {
		"window_mode": 0, "vsync": true, "fps_cap": 0, "fov": 95.0, "render_scale": 1.0, "quality": 2,
		"master_db": 0.0, "sfx_db": 0.0, "music_db": 0.0,
		"mouse_sens_mult": 1.0, "invert_y": false, "toggle_crouch": false, "toggle_ads": false,
		"gamepad_deadzone": 0.15,
		"hud_color": "4de6ff", "hud_accent": "ff4033", "hud_opacity": 0.85, "helmet_frame": true,
	}


static func _load() -> ConfigFile:
	var cf := ConfigFile.new()
	cf.load(path)
	return cf


static func get_value(key: String, default: Variant = null) -> Variant:
	var d: Variant = default if default != null else defaults().get(key)
	return _load().get_value(SECTION, key, d)


static func set_value(key: String, value: Variant) -> void:
	var cf := _load()
	cf.set_value(SECTION, key, value)
	cf.save(path)


## Every key with its stored value, or the default.
static func all_values() -> Dictionary:
	var cf := _load()
	var out := defaults()
	if cf.has_section(SECTION):
		for k in cf.get_section_keys(SECTION):
			out[k] = cf.get_value(SECTION, k)
	return out


static func apply_all(tree: SceneTree) -> void:
	var v := all_values()
	# Quality first; render_scale only when it was stored, so it wins over the preset's scaling but the default does
	# not undo the Low preset's 0.7.
	apply_key(tree, "quality", v["quality"])
	var stored := _load()
	for k in v:
		if k == "quality" or (k == "render_scale" and not stored.has_section_key(SECTION, k)):
			continue
		apply_key(tree, k, v[k])


static func apply_key(tree: SceneTree, key: String, value: Variant) -> void:
	if tree == null:
		return
	var headless := DisplayServer.get_name() == "headless"
	var root := tree.root
	match key:
		"window_mode":
			if headless:
				return
			var m := int(value)
			if m == 2:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
				DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			else:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
				DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, m == 1)
		"vsync":
			if not headless:
				DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if bool(value) else DisplayServer.VSYNC_DISABLED)
		"fps_cap":
			Engine.max_fps = maxi(int(value), 0)
		"fov":
			var cam := tree.get_first_node_in_group("player_camera") as Camera3D
			if cam != null:
				cam.fov = clampf(float(value), 70.0, 110.0)
		"render_scale":
			root.scaling_3d_scale = clampf(float(value), 0.5, 1.0)
		"quality":
			_apply_quality(root, int(value))
		"master_db", "sfx_db", "music_db":
			var bus := AudioServer.get_bus_index(str(BUSES[key]))
			if bus >= 0:
				var db := clampf(float(value), -80.0, 6.0)
				AudioServer.set_bus_volume_db(bus, db)
				AudioServer.set_bus_mute(bus, db <= -80.0)
		_:
			if META_KEYS.has(key):
				root.set_meta(key, value)
			elif HUD_KEYS.has(key):
				for n in tree.get_nodes_in_group("visor_hud"):
					if n.has_method("set_style"):
						n.call("set_style", key, value)


## Low: no MSAA and 0.7 scaling. Medium: MSAA 2x. High: MSAA 4x. Ultra: MSAA 4x plus FXAA.
## A running quality_presets part then applies the matching preset, which sets its own AA on top.
static func _apply_quality(root: Viewport, q: int) -> void:
	q = clampi(q, 0, 3)
	root.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_4X][q]
	root.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if q == 3 else Viewport.SCREEN_SPACE_AA_DISABLED
	root.scaling_3d_scale = 0.7 if q == 0 else 1.0
	# c98: the full preset (GI, fog, shadows, AA) lives in visual/quality_presets.gd when that part is running.
	if root.is_inside_tree():
		for n in root.get_tree().get_nodes_in_group("quality_presets"):
			if n.has_method("apply"):
				n.call("apply", ["Low", "Medium", "High", "Ultra"][q])


static func self_test(test_path: String = "user://settings_store_self_test.cfg") -> bool:
	var keep := path
	path = test_path
	set_value("fov", 101.0)
	set_value("invert_y", true)
	var ok: bool = is_equal_approx(float(get_value("fov")), 101.0) and get_value("invert_y") == true
	ok = ok and int(get_value("quality")) == 2 and get_value("missing_key", 7) == 7
	ok = ok and all_values().size() == defaults().size()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	path = keep
	return ok

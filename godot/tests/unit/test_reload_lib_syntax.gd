extends RefCounted
## File contract only. This test never imports Python or starts Blender.

const LIB_PATH := "res://tools/blender/reload/reload_lib.py"
const FUNCTIONS := [
	"parse_args", "load_arms", "load_weapon", "set_pose",
	"key_loc", "key_rot_quat", "key_bone", "bake_to_json", "export_glb",
]


func test_reload_lib_exists() -> bool:
	return FileAccess.file_exists(LIB_PATH)


func test_reload_lib_function_names() -> bool:
	if not FileAccess.file_exists(LIB_PATH):
		return false
	var source := FileAccess.get_file_as_string(LIB_PATH)
	for function_name in FUNCTIONS:
		if not source.contains("\ndef " + function_name + "("):
			return false
	return true

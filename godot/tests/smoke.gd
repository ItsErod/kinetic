extends SceneTree
## Headless smoke test run by tools/gate.ps1. Loads every script, shader and scene, then runs
## main.tscn for a few hundred frames while pressing the game actions. Prints SMOKE OK on success.
## The gate also fails on any SCRIPT ERROR or Parse Error in the output.

const DIRS := ["res://scripts", "res://shaders", "res://scenes"]
## Defines steps with corresponding action inputs and their timing.
const STEPS := {
	10: ["move_forward", true],
	30: ["jump", true],
	34: ["jump", false],
	50: ["crouch", true],
	80: ["crouch", false],
	90: ["fire", true],
	130: ["fire", false],
	140: ["move_right", true],
	150: ["jump", true],
	180: ["jump", false],
	190: ["move_right", false],
	200: ["reload", true],
	202: ["reload", false],
	210: ["tablet", true],
	212: ["tablet", false],
	260: ["tablet", true],
	262: ["tablet", false],
	280: ["move_forward", false],
}
## Marks the end frame for the simulation.
const END_FRAME := 320

## Current frame count in the simulation.
var frame := 0
## Indicates if any resource failed to load during the test.
var failed := false


## Initializes the test by checking directories and loading the main scene.
func _initialize() -> void:
	for dir in DIRS:
		_check_dir(dir)
	_check_routes()
	var packed = load("res://scenes/main.tscn")
	if packed == null:
		print("SMOKE FAIL: main.tscn did not load")
		quit(2)
		return
	root.add_child(packed.instantiate())


## Recursively checks a directory for resources.
func _check_dir(dir: String) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		if f.ends_with(".gd") or f.ends_with(".tscn") or f.ends_with(".gdshader"):
			var p := dir + "/" + f
			if load(p) == null:
				print("SMOKE FAIL: could not load " + p)
				failed = true
	for sub in d.get_directories():
		_check_dir(dir + "/" + sub)


## Playtest routes must be a JSON list of steps, each with a numeric time "t".
func _check_routes() -> void:
	var dir := "res://tests/routes"
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		if not f.ends_with(".json"):
			continue
		var data = JSON.parse_string(FileAccess.get_file_as_string(dir + "/" + f))
		if typeof(data) != TYPE_ARRAY or data.is_empty():
			print("SMOKE FAIL: route is not a JSON list: " + f)
			failed = true
			continue
		for step in data:
			if typeof(step) != TYPE_DICTIONARY or not step.has("t"):
				print("SMOKE FAIL: route step without t in " + f)
				failed = true
				break


func _process(_delta: float) -> bool:
	frame += 1
	if STEPS.has(frame):
		var step: Array = STEPS[frame]
		if InputMap.has_action(step[0]):
			var ev := InputEventAction.new()
			ev.action = step[0]
			ev.pressed = step[1]
			Input.parse_input_event(ev)
	if frame >= END_FRAME:
		if failed:
			print("SMOKE FAIL: see messages above")
			quit(3)
		else:
			print("SMOKE OK frames=%d" % frame)
			quit(0)
	return false

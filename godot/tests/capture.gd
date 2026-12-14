extends SceneTree
## Windowed capture run by the driver after the chunks: runs main.tscn, walks forward,
## saves two screenshots and an fps summary.
## Usage: Godot_v4.8-stable_win64.exe --path godot --script res://tests/capture.gd -- --out=C:/some/dir --psx=1

var frame := 0
var out := ""
var samples: Array = []


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	if out == "":
		out = "user://capture"
	DirAccess.make_dir_recursive_absolute(out)
	root.add_child(load("res://scenes/main.tscn").instantiate())


func _press(action: String, pressed: bool) -> void:
	if InputMap.has_action(action):
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = pressed
		Input.parse_input_event(ev)


func _shot(label: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png(out + "/" + label + ".png")


func _process(_delta: float) -> bool:
	frame += 1
	if frame > 90:
		samples.append(Engine.get_frames_per_second())
	if frame == 240:
		_shot("hub")
	if frame == 250:
		_press("move_forward", true)
	if frame == 420:
		_shot("moving")
		_press("move_forward", false)
	if frame >= 600:
		var total := 0.0
		var low := 100000.0
		for s in samples:
			total += s
			low = minf(low, float(s))
		var avg: float = total / float(maxi(1, samples.size()))
		var f := FileAccess.open(out + "/fps.txt", FileAccess.WRITE)
		f.store_line("avg_fps=%.1f min_fps=%.1f samples=%d gpu=%s" % [avg, low, samples.size(), RenderingServer.get_video_adapter_name()])
		f.close()
		quit(0)
	return false

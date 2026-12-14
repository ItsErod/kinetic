extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var files: PackedStringArray = []
	if DirAccess.dir_exists_absolute("res://tests/unit"):
		files = DirAccess.get_files_at("res://tests/unit")

	var names: Array[String] = []
	for f in files:
		if f.begins_with("test_") and f.ends_with(".gd"):
			names.append(f)
	names.sort()

	var passed := 0
	var failed := 0

	for file in names:
		var path = "res://tests/unit/" + file
		var s = load(path)
		if s == null:
			failed += 1
			print("FAIL " + file + " (load)")
			continue

		var obj = s.new()
		if obj == null:
			failed += 1
			print("FAIL " + file + " (new)")
			continue

		for m in obj.get_method_list():
			var name = String(m.name)
			if not name.begins_with("test_"):
				continue
			var result = obj.call(name)
			if result == true:
				passed += 1
			else:
				failed += 1
				print("FAIL " + file + " " + name)

	# Let queued page and viewport cleanup finish before shutting down.
	await process_frame
	if failed > 0:
		print("TESTS FAIL " + str(failed) + " failed, " + str(passed) + " passed")
		quit(1)
	else:
		print("TESTS OK " + str(passed) + " passed")
		quit(0)

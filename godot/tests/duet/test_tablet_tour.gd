extends SceneTree
## c56: the --tablet-tour run, done in code. Boots the ready room and opens every registered page for one frame.

const GameFlow = preload("res://scripts/flow/game_flow.gd")
const PageRegistry = preload("res://scripts/tablet/page_registry.gd")


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var host := Node3D.new()
	root.add_child(host)
	var f: Node = GameFlow.new()
	f.set("fast", true)
	host.add_child(f)
	f.call("boot", false)
	await process_frame
	var shown: Array = await f.call("tablet_tour", 1)
	var ok: bool = shown.size() == PageRegistry.available().size() and shown.has("main_menu") == ResourceLoader.exists(PageRegistry.path_for("main_menu"))
	var ui: Control = (f.get("ready_room") as Node).get("ui")
	ok = ok and str(ui.call("current_page_id")) == "main_menu"
	host.queue_free()
	await process_frame
	print("PASS test_tablet_tour (%d pages)" % shown.size() if ok else "FAIL test_tablet_tour")
	quit(0 if ok else 1)

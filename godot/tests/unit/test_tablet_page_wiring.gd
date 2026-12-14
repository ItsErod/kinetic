extends RefCounted
## Unit test for rerouted job c56: scripts/tablet/page_registry.gd, scripts/tablet/tablet_messages_feed.gd and the
## settings and tour hooks in scripts/flow/game_flow.gd. Synchronous. Run by tests/duet/test_duet_units.gd.

const PageRegistry = preload("res://scripts/tablet/page_registry.gd")
const Feed = preload("res://scripts/tablet/tablet_messages_feed.gd")
const TabletUI = preload("res://scripts/tablet/tablet_ui.gd")
const GameFlow = preload("res://scripts/flow/game_flow.gd")


class FakeEvents extends Node:
	signal kill(killer: Node, victim: Node, headshot: bool)

	func _init() -> void:
		add_to_group("game_events")


class FakePage extends Node:
	var got: Array[String] = []

	func _init() -> void:
		add_to_group("tablet_messages")

	func add_message(_sender: String, text: String, _kind: String = "info") -> void:
		got.append(text)


func _host() -> Node:
	var h := Node.new()
	h.name = "WiringHost"
	(Engine.get_main_loop() as SceneTree).root.add_child(h)
	return h


func _done(h: Node) -> void:
	h.get_parent().remove_child(h)
	h.free()


func test_registry_registers_existing_pages() -> bool:
	var ui: Control = TabletUI.new()
	var n := PageRegistry.register_all(ui)
	var ok: bool = PageRegistry.self_test() and n == PageRegistry.available().size()
	for id in PageRegistry.available():
		ok = ok and bool(ui.call("has_page", id))
	# A page id with no file still opens (the placeholder), so no menu entry is dead.
	var page: Node = ui.call("page_for", "customize")
	ok = ok and page != null
	if page != null and page.get_parent() == null:
		page.free()
	ui.free()
	return ok


func test_feed_posts_kills() -> bool:
	var h := _host()
	var ev := FakeEvents.new()
	h.add_child(ev)
	var feed: Node = Feed.new()
	h.add_child(feed)
	var page := FakePage.new()
	h.add_child(page)
	var victim := Node.new()
	victim.name = "Bot3"
	h.add_child(victim)
	ev.kill.emit(null, victim, true)
	var ok: bool = page.got.size() == 1 and page.got[0] == "YOU ELIMINATED BOT3 (HEADSHOT)"
	var late := FakePage.new()
	h.add_child(late)
	feed.call("replay", late)
	ok = ok and late.got.size() == 1 and (feed.get("lines") as Array).size() == 1
	_done(h)
	return ok


func test_settings_hook_is_safe() -> bool:
	var h := _host()
	var f: Node = GameFlow.new()
	h.add_child(f)
	var r: bool = f.call("apply_saved_settings")
	var ok: bool = r == ResourceLoader.exists("res://scripts/tablet/settings_store.gd")
	_done(h)
	return ok

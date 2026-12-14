extends RefCounted

const Banner = preload("res://scripts/ui/rf_kill_banner.gd")

class Mount extends Node3D:
	var marker := Marker3D.new()

	func get_muzzle_marker() -> Node3D:
		return marker


class Bot extends Node:
	signal died(bot: Node, headshot: bool)
	signal kill(killer: Node, victim: Node, headshot: bool)


func test_local_kills_restart_fade() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var host := Node3D.new()
	tree.root.add_child(host)
	var player := Node.new()
	player.add_to_group("player")
	host.add_child(player)
	var gun := Mount.new()
	gun.add_child(gun.marker)
	gun.add_to_group("gun")
	host.add_child(gun)
	var bot := Bot.new()
	bot.add_to_group("range_bots")
	bot.add_to_group("match_state")
	bot.set_meta("callsign", "Rook")
	host.add_child(bot)
	var banner := Banner.new()
	host.add_child(banner)
	var passed := banner._panel.get_parent() == gun
	bot.kill.emit(bot, player, false)
	passed = passed and not banner._panel.visible
	bot.died.emit(bot, true)
	passed = passed and banner._panel.visible and banner._label.text == "ELIMINATED Rook  HEADSHOT"
	if passed:
		banner._fade.custom_step(Banner.DISPLAY_TIME - Banner.FADE_TIME / 2)
		passed = banner._label.modulate.a < 1.0
		bot.kill.emit(player, bot, false)
		passed = passed and banner._label.text == "ELIMINATED Rook" and banner._label.modulate.a == 1.0
		banner._fade.custom_step(Banner.DISPLAY_TIME + Banner.FADE_TIME)
		passed = passed and not banner._panel.visible
	gun.free()
	passed = passed and banner._panel.get_parent() == banner
	host.free()
	return passed

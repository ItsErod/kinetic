## Autoload or child node in group "scoreboard".
class_name ScoreboardData
extends Node

signal changed

var players: Dictionary = {}
var visible: bool = true

func _ready() -> void:
	add_to_group("scoreboard")
	if InputMap.has_action("tablet"):
		# No key binding here; just react if the action is pressed.
		pass

func _unhandled_input(event: InputEvent) -> void:
	if InputMap.has_action("tablet") and event.is_action_pressed("tablet"):
		visible = not visible
		changed.emit()

func register_player(name: String, team: String) -> void:
	if players.has(name):
		return
	players[name] = {
		"team": team,
		"kills": 0,
		"deaths": 0,
		"assists": 0,
		"score": 0,
		"ping": 0,
	}
	changed.emit()

func record_kill(killer: String, victim: String, assist: String = "") -> void:
	if not players.has(killer):
		register_player(killer, "red")
	if not players.has(victim):
		register_player(victim, "blue")
	players[killer]["kills"] += 1
	players[victim]["deaths"] += 1
	if assist != "" and players.has(assist):
		players[assist]["assists"] += 1
	_refresh_scores()
	changed.emit()

func _refresh_scores() -> void:
	for name in players:
		var p: Dictionary = players[name]
		p["score"] = int(p["kills"]) * 100 + int(p["assists"]) * 50

func sorted_rows(team: String = "") -> Array:
	var rows: Array = []
	for name in players:
		var p: Dictionary = players[name]
		if team != "" and p["team"] != team:
			continue
		rows.append({
			"name": name,
			"team": p["team"],
			"kills": p["kills"],
			"deaths": p["deaths"],
			"assists": p["assists"],
			"score": p["score"],
			"ping": p["ping"],
		})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["score"]) > int(b["score"])
	)
	return rows

func team_score(team: String) -> int:
	var total := 0
	for name in players:
		var p: Dictionary = players[name]
		if p["team"] == team:
			total += int(p["score"])
	return total

func mvp() -> String:
	var best_name := ""
	var best_score := -1
	for name in players:
		var p: Dictionary = players[name]
		if int(p["score"]) > best_score:
			best_score = int(p["score"])
			best_name = name
	return best_name

func reset() -> void:
	players.clear()
	changed.emit()

extends Node
## Tracks hits, kills, shots, accuracy percent, current streak, and best streak in a training range.

@group("range_score")
class_name RangeScore

@onready var score_panel := CanvasLayer.new()
@onready var label_hits := Label.new()
@onready var label_kills := Label.new()
@onready var label_shots := Label.new()
@onready var label_accuracy := Label.new()
@onready var label_streak := Label.new()
@onready var label_best_streak := Label.new()

var shots: int = 0
var hits: int = 0
var headshots: int = 0
var kills: int = 0
var current_streak: int = 0
var best_streak: int = 0

func _ready() -> void:
	# Setup UI elements
	score_panel.visible = false
	score_panel.z_index = 1000
	add_child(score_panel)
	
	var panel_rect := Rect2(Vector2(50, get_viewport_rect().size.y - 150), Vector2(200, 150))
	score_panel.rect_min_size = panel_rect.size
	score_panel.position = panel_rect.position
	
	score_panel.add_child(label_hits)
	score_panel.add_child(label_kills)
	score_panel.add_child(label_shots)
	score_panel.add_child(label_accuracy)
	score_panel.add_child(label_streak)
	score_panel.add_child(label_best_streak)
	
	label_hits.text = "Hits: 0"
	label_hits.position = Vector2(10, 10)
	
	label_kills.text = "Kills: 0"
	label_kills.position = Vector2(10, 30)
	
	label_shots.text = "Shots: 0"
	label_shots.position = Vector2(10, 50)
	
	label_accuracy.text = "Accuracy: 0%"
	label_accuracy.position = Vector2(10, 70)
	
	label_streak.text = "Streak: 0"
	label_streak.position = Vector2(10, 90)
	
	label_best_streak.text = "Best Streak: 0"
	label_best_streak.position = Vector2(10, 110)
	
	# Load best streak from config file
	var config := ConfigFile.new()
	if FileAccess.file_exists("user://range_best.cfg"):
		config.load("user://range_best.cfg")
		best_streak = config.get_value("score", "best_streak", 0)
	
	# Poll range nodes for changes
	set_process(true)

func _process(delta: float) -> void:
	var ranges = get_tree().get_nodes_in_group("range")
	for range in ranges:
		if not range.has_method("hits") or not range.has_method("kills"):
			continue
		
		var new_hits = range.hits
		var new_kills = range.kills
		
		while new_hits > hits:
			register_hit(false)
			hits += 1
		
		while new_kills > kills:
			register_kill()
			kills += 1

func register_shot() -> void:
	shots += 1
	update_labels()

func register_hit(headshot: bool = false) -> void:
	hits += 1
	if headshot:
		headshots += 1
	
	current_streak += 1
	if current_streak > best_streak:
		best_streak = current_streak
		save_best_streak()
	
	update_labels()

func register_kill() -> void:
	kills += 1
	current_streak = 0
	update_labels()

func reset() -> void:
	shots = 0
	hits = 0
	headshots = 0
	kills = 0
	current_streak = 0
	best_streak = 0
	update_labels()
	
	# Save the new best streak to config file if it's higher than the old one
	var config := ConfigFile.new()
	config.load("user://range_best.cfg")
	if best_streak > config.get_value("score", "best_streak", 0):
		config.set_value("score", "best_streak", best_streak)
		config.save("user://range_best.cfg")

func get_summary() -> Dictionary:
	return {
		"shots": shots,
		"hits": hits,
		"headshots": headshots,
		"kills": kills,
		"accuracy": accuracy(),
		"current_streak": current_streak,
		"best_streak": best_streak
	}

func update_labels() -> void:
	label_shots.text = "Shots: " + str(shots)
	label_hits.text = "Hits: " + str(hits)
	label_kills.text = "Kills: " + str(kills)
	label_accuracy.text = "Accuracy: " + str(round(accuracy())) + "%"
	label_streak.text = "Streak: " + str(current_streak)
	label_best_streak.text = "Best Streak: " + str(best_streak)

func accuracy() -> float:
	if shots == 0:
		return 0.0
	return (hits / shots) * 100

func save_best_streak() -> void:
	var config := ConfigFile.new()
	config.load("user://range_best.cfg")
	config.set_value("score", "best_streak", best_streak)
	config.save("user://range_best.cfg")

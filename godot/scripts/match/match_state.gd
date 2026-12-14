## Autoload or child node; adds itself to group "match_state".
class_name MatchState
extends Node

enum State { WARMUP, LIVE, OVERTIME, END }

@export var warmup_time: float = 15.0
@export var match_time: float = 480.0
@export var overtime_time: float = 90.0

signal state_changed(old: int, new: int)
signal time_updated(seconds_left: float)
signal match_ended(winner: String)

var _state: int = State.WARMUP
var _time_left: float = 0.0
var _scores: Dictionary = {"red": 0, "blue": 0}

func _ready() -> void:
	add_to_group("match_state")
	_state = State.WARMUP
	_time_left = warmup_time
	state_changed.emit(_state, _state)
	time_updated.emit(_time_left)

func start() -> void:
	_state = State.WARMUP
	_time_left = warmup_time
	_scores = {"red": 0, "blue": 0}
	state_changed.emit(_state, _state)
	time_updated.emit(_time_left)

func force_end(winner: String) -> void:
	if _state == State.END:
		return
	var old := _state
	_state = State.END
	_time_left = 0.0
	state_changed.emit(old, _state)
	time_updated.emit(0.0)
	match_ended.emit(winner)

func add_score(team: String, amount: int) -> void:
	if _state != State.LIVE and _state != State.OVERTIME:
		return
	if team != "red" and team != "blue":
		return
	_scores[team] = int(_scores.get(team, 0)) + amount

func get_score(team: String) -> int:
	return int(_scores.get(team, 0))

func is_live() -> bool:
	return _state == State.LIVE or _state == State.OVERTIME

func _process(delta: float) -> void:
	if _state == State.END:
		return
	_time_left -= delta
	if _time_left <= 0.0:
		_time_left = 0.0
		_advance()
	time_updated.emit(_time_left)

func _advance() -> void:
	var old := _state
	match _state:
		State.WARMUP:
			_state = State.LIVE
			_time_left = match_time
		State.LIVE:
			if get_score("red") == get_score("blue"):
				_state = State.OVERTIME
				_time_left = overtime_time
			else:
				_state = State.END
				_time_left = 0.0
				var winner := "red" if get_score("red") > get_score("blue") else "blue"
				match_ended.emit(winner)
		State.OVERTIME:
			_state = State.END
			_time_left = 0.0
			var rs := get_score("red")
			var bs := get_score("blue")
			var winner := "red" if rs > bs else ("blue" if bs > rs else "red")
			match_ended.emit(winner)
		_:
			_state = State.END
			_time_left = 0.0
			match_ended.emit("red")
	if old != _state:
		state_changed.emit(old, _state)
	time_updated.emit(_time_left)

extends RefCounted

class_name EventLog

@export var max_events: int = 200
var events: Array[Dictionary]

func _init():
	events = []

func add(kind: String, data: Dictionary = {}):
	var event := {
		"t": Time.get_ticks_msec(),
		"kind": kind,
		"data": data
	}
	if events.size() >= max_events:
		events.pop_front()
	events.append(event)

func recent(count: int) -> Array:
	return events.slice(-count)

func filter(kind: String) -> Array:
	var filtered: Array = []
	for event in events:
		if event["kind"] == kind:
			filtered.append(event)
	return filtered

func to_text() -> String:
	var text = ""
	for event in events:
		text += str(event) + "\n"
	return text

func clear():
	events.clear()

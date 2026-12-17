## A class for logging events with a maximum number of stored entries.
extends RefCounted

class_name EventLog

## Maximum number of events that can be stored in the log.
@export var max_events: int = 200
## Array to hold the logged events.
var events: Array[Dictionary]

## Initializes the EventLog instance.
func _init():
	events = []

## Adds an event to the log with a type and optional data.
func add(kind: String, data: Dictionary = {}):
	var event := {
		"t": Time.get_ticks_msec(),
		"kind": kind,
		"data": data
	}
	# Checks if the number of events exceeds the maximum allowed.
	if events.size() >= max_events:
		events.pop_front()
	events.append(event)

## Returns the most recent 'count' events from the log.
func recent(count: int) -> Array:
	return events.slice(-count)

## Filters and returns events of a specific kind.
func filter(kind: String) -> Array:
	var filtered: Array = []
	for event in events:
		# Compares each event's kind with the specified kind for filtering.
		if event["kind"] == kind:
			filtered.append(event)
	return filtered

## Converts all logged events into a single string representation.
func to_text() -> String:
	# Starts building a string representation of all logged events.
	var text = ""
	for event in events:
		text += str(event) + "\n"
	return text

## Clears all events from the log.
func clear():
	events.clear()

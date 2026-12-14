extends Node3D

## BotFeedback class to collect and send feedback data from bots to the server.
## Includes player position and state information.

@export var server_url := "http://example.com/api/feedback"

var http_request := HTTPRequest.new()

var player_position := Vector3.ZERO
var player_state := ""
var _timer := 0.0

func _ready() -> void:
	add_child(http_request)
	http_request.request_completed.connect(_on_http_request_completed)

	# Example of how you might update player position and state
	set_process(true)

func _process(delta: float) -> void:
	# Update player position and state
	var player = get_tree().get_first_node_in_group("player")
	if player is Node3D:
		player_position = player.global_transform.origin
	else:
		player_position = Vector3.ZERO
	player_state = "active"  # Replace with actual player state logic

	# Send feedback every few seconds
	_timer += delta
	if _timer >= 5.0:
		send_feedback()
		_timer = 0.0

func send_feedback() -> void:
	var payload := {
		"player_position": [player_position.x, player_position.y, player_position.z],
		"player_state": player_state
	}

	var json_data := JSON.stringify(payload)

	http_request.cancel_request()
	http_request.request(server_url, PackedStringArray(["Content-Type: application/json"]), HTTPClient.METHOD_POST, json_data)

func _on_http_request_completed(result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	if result == HTTPRequest.RESULT_SUCCESS:
		print("Feedback sent successfully")
	else:
		print("Failed to send feedback:", result)

extends Node3D

## BotFeedback class to collect and send feedback data from bots to the server.
## Includes player position and state information.

@export var server_url := "http://example.com/api/feedback"

@onready var http_request := HTTPRequest.new()

var player_position := Vector3.ZERO
var player_state := ""

func _ready() -> void:
	add_child(http_request)
	http_request.connect("request_completed", self, "_on_http_request_completed")
	
	# Example of how you might update player position and state
	set_process(true)

func _process(delta: float) -> void:
	# Update player position and state
	player_position = get_tree().get_first_node_in_group("Player")?.global_transform.origin ?? Vector3.ZERO
	player_state = "active"  # Replace with actual player state logic
	
	# Send feedback every few seconds
	static var timer := 0.0
	timer += delta
	if timer >= 5.0:
		send_feedback()
		timer = 0.0

func send_feedback() -> void:
	var payload := {
		"player_position": player_position,
		"player_state": player_state
	}
	
	var json_data := JSON.print(payload)
	
	http_request.request(server_url, [
		HTTPRequest.METHOD_POST,
		json_data,
		[HTTPClient.HEADER_CONTENT_TYPE, "application/json"]
	])

func _on_http_request_completed(result: int, response_code: int, headers: Array, body: PackedByteArray) -> void:
	if result == HTTPRequest.RESULT_SUCCESS:
		print("Feedback sent successfully")
	else:
		print("Failed to send feedback:", result)

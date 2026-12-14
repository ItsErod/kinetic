extends Node

@onready var feedback_label = Label.new()
@onready var capture_button = Button.new()

func _ready() -> void:
	# Set up the UI elements
	feedback_label.custom_minimum_size = Vector2(300, 100)
	feedback_label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	feedback_label.text = "Feedback Capture"
	add_child(feedback_label)

	capture_button.custom_minimum_size = Vector2(150, 50)
	capture_button.text = "Capture Feedback"
	capture_button.connect("pressed", Callable(_capture_feedback))
	add_child(capture_button)

func _capture_feedback() -> void:
	var feedback_text := ""

	# Get player position
	var players = get_tree().get_nodes_in_group("player")
	for player in players:
		if player is CharacterBody3D:
			feedback_text += "Player Position: " + str(player.global_transform.origin) + "\n"

	# Get camera position and rotation
	var cameras = get_tree().get_nodes_in_group("camera")
	for camera in cameras:
		if camera is Camera3D:
			feedback_text += "Camera Position: " + str(camera.global_transform.origin) + "\n"
			feedback_text += "Camera Rotation: " + str(camera.global_transform.basis.get_rotation_quaternion()) + "\n"

	# Display the captured feedback
	feedback_label.text = feedback_text

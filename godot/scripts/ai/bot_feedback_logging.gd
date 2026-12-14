extends Node3D

## Bot Feedback Logging Script
## Logs feedback data from bots to a specified file.
## Exposes an exported variable for the log file path.

@export var log_file_path: String = "user://bot_feedback.log"

var config_file := ConfigFile.new()

signal feedback_received(feedback_data: Dictionary)

func _ready() -> void:
	# Connect the signal to the internal method that handles logging
	feedback_received.connect(_log_feedback)

	# Ensure the log file exists
	_check_log_file()

func _check_log_file() -> void:
	# Check if the log file exists, create it if not
	if not FileAccess.file_exists(log_file_path):
		var file := FileAccess.open(log_file_path, FileAccess.WRITE)
		file.close()

func _log_feedback(feedback_data: Dictionary) -> void:
	# Load existing data from the log file
	config_file.load(log_file_path)

	# Get the current timestamp
	var timestamp := Time.get_unix_time_msec()

	# Create a unique key for this entry
	var entry_key := str(timestamp)

	# Store the feedback data in the config file
	config_file.set_value("Feedback", entry_key, feedback_data)

	# Save the updated config file
	config_file.save(log_file_path)

func send_feedback(bot_id: String, feedback_message: String) -> void:
	# Prepare the feedback data dictionary
	var feedback_data := {
		"bot_id": bot_id,
		"feedback_message": feedback_message,
		"timestamp": Time.get_unix_time_msec()
	}

	# Emit the feedback received signal with the feedback data
	emit_signal("feedback_received", feedback_data)

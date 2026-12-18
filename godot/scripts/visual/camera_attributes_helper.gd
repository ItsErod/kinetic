## This script provides utility functions for applying camera attributes presets.
extends RefCounted

class_name CameraAttributesHelper

## Applies a predefined set of camera attributes to the given camera based on the specified preset.
static func apply(camera: Camera3D, preset: String) -> void:
	if camera == null:
		return
	
	var practical = CameraAttributesPractical.new()
	
	match preset:
		"indoor":
			practical.auto_exposure_enabled = false
			practical.dof_far_enabled = false
		"overcast":
			practical.exposure_multiplier = 1.0
			practical.dof_blur_far_distance = 60.0
			practical.dof_amount = 0.05
		"arena":
			practical.dof_enabled = false
		
	camera.camera_attributes = practical

## Returns an array containing all available camera attribute presets.
static func presets() -> Array[String]:
	return ["indoor", "overcast", "arena"]

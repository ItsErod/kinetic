## Autoload or any node: call CameraLook.make_attributes("game") and CameraLook.apply_profile(get_tree().root, "game").
class_name CameraLook
extends RefCounted


static func make_attributes(profile: String = "game") -> CameraAttributesPractical:
	var attrs := CameraAttributesPractical.new()
	match profile:
		"game":
			attrs.auto_exposure_enabled = true
			attrs.auto_exposure_scale = 0.4
			attrs.auto_exposure_speed = 0.6
			attrs.auto_exposure_min_sensitivity = 50.0
			attrs.auto_exposure_max_sensitivity = 1600.0
			attrs.dof_blur_far_enabled = false
		"tablet":
			attrs.dof_blur_far_enabled = false
			attrs.dof_blur_near_enabled = true
			attrs.dof_near_distance = 0.3
			attrs.dof_near_transition = 0.2
			attrs.dof_blur_amount = 0.1
		"menu":
			attrs.auto_exposure_enabled = false
			attrs.exposure_multiplier = 1.0
		_:
			attrs.auto_exposure_enabled = true
			attrs.auto_exposure_scale = 0.4
			attrs.auto_exposure_speed = 0.6
			attrs.auto_exposure_min_sensitivity = 50.0
			attrs.auto_exposure_max_sensitivity = 1600.0
			attrs.dof_blur_far_enabled = false
	return attrs


static func apply_profile(env_owner: Node, profile: String) -> void:
	if env_owner == null:
		return
	var env := _find_world_environment(env_owner)
	if env == null:
		return
	if not "camera_attributes" in env:
		return
	env.camera_attributes = make_attributes(profile)


static func _find_world_environment(from: Node) -> WorldEnvironment:
	if from is WorldEnvironment:
		return from as WorldEnvironment
	var children := from.get_children()
	for i in range(children.size()):
		var child: Node = children[i]
		if child is WorldEnvironment:
			return child as WorldEnvironment
		var found := _find_world_environment(child)
		if found != null:
			return found
	return null

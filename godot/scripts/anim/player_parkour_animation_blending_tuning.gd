## Autoload: PlayerParkourAnimationBlendingTuning
extends Node

@export_group("Slide")
@export var slide_blend_in: float = 0.12
@export var slide_blend_out: float = 0.18
@export var slide_weight: float = 1.0
@export var slide_easing: float = 0.6

@export_group("Vault")
@export var vault_blend_in: float = 0.10
@export var vault_blend_out: float = 0.22
@export var vault_weight: float = 1.0
@export var vault_easing: float = 0.5

@export_group("Wallrun")
@export var wallrun_blend_in: float = 0.15
@export var wallrun_blend_out: float = 0.20
@export var wallrun_weight: float = 1.0
@export var wallrun_easing: float = 0.7

@export_group("Global")
@export var global_blend_scale: float = 1.0
@export var max_blend_time: float = 0.35
@export var min_blend_time: float = 0.05

func get_blend_in(action: String) -> float:
	var t: float = 0.1
	match action:
		"slide":
			t = slide_blend_in
		"vault":
			t = vault_blend_in
		"wallrun":
			t = wallrun_blend_in
		_:
			t = 0.1
	return clampf(t * global_blend_scale, min_blend_time, max_blend_time)

func get_blend_out(action: String) -> float:
	var t: float = 0.15
	match action:
		"slide":
			t = slide_blend_out
		"vault":
			t = vault_blend_out
		"wallrun":
			t = wallrun_blend_out
		_:
			t = 0.15
	return clampf(t * global_blend_scale, min_blend_time, max_blend_time)

func get_weight(action: String) -> float:
	match action:
		"slide":
			return slide_weight
		"vault":
			return vault_weight
		"wallrun":
			return wallrun_weight
		_:
			return 1.0

func get_easing(action: String) -> float:
	match action:
		"slide":
			return slide_easing
		"vault":
			return vault_easing
		"wallrun":
			return wallrun_easing
		_:
			return 0.5

func apply_to_animation_tree(tree: AnimationTree) -> void:
	if tree == null:
		return
	if not tree.has_method("get_animation_node"):
		return
	var nodes: Array = ["slide", "vault", "wallrun"]
	for n in nodes:
		var node: Node = tree.get_node(n)
		if node == null:
			continue
		if "blend_in" in node:
			node.blend_in = get_blend_in(n)
		if "blend_out" in node:
			node.blend_out = get_blend_out(n)
		if "weight" in node:
			node.weight = get_weight(n)
		if "easing" in node:
			node.easing = get_easing(n)

func reset_defaults() -> void:
	slide_blend_in = 0.12
	slide_blend_out = 0.18
	slide_weight = 1.0
	slide_easing = 0.6
	vault_blend_in = 0.10
	vault_blend_out = 0.22
	vault_weight = 1.0
	vault_easing = 0.5
	wallrun_blend_in = 0.15
	wallrun_blend_out = 0.20
	wallrun_weight = 1.0
	wallrun_easing = 0.7
	global_blend_scale = 1.0
	max_blend_time = 0.35
	min_blend_time = 0.05

extends Node3D

## Data script for bot pathfinding. Contains exported vars for pathfinding nodes, edges, and weights, and groups for easy access in the editor.

@export var nodes: Array[Vector3] = []
## Stores arrays representing edges between nodes as pairs of indices.
@export var edges: Array[PackedInt64Array] = []
## Contains weights corresponding to each edge in the pathfinding graph.
@export var weights: Array[float] = []

func _ready() -> void:
	pass

## Function to add a node with its position.
func add_node(position: Vector3) -> int:
	nodes.append(position)
	return nodes.size() - 1

## Function to add an edge between two nodes with a weight.
func add_edge(from_index: int, to_index: int, weight: float) -> void:
	# Checks if provided node indices are within valid range before adding an edge.
	if from_index < 0 or from_index >= nodes.size() or to_index < 0 or to_index >= nodes.size():
		push_error("Invalid node indices for adding edge.")
		return
	
	edges.append(PackedInt64Array([from_index, to_index]))
	weights.append(weight)

## Function to get the position of a node by index.
func get_node_position(index: int) -> Vector3:
	# Ensures the requested node index is within the bounds of the nodes array.
	if index < 0 or index >= nodes.size():
		push_error("Node index out of bounds.")
		return Vector3.ZERO
	return nodes[index]

## Function to get the weight of an edge by index.
func get_edge_weight(edge_index: int) -> float:
	if edge_index < 0 or edge_index >= edges.size():
		push_error("Edge index out of bounds.")
		return 0.0
	return weights[edge_index]

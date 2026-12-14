extends Node3D

## Facility stencils and floor numbers

const WALL_Y = 1.8
const FLOOR_OFFSET = 0.03
const TEXT_COLOR = Color(0.9, 0.9, 0.9, 0.7)
const FONT_SIZE = 0.008
const OUTLINE_SIZE = 6

var stencil_positions: Array = []

func _ready() -> void:
	add_to_group("stencils")
	_randomize_stencil_positions()
	_create_stencils()

func _randomize_stencil_positions() -> void:
	randomize()
	var stencil_positions = [
		# Wall positions
		Vector3(-10, WALL_Y, 5),
		Vector3(-5, WALL_Y, 5),
		Vector3(0, WALL_Y, 5),
		Vector3(5, WALL_Y, 5),
		Vector3(10, WALL_Y, 5),
		
		Vector3(-10, WALL_Y, 0),
		Vector3(-5, WALL_Y, 0),
		Vector3(0, WALL_Y, 0),
		Vector3(5, WALL_Y, 0),
		Vector3(10, WALL_Y, 0),
		
		Vector3(-10, WALL_Y, -5),
		Vector3(-5, WALL_Y, -5),
		Vector3(0, WALL_Y, -5),
		Vector3(5, WALL_Y, -5),
		Vector3(10, WALL_Y, -5),
		
		# Floor positions
		Vector3(-7, -FLOOR_OFFSET, 2),
		Vector3(-2, -FLOOR_OFFSET, 2),
		Vector3(3, -FLOOR_OFFSET, 2),
		Vector3(8, -FLOOR_OFFSET, 2),
		
		Vector3(-7, -FLOOR_OFFSET, -2),
		Vector3(-2, -FLOOR_OFFSET, -2),
		Vector3(3, -FLOOR_OFFSET, -2),
		Vector3(8, -FLOOR_OFFSET, -2)
	]
	
	stencil_positions.shuffle()
	self.stencil_positions = stencil_positions

func _create_stencils() -> void:
	var texts = [
		"SECTOR 1",
		"SECTOR 2",
		"SECTOR 3",
		"SECTOR 4",
		"NO ENTRY",
		"AUTHORIZED ONLY",
		"->",
		"<-",
		"^",
		"v",
		"MH-0417",
		"MH-0418",
		"MH-0419",
		"MH-0420"
	]
	
	for i in range(min(self.stencil_positions.size(), 40)):
		var label = Label3D.new()
		label.text = texts[i % texts.size()]
		label.modulate = TEXT_COLOR
		label.pixel_size = FONT_SIZE
		label.outline_size = OUTLINE_SIZE
		label.double_sided = true
		label.shaded = false
		
		if self.stencil_positions[i].y == WALL_Y:
			label.rotation_degrees.x = 0
		else:
			label.rotation_degrees.x = -90
		
		label.transform.origin = self.stencil_positions[i]
		add_child(label)

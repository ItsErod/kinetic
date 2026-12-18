extends RefCounted

const WeaponDisplay = preload("res://scripts/weapons/weapon_display.gd")
const RoomArmory = preload("res://scripts/hub/room_armory.gd")
const RoomDressing = preload("res://scripts/hub/room_dressing.gd")


func test_display() -> bool:
	return WeaponDisplay.self_test()


func test_armory_with_display() -> bool:
	return RoomArmory.self_test()


func test_room_dressing() -> bool:
	return RoomDressing.self_test()

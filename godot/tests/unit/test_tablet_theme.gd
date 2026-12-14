extends RefCounted

const TabletTheme = preload("res://scripts/tablet/tablet_theme.gd")


func test_self_test() -> bool:
	return TabletTheme.self_test()
